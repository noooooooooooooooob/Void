class_name RewardCard
extends Button
## 고를 수 있는 카드 한 장 (`reward_card.tscn`): 카드와 그 밑의 주인 이름. 보상 화면에 세 장 놓여 있다.
## 마우스를 올리거나 글쇠로 고르면 카드가 떠오르고 "홍연 덱에 넣기" 로 바뀐다. 누르면 pressed.

## 떠오르거나(true) 내려왔다(false)
signal looked(on: bool)

## 떠오르는 높이 (px)
@export var raise_height := 18.0
## 카드와 주인 이름 사이 (px)
@export var owner_gap := 15.0

## 보이는 카드 (없으면 빈자리)
var card: CardData

var _owner_name := ""
var _looked := false


func _ready() -> void:
	mouse_entered.connect(look.bind(true))
	mouse_exited.connect(look.bind(false))
	focus_exited.connect(look.bind(false))
	draw.connect(_on_draw)
	_paint()


## 카드와 주인. 주인의 그림으로 카드 그림을 그린다
func set_card(c: CardData, of: BattleUnit) -> void:
	card = c
	_owner_name = of.data.loc_name()
	_looked = false
	var view: CardView = %Card
	view.set_card(c, of.data)
	custom_minimum_size = view.size
	%Owner.position.y = view.size.y + owner_gap
	_paint()


## 떠오르게 하거나 내린다
func look(on: bool) -> void:
	if _looked == on or card == null:
		return
	_looked = on
	_paint()
	if on:
		%Card.show_tips()
	else:
		%Card.hide_tips()
	looked.emit(on)


## 카드 밑의 글
func owner_text() -> String:
	return %Owner.text


## 카드의 가운데 (화면 좌표)
func center() -> Vector2:
	return %Card.get_global_rect().get_center()


## 아래에서 올라오며 나타난다
func appear() -> void:
	show()
	%Player.play("appear")
	if not GameSettings.ink_motion:
		%Player.advance(%Player.current_animation_length)


# 글쇠로 고르는 중(테두리가 보이는 포커스)이면 마우스를 올린 것처럼 떠오른다. 포커스 표시가 바뀌면 다시 그려지므로 여기서 본다
func _on_draw() -> void:
	if has_focus(true):
		look(true)
	elif has_focus() and not is_hovered():
		look(false)


func _paint() -> void:
	%Lift.position.y = -raise_height if _looked else 0.0
	%Card.selected = _looked
	%Owner.text = tr("UI_REWARD_TO_DECK") % _owner_name if _looked else _owner_name
	%Owner.add_theme_color_override("font_color", UiInk.LAMP if _looked else UiInk.GREY)
