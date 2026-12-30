class_name UpgradePick
extends Control
## 카드 강화 (`Scenes/ui/shop_screen/upgrade_pick.tscn`): 왼쪽에 지금 카드, 오른쪽에 후보 최대 세 장.
## 후보를 하나 골라 두고 "강화"를 눌러야 바뀐다. "다른 카드" = 카드 고르기로, "그만둔다" = 상점으로.

## 이 후보로 강화한다
signal confirmed(choice: CardData)
## 다른 카드를 고르겠다
signal other_requested
## 그만둔다
signal closed

## "강화" 버튼의 글씨 크기: 고른 뒤 / 아직 안 골랐을 때 (px)
@export var ready_font := 78
@export var waiting_font := 54

var _chosen: UpgradeOffer


func _ready() -> void:
	hide()
	for offer: UpgradeOffer in %Offers.get_children():
		offer.pressed.connect(_choose.bind(offer))
	%Confirm.pressed.connect(func(): confirmed.emit(_chosen.card))
	%Other.pressed.connect(func(): other_requested.emit())
	%Stop.pressed.connect(func(): closed.emit())


## 연다. card = 지금 카드, of = 카드 주인, choices = 후보들, price = 값
func open(card: CardData, of: BattleUnit, choices: Array[CardData], price: int) -> void:
	%Title.text = tr("UI_SHOP_UPGRADE_TITLE") % card.loc_name()
	%Now.set_card(card, of.data)
	%Price.show_price(price, true)
	show()
	# 1. 후보들
	var tallest: float = %Now.size.y
	var slots := %Offers.get_children()
	for i in slots.size():
		slots[i].visible = i < choices.size()
		if i < choices.size():
			slots[i].set_card(choices[i], card, of.data)
			slots[i].appear(i)
			tallest = maxf(tallest, slots[i].size.y)
	# 2. 카드 밑의 글은 가장 긴 카드에 맞춰 한 줄로
	for offer in offers():
		offer.set_change_y(tallest)
	%NowText.position.y = %Now.position.y + tallest + offers()[0].change_gap
	# 3. 아직 고르지 않았다
	_choose(null)
	offers()[0].grab_focus(not KeyFocus.in_use(self))


## 지금 보이는 후보들
func offers() -> Array[UpgradeOffer]:
	var out: Array[UpgradeOffer] = []
	out.assign(%Offers.get_children().filter(func(o): return o.visible))
	return out


func _choose(which: UpgradeOffer) -> void:
	_chosen = which
	for offer in offers():
		offer.is_chosen = offer == which
	%Confirm.disabled = which == null
	%Confirm.text = "UI_SHOP_UPGRADE_BTN" if which else "UI_SHOP_PICK_UPGRADE_TO"
	%Confirm.add_theme_font_size_override("font_size", ready_font if which else waiting_font)
	%PriceBack.visible = which != null
