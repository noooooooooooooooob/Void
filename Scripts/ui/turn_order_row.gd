class_name TurnOrderRow
extends Control
## 위쪽 가운데의 행동 순서 (`battle_screen.tscn` 의 Order). 맨 왼쪽이 지금 차례다.
## 이 칸의 너비를 넘치는 얼굴은 숨기고 끝에 +N 을 적는다.

## 얼굴에 마우스를 올림 / 내림
signal hovered(portrait: TurnPortrait)
signal unhovered

## 지금 차례의 얼굴 / 다음 차례들의 얼굴 (순서의 길이만큼 복제)
const NOW := preload("res://Scenes/ui/battle_screen/turn_portrait_now.tscn")
const NEXT := preload("res://Scenes/ui/battle_screen/turn_portrait.tscn")


var _shown := []  # 지금 그려진 순서 [[유닛, 속도], …]


func _ready() -> void:
	resized.connect(_fit)


## 순서를 다시 그린다. queue = BattleSession.turn_queue() ([{unit, speed}, …], 지금 차례부터).
## frames_of = 유닛 → 이 전투에서만 쓰는 그림 (없으면 null)
func show_queue(queue: Array, frames_of: Callable) -> void:
	var now := queue.map(func(e): return [e.unit, e.speed])
	if now == _shown:
		return
	_shown = now
	unhovered.emit()
	for old in %TurnQueue.get_children():
		%TurnQueue.remove_child(old)
		old.queue_free()
	for i in queue.size():
		var p: TurnPortrait = (NOW if i == 0 else NEXT).instantiate()
		%TurnQueue.add_child(p)
		p.set_entry(queue[i].unit, queue[i].speed, frames_of.call(queue[i].unit))
		p.hovered.connect(func(which): hovered.emit(which))
		p.unhovered.connect(func(): unhovered.emit())
	_fit()


## 유닛 u 의 얼굴들 밑에 줄을 긋는다 (null = 모두 지움)
func mark(u: BattleUnit) -> void:
	for p: TurnPortrait in %TurnQueue.get_children():
		p.set_marked(u != null and p.unit == u)


# 다 들어가지 않으면 뒤쪽 얼굴을 숨기고 몇인지 적는다
func _fit() -> void:
	var faces := %TurnQueue.get_children()
	var ends := PackedFloat32Array()
	var x := 0.0
	for p: Control in faces:
		x += p.custom_minimum_size.x
		ends.append(x)
	var fit := faces.size()
	if x > size.x:
		while fit > 1 and ends[fit - 1] > size.x - %QueueMore.size.x:
			fit -= 1
	for i in faces.size():
		faces[i].visible = i < fit
	%QueueMore.visible = fit < faces.size()
	%QueueMore.text = "+%d" % (faces.size() - fit)
	if fit > 0 and fit < faces.size():
		%QueueMore.position.x = ends[fit - 1]
