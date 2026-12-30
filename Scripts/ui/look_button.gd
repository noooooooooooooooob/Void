class_name LookButton
extends Button
## 가리키면 모습이 달라지는 버튼의 바탕. 마우스를 올리거나 방향 글쇠로 고르면(테두리가 보이는 포커스) looked 를 한 번만 알린다.
## 상점의 진열(ShopCard·ShopThing), 덱에서 고르는 카드(DeckPickCard), 강화 후보(UpgradeOffer)가 이어받아 _show_look() 만 채운다.

## 가리켰다(true) / 떠났다(false)
signal looked(on: bool)

## 지금 가리키는 중인지
var is_looked := false


func _ready() -> void:
	mouse_entered.connect(look.bind(true))
	mouse_exited.connect(look.bind(false))
	focus_exited.connect(look.bind(false))
	draw.connect(_on_draw)


## 가리킨 모습으로 바꾸거나 되돌린다
func look(on: bool) -> void:
	if is_looked == on:
		return
	is_looked = on
	_show_look()
	looked.emit(on)


## 이어받은 버튼이 채운다: is_looked 에 맞는 모습
func _show_look() -> void:
	pass


# 글쇠로 고르는 중이면 마우스를 올린 것과 같다. 포커스 표시가 바뀌면 다시 그려지므로 여기서 본다 (KeyFocus)
func _on_draw() -> void:
	if has_focus(true):
		look(true)
	elif has_focus() and not is_hovered():
		look(false)
