@tool
class_name SettingsRow
extends Control
## 설정 창의 한 줄 (`Scenes/ui/settings_panel/settings_row.tscn`). 왼쪽은 이름, 오른쪽은 고르는 것
## (ChoiceStrip·StepPick·LevelBar — 설정 창 씬에서 이 노드의 자식으로 놓는다).
## 마우스가 올라왔거나 글쇠로 고르는 중이면 이름이 등불색이 되고 앞에 등불이 켜진다.
## @tool 이라 인스펙터에서 이름을 바꾸면 에디터에도 바로 보인다.

## 줄 이름의 번역 키
@export var caption := "":
	set(v):
		caption = v
		if is_node_ready():
			%Caption.text = v

var _hovered := false
var _lit := false


func _ready() -> void:
	%Caption.text = caption
	if Engine.is_editor_hint():
		return
	mouse_entered.connect(func(): _hovered = true; _refresh())
	mouse_exited.connect(func(): _hovered = false; _refresh())
	for c in get_children():
		if c is Control and c.focus_mode == Control.FOCUS_ALL:
			# 글쇠 테두리가 나타나고 사라질 때는 focus_entered 가 안 오고 다시 그리기만 한다 (KeyFocus)
			c.draw.connect(_refresh)
			c.focus_exited.connect(_refresh)


## 지금 이 줄을 가리키고 있는가
func is_lit() -> bool:
	return _lit


func _refresh() -> void:
	_lit = _hovered or get_children().any(func(c): return c is Control and c.has_focus(true))
	%Lamp.visible = _lit
	%Caption.add_theme_color_override("font_color", UiInk.LAMP if _lit else UiInk.WHITE)
