class_name OfficeRoom
extends Control
## 사무소 방을 위에서 보며 걸어 다니는 화면 (탑다운, 2026-12-15 확정). 씬: `Scenes/ui/office_screen/office_room.tscn`.
## 사무소 화면(office_screen.tscn)의 맨 뒤에 깔리고, 물건을 쓰면 prop_used 로 열 보드 번호를 알린다.
## - WASD·방향키: 한 칸씩 걷기. 막힌 칸이면 그쪽을 바라보기만 한다
## - 바라보는 칸이 물건이면 이름표가 켜지고 E·스페이스·엔터로 쓴다. 물건이나 이름표를 눌러도 된다
## - 직원을 누르면 머리 위에 말풍선이 잠깐 뜬다 (할 말은 사람 노드의 line_key, 뜨는 시간은 %SpeechTimer)
## - 방 그림·벽 지도·물건·사람은 모두 씬에 놓여 있다. 걷는 칸은 %Floor (에디터에서 줄이 보인다)

## 물건을 썼다. panel_index = 열 사무소 보드 번호
signal prop_used(panel_index: int)
## 한 칸 걷기 시작했다
signal walked

## 한 칸 걷는 시간 (초)
@export var step_time := 0.16
## 한 칸 걸을 때 콩 뛰는 높이 (주인공 그림 픽셀)
@export var hop := 4.0
## 위에서부터 벽이라 못 들어가는 줄 수
@export var wall_rows := 2
## 처음에 바라보는 방향 (의뢰 게시판 앞에 서 있으므로 위)
@export var facing := Vector2i.UP

## 걷고 물건을 쓸 수 있는지 (보드·설정 창이 열리면 사무소 화면이 끈다)
var enabled := true:
	set(v):
		enabled = v
		if is_node_ready():
			_update_near()
			if not enabled:
				_hush()

## 주인공이 선 칸
var cell := Vector2i.ZERO

var _moving := false
var _near: OfficeProp = null

@onready var _floor: OfficeFloor = %Floor
@onready var _hero: AnimatedSprite2D = %Hero


func _ready() -> void:
	# 주인공은 씬에 놓아 둔 자리의 칸에서 시작한다
	cell = _floor.cell_of(_hero.position)
	_hero.position = _floor.foot_of(cell)
	for prop in props():
		if prop.tag:
			prop.tag.pressed.connect(_use.bind(prop))
	for person: OfficePerson in %People.get_children():
		person.clicked.connect(_talk.bind(person))
	%SpeechTimer.timeout.connect(_hush)
	_hush()
	_update_near()


func _use(prop: OfficeProp) -> void:
	if enabled:
		prop_used.emit(prop.panel_index)


# 직원이 한마디 한다
func _talk(person: OfficePerson) -> void:
	if enabled:
		%Speech.show_line(tr(person.name_key), tr(person.line_key), null, person.head_on_screen())
		%SpeechTimer.start()


func _hush() -> void:
	%Speech.hide()
	%SpeechTimer.stop()


## 격자 크기 (열, 행)
func grid() -> Vector2i:
	return _floor.grid()


## 그 칸에 선 사람의 발 위치 (방 그림 기준)
func foot_of(c: Vector2i) -> Vector2:
	return _floor.foot_of(c)


## 발 위치가 든 칸 (방 그림 기준)
func cell_of(foot: Vector2) -> Vector2i:
	return _floor.cell_of(foot)


## 방의 물건 전부
func props() -> Array[OfficeProp]:
	var out: Array[OfficeProp] = []
	out.assign(%Props.get_children())
	return out


## 그 칸을 차지한 물건 (없으면 null)
func prop_at(c: Vector2i) -> OfficeProp:
	for prop in props():
		if prop.get_rect().has_point(_floor.center_of(c)):
			return prop
	return null


## 지금 바라보고 있어서 E 로 쓸 수 있는 물건 (없으면 null)
func near_prop() -> OfficeProp:
	return _near


## 못 가는 칸인지 (방 밖·벽·물건·다른 사람)
func is_blocked(c: Vector2i) -> bool:
	if c.y < wall_rows or not Rect2i(Vector2i.ZERO, grid()).has_point(c) or prop_at(c) != null:
		return true
	return %People.get_children().any(func(p): return p != _hero and cell_of(p.position) == c)


## direction 쪽을 바라보고, 막히지 않았으면 한 칸 걷는다. 걷기 시작했으면 true
func walk(direction: Vector2i) -> bool:
	if not enabled or _moving:
		return false
	facing = direction
	if direction.x != 0:
		_hero.flip_h = direction.x < 0
	if is_blocked(cell + direction):
		_update_near()
		return false
	_moving = true
	cell += direction
	_update_near()
	walked.emit()
	# 걷는 그림이 생기기 전까지 한 칸마다 콩 뛴다
	var base_y := _hero.offset.y
	var jump := create_tween()
	jump.tween_property(_hero, "offset:y", base_y - hop, step_time / 2)
	jump.tween_property(_hero, "offset:y", base_y, step_time / 2)
	var tween := create_tween()
	tween.tween_property(_hero, "position", foot_of(cell), step_time)
	tween.finished.connect(func() -> void:
		_moving = false
		_update_near())
	return true


func _process(_delta: float) -> void:
	if enabled and not _moving:
		var direction := _input_direction()
		if direction != Vector2i.ZERO:
			walk(direction)


func _unhandled_input(event: InputEvent) -> void:
	if not enabled or _near == null:
		return
	var key := event as InputEventKey
	if event.is_action_pressed("ui_accept") or (key and key.pressed and not key.echo and key.physical_keycode == KEY_E):
		get_viewport().set_input_as_handled()
		_use(_near)


# 누르고 있는 방향 하나 (가로를 먼저 본다)
func _input_direction() -> Vector2i:
	var x := int(Input.is_action_pressed("ui_right") or Input.is_physical_key_pressed(KEY_D)) \
		- int(Input.is_action_pressed("ui_left") or Input.is_physical_key_pressed(KEY_A))
	var y := int(Input.is_action_pressed("ui_down") or Input.is_physical_key_pressed(KEY_S)) \
		- int(Input.is_action_pressed("ui_up") or Input.is_physical_key_pressed(KEY_W))
	return Vector2i(x, 0) if x != 0 else Vector2i(0, y)


# 바라보는 칸의 물건을 쓸 수 있는 물건으로 정하고 그 이름표만 켠다
func _update_near() -> void:
	_near = null
	if enabled and not _moving:
		var prop := prop_at(cell + facing)
		if prop and prop.tag:
			_near = prop
	for prop in props():
		if prop.tag:
			prop.tag.near = prop == _near
