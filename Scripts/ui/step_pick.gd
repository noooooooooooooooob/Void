class_name StepPick
extends Control
## 좌우 화살표로 목록을 하나씩 넘겨 고르는 칸 "◀ 1600 × 900 ▶" (`Scenes/ui/settings_panel/step_pick.tscn`).
## 지금 고른 글이 가운데에 뜨고, 목록의 끝에서는 그쪽 화살표가 어두워진다. 글쇠는 ←/→.

## 다른 항목을 골랐다 (index = items 의 번호)
signal picked(index: int)

## 고를 수 있는 글 목록
var items := PackedStringArray():
	set(v):
		items = v
		_refresh()
## 지금 고른 것 (items 의 번호). 스크립트가 바꿀 때는 picked 를 알리지 않는다
var selected := 0:
	set(v):
		selected = v
		_refresh()
## 켜면 고를 수 없다 (전체화면일 때의 창 크기). 글이 어두워진다
var disabled := false:
	set(v):
		disabled = v
		_refresh()


func _ready() -> void:
	%Previous.pressed.connect(step.bind(-1))
	%Next.pressed.connect(step.bind(1))
	_refresh()


func _gui_input(event: InputEvent) -> void:
	for q: Array in [[&"ui_left", -1], [&"ui_right", 1]]:
		if event.is_action_pressed(q[0], true):
			step(q[1])
			accept_event()


## 목록에서 way(-1 앞, 1 뒤)만큼 옮긴다. 끝이거나 고를 수 없으면 그대로
func step(way: int) -> void:
	var to := clampi(selected + way, 0, maxi(items.size() - 1, 0))
	if disabled or to == selected:
		return
	selected = to
	picked.emit(to)


## 지금 적힌 글
func text() -> String:
	return %Value.text


func _refresh() -> void:
	if not is_node_ready():
		return
	%Value.text = items[selected] if selected >= 0 and selected < items.size() else ""
	%Value.add_theme_color_override("font_color", UiInk.TEXT2 if disabled else UiInk.LAMP)
	%Previous.disabled = disabled or selected <= 0
	%Next.disabled = disabled or selected >= items.size() - 1
