extends GutTest
# 상점 (2026-12-30 새 모습): 나무 진열대에 카드 다섯, 아래 칸에 아이템 셋과 카드 빼기·카드 강화.
# 조각이 모자라면 값이 붉고 사지지 않는다. 빼기·강화는 카드를 고르는 화면이 열리고, 강화는 전후를 견주어 보고 정한다.

const SCENE := preload("res://Scenes/ui/shop_screen/shop_screen.tscn")

func before_each():
	StageRun.end_run()
	StageRun.start_run(3)
	ScreenTransition.busy = true   # 나가기를 눌러도 검사 도중에 화면이 바뀌지 않게
	for n in StageRun.progress.nodes:
		if n.kind == StageNode.Kind.SHOP:
			StageRun.progress.entering = n

func after_each():
	ScreenTransition.busy = false
	get_tree().paused = false
	GameSettings.ink_motion = true
	StageRun.end_run()

# 값은 shop_data.tres 와 상관없이 정해 둔다 (에디터에서 바뀔 수 있음)
func _screen(shards := 0, prices := [10, 20, 30, 40], parent: Node = self) -> ShopScreen:
	StageRun.wallet.add(shards)
	var s: ShopScreen = SCENE.instantiate()
	var d := ShopData.new()
	d.card_price = prices[0]
	d.item_price = prices[1]
	d.remove_price = prices[2]
	d.upgrade_price = prices[3]
	s.shop_data = d
	parent.add_child(s)
	autofree(s)
	return s

func _item(n := "버릴약") -> ConsumableData:
	var i := ConsumableData.new()
	i.name_loc = {"ko": n}
	return i

# 의뢰 덱에 강화가 있는 카드가 든 살아 있는 파티원과 그 칸
func _upgradable() -> Array:
	for u in StageRun.living_party():
		for i in u.run_deck.size():
			if not u.run_deck[i].upgrades.is_empty():
				return [u, i]
	return []

func _said(s: ShopScreen) -> String:
	return s.get_node("%Toast/%Text").text if s.get_node("%Toast").visible else ""

func _key(s: ShopScreen, action: StringName) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	s._unhandled_input(e)


# --- 진열 ---

func test_shows_shards_and_stock():
	var s := _screen(100)
	assert_eq(s.get_node("%ShardCount").text, "100")
	assert_eq(s.cards().size(), 5)
	assert_eq(s.items().size(), mini(3, StageRun.item_pool().size()))
	for i in 5:
		assert_eq(s.cards()[i].card, s.shop.cards[i])
	assert_eq(s.cards()[0].get_node("%Price/%Number").text, "10")
	assert_eq(s.items()[0].get_node("%Price/%Number").text, "20")
	assert_eq(s.get_node("%Remove/%Price/%Number").text, "30")
	assert_eq(s.get_node("%Upgrade/%Price/%Number").text, "40")
	assert_false(s.get_node("%DeckPick").visible)
	assert_false(s.get_node("%UpgradePick").visible)

func test_fewer_offers_leave_empty_places():
	StageRun.wallet.add(0)
	var s: ShopScreen = SCENE.instantiate()
	s.shop_data = ShopData.new()
	s.shop_data.card_count = 2
	s.shop_data.item_count = 1
	add_child_autofree(s)
	assert_eq(s.cards().size(), 2)
	assert_eq(s.items().size(), 1)

func test_price_is_red_and_nothing_is_sold_when_poor():
	var s := _screen(9)
	for thing in s.cards() + s.items() + [s.get_node("%Remove"), s.get_node("%Upgrade")]:
		assert_true(thing.get_node("%Price").is_poor, str(thing.name))
	var before: int = s.shop.card_owners[0].run_deck.size()
	s.cards()[0].pressed.emit()
	assert_eq(StageRun.wallet.shards, 9)
	assert_eq(s.shop.card_owners[0].run_deck.size(), before)
	assert_eq(_said(s), tr("UI_SHOP_POOR"))
	s.get_node("%Remove").pressed.emit()
	assert_false(s.get_node("%DeckPick").visible)

func test_buying_makes_other_prices_red():
	var s := _screen(25)
	assert_false(s.items()[0].get_node("%Price").is_poor)
	s.cards()[0].pressed.emit()
	assert_true(s.items()[0].get_node("%Price").is_poor)
	assert_false(s.cards()[1].get_node("%Price").is_poor)


# --- 카드 사기 ---

func test_card_opens_up_when_looked_at():
	var s := _screen(100)
	var c := s.cards()[1]
	assert_false(c.get_node("%Open").visible)
	c.mouse_entered.emit()
	assert_true(c.get_node("%Open").visible)
	assert_eq(c.get_node("%BuyPlate").text, "UI_SHOP_BUY")
	var who: Array = s.get_node("%Party").people().filter(func(p): return p.is_lit())
	assert_eq(who.map(func(p): return p.unit), [s.shop.card_owners[1]], "누구 덱에 들어가는지")
	c.mouse_exited.emit()
	assert_false(c.get_node("%Open").visible)
	assert_true(s.get_node("%Party").people().all(func(p): return not p.is_lit()))

func test_open_card_catches_the_mouse_down_to_the_buy_plate():
	var s := _screen(100)
	var c := s.cards()[0]
	var plate: Control = c.get_node("%BuyPlate")
	var at: Vector2 = c.get_global_transform().affine_inverse() * plate.get_global_rect().get_center()
	assert_false(c._has_point(at) and not c.size.y >= at.y)
	c.look(true)
	at = c.get_global_transform().affine_inverse() * plate.get_global_rect().get_center()
	assert_true(c._has_point(at))

func test_poor_plate_says_so():
	var s := _screen(0)
	s.cards()[0].look(true)
	assert_eq(s.cards()[0].get_node("%BuyPlate").text, "UI_SHOP_SHORT")

func test_buy_card():
	var s := _screen(100)
	var owner: BattleUnit = s.shop.card_owners[0]
	var card: CardData = s.shop.cards[0]
	var before := owner.run_deck.size()
	s.cards()[0].look(true)
	s.cards()[0].pressed.emit()
	assert_eq(s.get_node("%ShardCount").text, "90")
	assert_eq(owner.run_deck.size(), before + 1)
	assert_true(s.cards()[0].is_sold)
	assert_true(s.cards()[0].get_node("%Sold").visible)
	assert_false(s.cards()[0].get_node("%Open").visible)
	assert_string_contains(_said(s), card.loc_name())
	assert_string_contains(_said(s), owner.data.loc_name())
	s.cards()[0].pressed.emit()
	assert_eq(StageRun.wallet.shards, 90, "산 자리는 다시 눌러도 아무 일 없음")


# --- 아이템 사기 ---

func test_buy_item():
	var s := _screen(100)
	s.items()[0].pressed.emit()
	assert_eq(StageRun.inventory.items.size(), 1)
	assert_eq(s.get_node("%ShardCount").text, "80")
	assert_true(s.items()[0].is_sold)

func test_full_bag_refuses():
	for i in Inventory.CAPACITY:
		StageRun.inventory.add(_item())
	var s := _screen(100)
	s.items()[0].pressed.emit()
	assert_eq(StageRun.wallet.shards, 100)
	assert_eq(_said(s), tr("UI_SHOP_BAG_FULL"))

func test_thing_tells_what_it_does():
	var s := _screen(0)
	s.items()[0].mouse_entered.emit()
	assert_true(s.get_node("%Tip").visible)
	assert_string_contains(s.get_node("%Tip/%Body").text, tr("UI_SHOP_POOR_NOTE"))
	s.items()[0].mouse_exited.emit()
	assert_false(s.get_node("%Tip").visible)

func test_discard_from_bag():
	StageRun.inventory.add(_item())
	var s := _screen(0)
	s.get_node("%BagPanel").discard_requested.emit(0)
	assert_eq(StageRun.inventory.items.size(), 0)


# --- 카드 빼기 ---

func test_remove_flow():
	var s := _screen(100)
	var u: BattleUnit = StageRun.living_party()[0]
	var before := u.run_deck.size()
	s.get_node("%Remove").pressed.emit()
	var pick: DeckPick = s.get_node("%DeckPick")
	assert_true(pick.visible)
	assert_eq(pick.get_node("%Title").text, "UI_SHOP_PICK_REMOVE")
	var total := 0
	for c in pick.cards():
		total += c.count
	assert_eq(total, before, "같은 카드는 겹쳐서 장수로")
	var gone: CardData = pick.cards()[0].card
	var copies := u.run_deck.count(gone)
	pick.cards()[0].pressed.emit()
	assert_eq(u.run_deck.size(), before - 1)
	assert_eq(u.run_deck.count(gone), copies - 1)
	assert_false(pick.visible)
	assert_eq(s.get_node("%ShardCount").text, "70")
	assert_string_contains(_said(s), gone.loc_name())

func test_tabs_are_the_living():
	var fallen: BattleUnit = StageRun.party[0]
	fallen.hp = 0
	var s := _screen(100)
	s.get_node("%Remove").pressed.emit()
	var pick: DeckPick = s.get_node("%DeckPick")
	var tabs: Array = pick.get_node("%Tabs").get_children().filter(func(t): return t.visible)
	assert_eq(tabs.map(func(t): return t.text), StageRun.living_party().map(func(u): return u.data.loc_name()))
	assert_eq(s.get_node("%Party").people().size(), StageRun.living_party().size())
	for owner in s.shop.card_owners:
		assert_ne(owner, fallen)

func test_other_member():
	var s := _screen(100)
	s.get_node("%Remove").pressed.emit()
	var pick: DeckPick = s.get_node("%DeckPick")
	pick.get_node("%Tabs").picked.emit(1)
	assert_eq(pick.unit, StageRun.living_party()[1])
	var u := pick.unit
	var before := u.run_deck.size()
	pick.cards()[0].pressed.emit()
	assert_eq(u.run_deck.size(), before - 1)

func test_close_and_escape():
	var s := _screen(100)
	var pick: DeckPick = s.get_node("%DeckPick")
	s.get_node("%Remove").pressed.emit()
	pick.get_node("%CloseButton").pressed.emit()
	assert_false(pick.visible)
	assert_true(s.get_node("%Page").visible)
	s.get_node("%Remove").pressed.emit()
	await wait_seconds(0.4)  # 먹이 다 덮을 때까지
	assert_false(s.get_node("%Page").visible, "글쇠가 뒤의 진열대로 새지 않게")
	_key(s, &"ui_cancel")
	assert_false(pick.visible)
	_key(s, &"ui_cancel")
	assert_true(s.get_node("%SettingsPanel").visible)
	s.get_node("%SettingsPanel").close()


# --- 카드 강화 ---

func test_cards_without_upgrades_are_dark():
	var s := _screen(100)
	s.get_node("%Upgrade").pressed.emit()
	var pick: DeckPick = s.get_node("%DeckPick")
	for i in StageRun.living_party().size():
		pick.get_node("%Tabs").picked.emit(i)
		for c in pick.cards():
			assert_eq(c.get_node("%Deck/%Card").is_dimmed(), CardPool.upgrade_options(c.card, s.pool).is_empty(), c.card.loc_name())
			if c.get_node("%Deck/%Card").is_dimmed():
				c.pressed.emit()
				assert_false(s.get_node("%UpgradePick").visible)
				assert_eq(_said(s), tr("UI_SHOP_NO_UPGRADE"))

func _to_upgrade(s: ShopScreen) -> Array:
	var found := _upgradable()
	assert_false(found.is_empty(), "강화가 있는 카드가 파티 덱에 있어야 함")
	s.get_node("%Upgrade").pressed.emit()
	var pick: DeckPick = s.get_node("%DeckPick")
	pick.get_node("%Tabs").picked.emit(StageRun.living_party().find(found[0]))
	for c in pick.cards():
		if c.card == found[0].run_deck[found[1]]:
			c.pressed.emit()
			break
	return found

func test_upgrade_compares_then_confirms():
	var s := _screen(100)
	var found := _to_upgrade(s)
	var u: BattleUnit = found[0]
	var i: int = found[1]
	var up: UpgradePick = s.get_node("%UpgradePick")
	assert_true(up.visible)
	var was: CardData = u.run_deck[i]
	assert_eq(up.get_node("%Now").card, was)
	assert_gt(up.offers().size(), 0)
	assert_true(up.get_node("%Confirm").disabled, "먼저 하나를 골라야 한다")
	up.offers()[0].pressed.emit()
	assert_eq(u.run_deck[i], was, "고르기만 해서는 바뀌지 않는다")
	assert_false(up.get_node("%Confirm").disabled)
	var chosen: CardData = up.offers()[0].card
	assert_eq(up.offers()[0].get_node("%Change").text, "\n".join(CardChange.lines(was, chosen)))
	up.get_node("%Confirm").pressed.emit()
	assert_eq(u.run_deck[i], chosen)
	assert_false(up.visible)
	assert_false(s.get_node("%DeckPick").visible)
	assert_true(s.get_node("%Page").visible)
	assert_eq(s.get_node("%ShardCount").text, "60")
	assert_string_contains(_said(s), chosen.loc_name())

func test_upgrade_can_go_back_to_the_cards():
	var s := _screen(100)
	_to_upgrade(s)
	s.get_node("%UpgradePick/%Other").pressed.emit()
	assert_false(s.get_node("%UpgradePick").visible)
	assert_true(s.get_node("%DeckPick").visible)
	_key(s, &"ui_cancel")
	assert_true(s.get_node("%Page").visible)

func test_stopping_the_upgrade_costs_nothing():
	var s := _screen(100)
	_to_upgrade(s)
	s.get_node("%UpgradePick").offers()[0].pressed.emit()
	s.get_node("%UpgradePick/%Stop").pressed.emit()
	assert_true(s.get_node("%Page").visible)
	assert_eq(StageRun.wallet.shards, 100)


# --- 나가기 · 시험 실행 · 마우스 ---

func test_leave_clears_the_node():
	var s := _screen(0)
	var node := StageRun.progress.entering
	s.get_node("%LeaveButton").pressed.emit()
	assert_true(node.cleared)

func test_opens_without_a_run():
	StageRun.end_run()
	var s: ShopScreen = SCENE.instantiate()
	add_child_autofree(s)
	assert_gt(s.cards().size(), 0)

func test_real_mouse():
	var view := SubViewport.new()
	view.size = Vector2i(1920, 1080)
	add_child_autofree(view)
	var s := _screen(100, [10, 20, 30, 40], view)
	await wait_physics_frames(2)
	# 1. 카드에 올리고, 펼쳐진 "산다"까지 내려가 누른다
	var c := s.cards()[2]
	_mouse(view, c.get_global_rect().get_center())
	assert_true(c.get_node("%Open").visible)
	var plate: Control = c.get_node("%BuyPlate")
	_mouse(view, plate.get_global_rect().get_center(), true)
	assert_true(c.is_sold)
	# 2. 아래 칸
	_mouse(view, s.items()[1].get_global_rect().get_center(), true)
	assert_true(s.items()[1].is_sold)
	_mouse(view, s.get_node("%Remove").get_global_rect().get_center(), true)
	await wait_seconds(0.5)
	var pick: DeckPick = s.get_node("%DeckPick")
	assert_true(pick.visible)
	_mouse(view, pick.cards()[0].get_global_rect().get_center())
	assert_true(pick.get_node("%OpenCard").visible)
	_mouse(view, pick.cards()[0].get_global_rect().get_center(), true)
	assert_eq(StageRun.wallet.shards, 40)

func _mouse(view: SubViewport, at: Vector2, click := false) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	view.push_input(move, true)
	if not click:
		return
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		view.push_input(e, true)
