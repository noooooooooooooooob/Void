class_name ChoiceStrip
extends HBoxContainer
## 나란히 놓인 버튼 중 하나가 늘 켜져 있는 줄 (설정 창의 "창 / 전체화면", "켜기 / 끄기").
## 버튼은 씬에서 이 노드의 자식으로 놓는다. 몇 개든 되고, 글과 폭은 버튼마다 인스펙터에서 정한다
## (테마 변형 SegButton, Toggle Mode 켬, Focus Mode None, Mouse Filter Pass).
## 글쇠는 줄 하나를 통째로 고르고 ←/→ 로 옆 버튼으로 옮긴다.

## 다른 버튼을 골랐다 (index = 왼쪽부터 0). 스크립트가 selected 를 바꿀 때는 알리지 않는다
signal picked(index: int)

## 켜진 버튼 (왼쪽부터 0)
@export var selected := 0:
	set(v):
		selected = v
		_refresh()


func _ready() -> void:
	for i in get_child_count():
		var button: Button = get_child(i)
		button.pressed.connect(_pick.bind(i))
	_refresh()


func _gui_input(event: InputEvent) -> void:
	for q: Array in [[&"ui_left", -1], [&"ui_right", 1]]:
		if event.is_action_pressed(q[0], true):
			_pick(clampi(selected + q[1], 0, _shown() - 1))
			accept_event()


func _pick(index: int) -> void:
	var changed := index != selected
	selected = index  # 켜진 버튼을 다시 눌러도 꺼지지 않게 모양을 늘 다시 맞춘다
	if changed:
		picked.emit(index)


# 보이는 버튼 수 (남는 버튼은 뒤에서부터 숨겨 둔다)
func _shown() -> int:
	return get_children().filter(func(b): return b.visible).size()


func _refresh() -> void:
	if not is_node_ready():
		return
	for i in get_child_count():
		(get_child(i) as Button).set_pressed_no_signal(i == selected)
