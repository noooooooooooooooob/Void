class_name ShopScreen
extends Control
## 상점 (`Scenes/ui/shop_screen/shop_screen.tscn`). 의뢰 지도에서 상점 칸으로 들어오면 열린다 (StageRun.scene_for).
## 거래 규칙은 Shop(순수 로직)이 하고, 여기서는 진열을 그리고 누름을 Shop 에 넘긴다.
## 규칙: docs/superpowers/specs/2026-11-17-shop-design.md
##
## - 위 칸: 카드 다섯 (ShopCard). 가리키면 펼쳐지고, 그 카드가 들어갈 덱의 주인에게 테두리가 생긴다
## - 아래 칸: 소비 아이템 셋과 카드 빼기·카드 강화 (ShopThing)
## - 맨 아래: 살아 있는 사람들 · 가방(끌어서 버리기) · 나가기
## - 카드 빼기·강화는 DeckPick 에서 카드를 고르고, 강화는 UpgradePick 에서 전후를 견주어 정한다
## 자리와 모양은 모두 씬에서 고친다. ESC = 열린 것 닫기 → 설정.

## 날아가는 것 하나의 틀
const FLIGHT := preload("res://Scenes/ui/flight/flight.tscn")

## 가격·진열 개수 (보통 res://shop/shop_data.tres)
@export var shop_data: ShopData
## 의뢰 없이 바로 실행했을 때(F6) 가지고 시작하는 조각
@export var test_shards := 200

@export_group("날아가는 것")  # i18n-ignore 에디터 인스펙터 묶음 이름
## 산 것이 주인·가방까지 날아가는 시간 (초)
@export var fly_time := 0.26
## 날아가는 카드의 크기: 떠날 때 / 닿을 때 (px)
@export var card_size_from := Vector2(192, 210)
@export var card_size_to := Vector2(27, 39)
## 카드가 닿는 자리: 주인의 발밑에서 얼마나 위인지 (px)
@export var card_above_feet := 84.0

## 이번 상점의 진열과 거래
var shop: Shop
## 게임의 카드 전부 (강화할 수 있는 카드인지 볼 때)
var pool: Array[CardData] = []

var _pick_unit: BattleUnit = null   # 강화하려고 고른 카드의 주인
var _pick_index := -1               # 강화하려고 고른 카드의 의뢰 덱 칸
var _upgrading := false             # DeckPick 을 강화하려고 열었는지 (아니면 빼기)
var _left := false                  # 나가기를 눌렀는지 (두 번 눌러도 한 번만)


func _enter_tree() -> void:
	# 의뢰 없이 바로 실행했을 때: 시험 의뢰로
	if not StageRun.is_active():
		StageRun.start_run()
		StageRun.wallet.add(test_shards)


func _ready() -> void:
	# 1. 이번 상점: 살아 있는 사람만 (HP 0 으로 빠진 사람은 상점에서도 빠진다)
	if shop_data == null:
		shop_data = ShopData.new()
	pool = CardPool.load_all()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	shop = Shop.new(shop_data, StageRun.living_party(), StageRun.wallet, StageRun.inventory, pool, StageRun.item_pool(), rng)
	# 2. 진열
	var card_slots := %Cards.get_children()
	for i in card_slots.size():
		card_slots[i].visible = i < shop.cards.size()
		if i < shop.cards.size():
			card_slots[i].set_offer(shop.cards[i], shop.card_owners[i])
			card_slots[i].pressed.connect(_buy_card.bind(i))
			card_slots[i].looked.connect(_on_card_looked.bind(card_slots[i]))
	var item_slots := %Items.get_children()
	for i in item_slots.size():
		item_slots[i].visible = i < shop.items.size()
		if i < shop.items.size():
			item_slots[i].set_item(shop.items[i])
			item_slots[i].pressed.connect(_buy_item.bind(i))
	for thing: ShopThing in item_slots + [%Remove, %Upgrade]:
		thing.looked.connect(_on_thing_looked.bind(thing))
	%Party.set_party(StageRun.living_party())
	# 3. 버튼과 고르는 화면들
	%Remove.pressed.connect(_open_deck.bind(false))
	%Upgrade.pressed.connect(_open_deck.bind(true))
	%LeaveButton.pressed.connect(leave)
	%SettingsButton.pressed.connect(%SettingsPanel.open)
	%BagPanel.discard_requested.connect(_on_discard)
	%BagPanel.item_pressed.connect(%BagPanel.hold)
	%BagPanel.item_released.connect(%BagPanel.hold.bind(-1).unbind(1))
	%DeckPick.covered.connect(_on_covered)
	%DeckPick.picked.connect(_on_deck_picked)
	%DeckPick.refused.connect(_say.bind("UI_SHOP_NO_UPGRADE"))
	%DeckPick.closed.connect(_back_to_shop)
	%UpgradePick.confirmed.connect(_on_upgrade_confirmed)
	%UpgradePick.other_requested.connect(_back_to_deck)
	%UpgradePick.closed.connect(_back_to_shop)
	%Tip.hide()
	refresh()
	%LeaveButton.grab_focus(true)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if %UpgradePick.visible:
		_back_to_deck()
	elif %DeckPick.visible:
		%DeckPick.close()
	else:
		%SettingsPanel.open()
	get_viewport().set_input_as_handled()


## 조각 수, 살 수 있는지, 가방을 지금에 맞춘다
func refresh() -> void:
	var purse := StageRun.wallet
	%ShardCount.text = str(purse.shards)
	for c in cards():
		c.set_price(shop_data.card_price, purse.can_pay(shop_data.card_price))
	for i in items():
		i.set_price(shop_data.item_price, purse.can_pay(shop_data.item_price))
	%Remove.set_price(shop_data.remove_price, purse.can_pay(shop_data.remove_price))
	%Upgrade.set_price(shop_data.upgrade_price, purse.can_pay(shop_data.upgrade_price))
	%BagPanel.show_items(StageRun.inventory.items, true, -1)


## 진열한 카드들 (팔린 자리 포함, 왼쪽부터)
func cards() -> Array[ShopCard]:
	var out: Array[ShopCard] = []
	out.assign(%Cards.get_children().filter(func(c): return c.visible))
	return out


## 진열한 아이템들 (팔린 자리 포함, 왼쪽부터)
func items() -> Array[ShopThing]:
	var out: Array[ShopThing] = []
	out.assign(%Items.get_children().filter(func(i): return i.visible))
	return out


## 나가기: 이 칸을 끝내고 지도로 (다시 들어올 수 없다)
func leave() -> void:
	if not _left:
		_left = true
		StageRun.complete_node()


# ---------------- 사기 ----------------

func _buy_card(i: int) -> void:
	var offer := cards()[i]
	if offer.is_sold or not _can_pay(shop_data.card_price):
		return
	shop.buy_card(i)
	offer.set_sold()
	refresh()
	_say_with("UI_SHOP_BOUGHT", offer.card, offer.owner_unit)
	# 카드가 작아지며 주인에게 날아간다
	for p: PartyFigure in %Party.people():
		if p.unit == offer.owner_unit:
			var f := _flight()
			f.show_card(offer.card.category, card_size_from, card_size_to)
			_send(f, offer, p.global_position - Vector2(0.0, card_above_feet))


func _buy_item(i: int) -> void:
	var thing := items()[i]
	if thing.is_sold or not _can_pay(shop_data.item_price):
		return
	if StageRun.inventory.is_full():
		_say("UI_SHOP_BAG_FULL")
		return
	shop.buy_item(i)
	thing.set_sold()
	refresh()
	# 그림이 가방의 새 칸으로 날아간다. 닿을 때까지 그 칸은 비어 보인다
	if GameSettings.ink_motion:
		var slot: ItemSlot = %BagPanel.slots()[StageRun.inventory.items.size() - 1]
		slot.set_concealed(true)
		var f := _flight()
		f.show_item(thing.picture)
		f.arrived.connect(slot.set_concealed.bind(false))
		_send(f, thing, slot.get_global_rect().get_center())


# 조각이 모자라면 그렇다고 알린다
func _can_pay(price: int) -> bool:
	if StageRun.wallet.can_pay(price):
		return true
	_say("UI_SHOP_POOR")
	return false


func _flight() -> Flight:
	var f: Flight = FLIGHT.instantiate()
	%Flights.add_child(f)
	f.seconds = fly_time
	f.rise = 90.0
	return f


func _send(f: Flight, from: Control, to: Vector2) -> void:
	if GameSettings.ink_motion:
		f.fly(from.get_global_rect().get_center(), to)
	else:
		f.queue_free()


# ---------------- 가리키기 ----------------

# 누구 덱에 들어가는 카드인지
func _on_card_looked(on: bool, offer: ShopCard) -> void:
	var party: PartyCrowd = get_node_or_null("%Party")  # null = 화면이 지워지는 중
	if party:
		for p in party.people():
			p.light(on and not offer.is_sold and p.unit == offer.owner_unit)


func _on_thing_looked(on: bool, thing: ShopThing) -> void:
	var tip: InfoTip = get_node_or_null("%Tip")  # null = 화면이 지워지는 중
	if tip == null:
		return
	tip.visible = on and not thing.is_sold
	if tip.visible:
		var poor: bool = thing.get_node("%Price").is_poor
		tip.show_text(thing.title(), thing.note() + ("\n" + tr("UI_SHOP_POOR_NOTE") if poor else ""))
		tip.place_above(thing.get_global_rect())


# ---------------- 카드 빼기 · 카드 강화 ----------------

func _open_deck(upgrading: bool) -> void:
	if shop.party.is_empty() or not _can_pay(shop_data.upgrade_price if upgrading else shop_data.remove_price):
		return
	_upgrading = upgrading
	%Tip.hide()
	if upgrading:
		%DeckPick.open("UI_SHOP_PICK_UPGRADE", shop.party, func(c): return not CardPool.upgrade_options(c, pool).is_empty())
	else:
		%DeckPick.open("UI_SHOP_PICK_REMOVE", shop.party, func(_c): return true)


# 먹이 다 덮으면 뒤의 진열대를 숨긴다 (방향 글쇠가 뒤로 새지 않게)
func _on_covered() -> void:
	if %DeckPick.visible:
		%Page.hide()


func _on_deck_picked(unit: BattleUnit, index: int) -> void:
	var card := unit.run_deck[index]
	if not _upgrading:
		if shop.remove_card(unit, index):
			_back_to_shop()
			_say_with("UI_SHOP_REMOVED", card, unit)
		return
	_pick_unit = unit
	_pick_index = index
	%DeckPick.hide()
	%Page.hide()
	%UpgradePick.open(card, unit, shop.upgrade_choices(unit, index), shop_data.upgrade_price)


func _on_upgrade_confirmed(choice: CardData) -> void:
	var was := _pick_unit.run_deck[_pick_index]
	if shop.upgrade_card(_pick_unit, _pick_index, choice):
		_back_to_shop()
		%Toast.say(Loc.josa(tr("UI_SHOP_UPGRADED").format({"old": was.loc_name(), "new": choice.loc_name()})))


func _back_to_deck() -> void:
	%UpgradePick.hide()
	%DeckPick.show()
	%DeckPick.grab_first(not KeyFocus.in_use(self))


func _back_to_shop() -> void:
	var keys := KeyFocus.in_use(self)
	%UpgradePick.hide()
	%DeckPick.hide()
	%Page.show()
	refresh()
	(%Upgrade if _upgrading else %Remove).grab_focus(not keys)


# ---------------- 그 밖 ----------------

# 가방의 버리기 칸에 놓음
func _on_discard(index: int) -> void:
	StageRun.inventory.remove_at(index)
	refresh()


func _say(key: String) -> void:
	%Toast.say(tr(key))


func _say_with(key: String, card: CardData, of: BattleUnit) -> void:
	%Toast.say(Loc.josa(tr(key).format({"card": card.loc_name(), "name": of.data.loc_name()})))
