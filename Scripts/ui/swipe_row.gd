class_name SwipeRow
extends Control
## 옆으로 미는 줄 (일지의 사진 줄). 끌면 따라오고, 놓으면 미끄러지다 한 칸에 맞춰 선다. 휠로도 넘어간다.
## 이 노드가 창이고(Clip Contents), 그 안의 track 이 움직이는 줄이다. track 안의 것들은 step 간격으로 놓는다.
##
## - 줄 위에 버튼을 놓을 때는 Mouse Filter 를 Pass 로 한다. 그래야 버튼 위에서 시작한 끌기가 여기까지 온다
## - 끌었다 놓는 순간에도 버튼의 pressed 는 온다. is_dragged() 면 클릭이 아니니 무시한다

## 줄이 움직였다 (first = 맨 왼쪽에 보이는 칸. 미끄러지는 동안에는 소수). 멈출 때까지 계속 온다
signal page_changed(first: float)

## 움직이는 줄. 씬에 놓인 자리가 맨 앞 칸을 볼 때의 자리다
@export var track: Control
## 한 칸의 폭 (px)
@export var step := 591.0
## 칸 수
@export var count := 9
## 한 번에 보이는 칸 수
@export var shown := 3
## 맨 끝에서 더 밀어 보여 주는 만큼 (칸)
@export var peek := 0.1

@export_group("움직임")  # i18n-ignore (인스펙터 묶음 이름)
## 이만큼(px) 넘게 움직여야 끌기다. 그보다 작으면 클릭
@export var drag_start := 12.0
## 끝을 넘겨 끌 때 따라오는 비율
@export var rubber := 0.35
## 놓은 뒤 미끄러지는 빠르기: 이 시간(초)마다 남은 거리의 약 2/3 를 간다
@export var slide_time := 0.085
## 놓는 순간의 빠르기로 더 가는 시간 (초)과, 그렇게 더 가는 가장 먼 거리 (칸)
@export var glide_time := 0.17
@export var most_glide := 2.4

## 지금 맨 왼쪽에 보이는 칸 (0 = 맨 앞)
var first := 0.0
## 미끄러져 갈 칸
var target := 0.0
## 시계 (밀리초). 테스트에서 바꿔 끼운다
var clock: Callable = Time.get_ticks_msec

var _home := Vector2.ZERO        # track 의 씬 자리 (offset_left, offset_right)
var _pressed := false
var _dragged := false
var _from := Vector2.ZERO        # 누른 자리(x)와 그때의 first(y)
var _trail: Array[Vector2] = []  # 최근 0.1초 동안의 (시각, 마우스 x)


func _ready() -> void:
	_home = Vector2(track.offset_left, track.offset_right)


func _notification(what: int) -> void:
	# 끄는 중에 화면이 닫히면 놓은 것으로 친다
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_release()


## 가장 멀리 밀었을 때의 first
func last() -> float:
	return count - shown + peek if count > shown else 0.0


## 이 칸이 맨 왼쪽에 오게 미끄러져 간다
func go(to: float) -> void:
	target = clampf(to, 0.0, last())


## by 칸만큼 넘긴다 (음수 = 앞으로). 맨 끝의 자투리에서 돌아올 때도 칸에 맞는다
func turn(by: int) -> void:
	go(roundf(target) + by)


## 미끄러지지 않고 바로 간다
func jump(to: float) -> void:
	go(to)
	_place(target)


## index 번 칸이 보이게 필요한 만큼만 미끄러져 간다
func show_item(index: int) -> void:
	if index < target:
		go(index)
	elif index > target + shown - 1:
		go(index - (shown - 1) + peek)


## 마지막으로 누른 것이 끌기였는지 (다음에 누를 때까지)
func is_dragged() -> bool:
	return _dragged


## 지금 끌고 있는지
func is_dragging() -> bool:
	return _pressed and _dragged


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press(event.position.x)
			else:
				_release()
		elif event.pressed:
			# 휠: 한 칸씩
			match event.button_index:
				MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT:
					turn(1)
				MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT:
					turn(-1)
	elif event is InputEventMouseMotion and _pressed:
		_drag(event.position.x)


func _process(delta: float) -> void:
	if is_dragging() or first == target:
		return
	# 남은 거리가 도트 하나보다 작아지면 딱 맞춰 선다
	var left := (target - first) * exp(-delta / slide_time)
	_place(target if absf(left) < 0.004 else target - left)


# --- 끌기 ---

func _press(x: float) -> void:
	_pressed = true
	_dragged = false
	_from = Vector2(x, first)
	_trail = [Vector2(clock.call(), x)]


func _drag(x: float) -> void:
	# 1. 조금 흔들린 것은 클릭으로 본다
	_dragged = _dragged or absf(x - _from.x) > drag_start
	if _dragged:
		# 2. 끝을 넘으면 조금만 따라온다
		var at := _from.y - (x - _from.x) / step
		if at < 0.0:
			at *= rubber
		elif at > last():
			at = last() + (at - last()) * rubber
		target = at
		_place(at)
	# 3. 놓을 때의 빠르기를 재려고 최근 0.1초를 적어 둔다
	var now: float = clock.call()
	_trail.append(Vector2(now, x))
	while _trail.size() > 2 and now - _trail[0].x > 90.0:
		_trail.pop_front()


# 놓은 순간의 빠르기만큼 더 가서 한 칸에 맞춘다
func _release() -> void:
	if not _pressed:
		return
	_pressed = false
	if _dragged:
		var gone := _trail[-1] - _trail[0]
		var speed := gone.y / maxf(16.0, gone.x) * 1000.0  # px/초
		go(roundf(first - clampf(speed * glide_time / step, -most_glide, most_glide)))


# 줄을 옮긴다. 도트(3px)에 맞춰 움직인다
func _place(at: float) -> void:
	first = at
	var moved := snappedf(first * step, UiInk.DOT)
	track.offset_left = _home.x - moved
	track.offset_right = _home.y - moved
	page_changed.emit(first)
