class_name SwapChoice
extends Button
## 가방이 가득 찼을 때 버릴 아이템 하나 (`swap_choice.tscn`): 그림 · 이름 · 설명. 보상 화면에 다섯 칸 놓여 있다. 누르면 pressed.

## 가리켰거나(true) 떠났다(false)
signal looked(on: bool)

## 이 칸의 아이템 (없으면 빈자리)
var item: ConsumableData

var _looked := false


func _ready() -> void:
	mouse_entered.connect(look.bind(true))
	mouse_exited.connect(look.bind(false))
	focus_exited.connect(look.bind(false))
	draw.connect(_on_draw)
	_paint()


## 아이템으로 칸을 채운다
func set_item(data: ConsumableData) -> void:
	item = data
	_looked = false
	%Picture.texture = data.picture()
	%Name.text = data.loc_name()
	%Text.text = data.one_line()
	_paint()


## 가리킨 모습으로 바꾸거나 되돌린다
func look(on: bool) -> void:
	if _looked == on or item == null:
		return
	_looked = on
	_paint()
	looked.emit(on)


## 아래에서 올라오며 나타난다
func appear() -> void:
	show()
	%Player.play("appear")
	if not GameSettings.ink_motion:
		%Player.advance(%Player.current_animation_length)


# 글쇠로 고르는 중(테두리가 보이는 포커스)이면 마우스를 올린 것과 같다
func _on_draw() -> void:
	if has_focus(true):
		look(true)
	elif has_focus() and not is_hovered():
		look(false)


func _paint() -> void:
	%Edge.color = UiInk.LAMP if _looked else UiInk.WHITE
	%Ring.visible = _looked
	%Name.add_theme_color_override("font_color", UiInk.LAMP if _looked else UiInk.WHITE)
