class_name UpgradeOffer
extends LookButton
## 강화 후보 한 장 (`Scenes/ui/shop_screen/upgrade_offer.tscn`): 카드와, 그 밑에 지금 카드에서 달라지는 것.
## 가리키거나 골라 두면 떠오르고 등불색 테두리가 생긴다. 누르면 pressed (골라 두기만 한다 — 정하는 것은 "강화" 버튼).

## 떠오르는 높이 (px)
@export var raise_height := 18.0
## 카드와 달라지는 것 사이 (px)
@export var change_gap := 24.0
## 하나씩 나타나는 간격 (초)
@export var step := 0.05

## 이 후보
var card: CardData
## 골라 두었는지
var is_chosen := false:
	set(v):
		is_chosen = v
		_show_look()


## 후보 카드를 적는다. was = 지금 카드, unit = 카드 주인
func set_card(c: CardData, was: CardData, unit: UnitData) -> void:
	card = c
	%Card.set_card(c, unit)
	%Change.text = "\n".join(CardChange.lines(was, c))
	custom_minimum_size.y = %Card.size.y
	size.y = %Card.size.y


## 아래에서 올라오며 나타난다. order = 왼쪽부터 몇 번째
func appear(order: int) -> void:
	%Player.play(&"appear")
	%Player.advance(0.0)
	if not GameSettings.ink_motion:
		%Player.advance(%Player.current_animation_length)
	elif order > 0:
		%Player.pause()
		get_tree().create_timer(order * step).timeout.connect(%Player.play)


## 달라지는 것을 적을 높이. 후보마다 카드 길이가 달라도 한 줄에 맞춘다 (UpgradePick)
func set_change_y(y: float) -> void:
	%Change.position.y = y + change_gap


func _show_look() -> void:
	var lit := is_looked or is_chosen
	%Lift.position.y = -raise_height if lit else 0.0
	%Card.selected = lit
	%Change.add_theme_color_override("font_color", UiInk.LAMP if lit else UiInk.GREY)
	if is_looked:
		%Card.show_tips()
	else:
		%Card.hide_tips()
