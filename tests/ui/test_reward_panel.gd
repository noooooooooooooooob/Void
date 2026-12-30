extends GutTest
# 전투가 끝난 뒤의 화면 (2026-12-30): 큰 글자("이겼다"/"쓰러졌다") → 이겼으면 보상.
# 보상은 전부 줄을 눌러야 받는다 (사용자 결정). 카드 줄은 왼쪽에 3장이 열리고, 가방이 가득 차면 버릴 것을 고른다.

const PANEL := preload("res://Scenes/ui/battle_screen/reward_panel.tscn")

var _purse: Wallet
var _bag: Inventory
var _owner_a: BattleUnit
var _owner_b: BattleUnit


func before_each() -> void:
	_purse = Wallet.new()
	_bag = Inventory.new()
	_owner_a = _unit("홍연")
	_owner_b = _unit("세리안")


func after_each() -> void:
	GameSettings.ink_motion = true


func _unit(name_: String) -> BattleUnit:
	var u := Fixture.unit(BattleTypes.Side.ALLY, Vector2i.ZERO, {"hp": 100})
	u.data.name_loc = {"ko": name_}
	return u


func _item(name_: String) -> ConsumableData:
	var i := ConsumableData.new()
	i.name_loc = {"ko": name_}
	i.description_loc = {"ko": name_ + " 설명"}
	return i


func _card(name_: String) -> CardData:
	var c := CardData.new()
	c.name_loc = {"ko": name_}
	c.description_loc = {"ko": "맨 앞 적에게 ATK 100%"}
	c.category = "attack"
	return c


func _reward(shards := 20, drop := "폭탄", n_cards := 3) -> BattleReward:
	var cards: Array[CardData] = []
	var owners: Array[BattleUnit] = []
	for i in n_cards:
		cards.append(_card("카드%d" % i))
		owners.append(_owner_a if i != 1 else _owner_b)
	return BattleReward.new(shards, _item(drop) if drop != "" else null, cards, owners)


# 보상 화면이 열린 상태까지 (큰 글자는 건너뛴다)
func _open(r: BattleReward) -> RewardPanel:
	var p: RewardPanel = PANEL.instantiate()
	add_child_autofree(p)
	p.open(r, _bag, _purse)
	p.skip()
	return p


func _fill_bag(n := Inventory.CAPACITY) -> void:
	for i in n:
		_bag.add(_item("헌약%d" % i))


func _titles(p: RewardPanel) -> Array:
	return p.rows().map(func(r): return r.title())


# --- 받기 ---

func test_nothing_is_received_on_opening() -> void:
	var p := _open(_reward())
	assert_eq(_titles(p), ["공허 조각 20", "폭탄", tr("UI_REWARD_CARD")])
	assert_true(p.rows().all(func(r): return not r.is_taken))
	assert_eq(_purse.shards, 0)
	assert_eq(_bag.items.size(), 0)
	assert_eq(_owner_a.run_deck.size(), 0)


func test_only_what_is_there_gets_a_row() -> void:
	assert_eq(_titles(_open(_reward(50, "", 0))), ["공허 조각 50"])
	assert_eq(_titles(_open(_reward(0, "폭탄", 0))), ["폭탄"])


func test_shard_row_is_received_once() -> void:
	var p := _open(_reward())
	var row: RewardRow = p.rows()[0]
	row.pressed.emit()
	assert_eq(_purse.shards, 20)
	assert_true(row.is_taken)
	assert_eq(row.line(), tr("UI_REWARD_TAKEN"))
	row.pressed.emit()
	assert_eq(_purse.shards, 20)
	assert_eq(_titles(p).size(), 3, "받은 줄도 흐리게 남는다")


func test_item_row_goes_to_the_bag() -> void:
	var p := _open(_reward())
	p.rows()[1].pressed.emit()
	assert_eq(_bag.items.size(), 1)
	assert_true(p.rows()[1].is_taken)
	assert_eq(p.rows()[1].line(), tr("UI_REWARD_IN_BAG"))
	assert_eq(p.choice(), RewardPanel.Choice.NONE)


# --- 카드: 줄 → 3장 → 하나 ---

func test_card_row_opens_three_cards() -> void:
	var p := _open(_reward())
	p.rows()[2].pressed.emit()
	assert_eq(p.choice(), RewardPanel.Choice.CARDS)
	assert_true(p.rows()[2].selected)
	assert_eq(p.offers().size(), 3)
	assert_eq(p.offers()[1].card.loc_name(), "카드1")
	assert_eq(p.offers()[1].owner_text(), "세리안", "카드 밑에 주인 이름")
	assert_false(p.rows()[2].is_taken, "아직 받은 게 아니다")


func test_picking_a_card_puts_it_in_its_owners_deck() -> void:
	var r := _reward()
	var want := r.cards[1]
	var p := _open(r)
	p.rows()[2].pressed.emit()
	p.offers()[1].pressed.emit()
	assert_eq(_owner_b.run_deck, [want] as Array[CardData])
	assert_eq(_owner_a.run_deck.size(), 0)
	assert_eq(p.choice(), RewardPanel.Choice.NONE)
	assert_true(p.rows()[2].is_taken)
	assert_eq(p.rows()[2].title(), "카드1")
	assert_eq(p.rows()[2].line(), tr("UI_REWARD_IN_DECK") % "세리안")


func test_hovered_card_says_whose_deck() -> void:
	var p := _open(_reward())
	p.rows()[2].pressed.emit()
	p.offers()[0].look(true)
	assert_eq(p.offers()[0].owner_text(), tr("UI_REWARD_TO_DECK") % "홍연")
	p.offers()[0].look(false)
	assert_eq(p.offers()[0].owner_text(), "홍연")


func test_later_keeps_the_same_three_cards() -> void:
	var r := _reward()
	var before := r.cards.duplicate()
	var p := _open(r)
	p.rows()[2].pressed.emit()
	assert_true(p.cancel())
	assert_eq(p.choice(), RewardPanel.Choice.NONE)
	assert_false(p.rows()[2].is_taken)
	p.rows()[2].pressed.emit()
	assert_eq(p.offers().map(func(o): return o.card), before)
	p.get_node("%Later").pressed.emit()
	assert_eq(p.choice(), RewardPanel.Choice.NONE)
	assert_false(p.cancel(), "열린 것이 없으면 취소할 것도 없다")


func test_pressing_the_open_row_again_closes_it() -> void:
	var p := _open(_reward())
	p.rows()[2].pressed.emit()
	p.rows()[2].pressed.emit()
	assert_eq(p.choice(), RewardPanel.Choice.NONE)
	assert_false(p.rows()[2].selected)


func test_two_candidates_show_two_cards() -> void:
	var p := _open(_reward(20, "", 2))
	assert_eq(p.rows()[1].line(), tr("UI_REWARD_CARD_LINE").format({"count": 2}))
	p.rows()[1].pressed.emit()
	assert_eq(p.offers().size(), 2)


# --- 가방이 가득 찼을 때 ---

func test_full_bag_asks_what_to_discard() -> void:
	_fill_bag()
	var p := _open(_reward())
	assert_eq(p.rows()[1].note(), tr("UI_BAG_COUNT").format({"count": 5, "max": 5}))
	p.rows()[1].pressed.emit()
	assert_eq(p.choice(), RewardPanel.Choice.SWAP)
	assert_eq(p.swaps().map(func(w): return w.item.loc_name()), ["헌약0", "헌약1", "헌약2", "헌약3", "헌약4"])
	assert_eq(p.swap_line(), Loc.josa(tr("UI_REWARD_NO_ROOM") % "폭탄"))
	p.swaps()[2].look(true)
	assert_eq(p.swap_line(), Loc.josa(tr("UI_REWARD_SWAP").format({"old": "헌약2", "new": "폭탄"})))
	assert_eq(_bag.items[2].loc_name(), "헌약2", "올려 보기만 해서는 아무것도 안 바뀐다")


func test_swapping_replaces_only_that_slot() -> void:
	_fill_bag()
	var p := _open(_reward())
	p.rows()[1].pressed.emit()
	p.swaps()[2].pressed.emit()
	assert_eq(_bag.items.map(func(i): return i.loc_name()), ["헌약0", "헌약1", "폭탄", "헌약3", "헌약4"])
	assert_true(p.rows()[1].is_taken)
	assert_eq(p.rows()[1].line(), Loc.josa(tr("UI_REWARD_SWAPPED") % "헌약2"))
	assert_eq(p.choice(), RewardPanel.Choice.NONE)


func test_full_bag_later_keeps_the_item_row() -> void:
	_fill_bag()
	var p := _open(_reward())
	p.rows()[1].pressed.emit()
	assert_true(p.cancel())
	assert_false(p.rows()[1].is_taken)
	assert_eq(_bag.items[0].loc_name(), "헌약0")


func test_can_jump_from_cards_to_swap() -> void:
	_fill_bag()
	var p := _open(_reward())
	p.rows()[2].pressed.emit()
	p.rows()[1].pressed.emit()
	assert_eq(p.choice(), RewardPanel.Choice.SWAP)
	assert_true(p.rows()[1].selected)
	assert_false(p.rows()[2].selected)
	assert_false(p.get_node("%Offers").visible)
	assert_true(p.get_node("%Swaps").visible)


# --- 계속 ---

func test_continue_works_any_time_and_leaves_the_rest() -> void:
	var p := _open(_reward())
	watch_signals(p)
	p.get_node("%Continue").pressed.emit()
	assert_signal_emitted(p, "closed")
	assert_eq(_purse.shards, 0)
	assert_eq(_bag.items.size(), 0)


func test_continue_lights_up_when_everything_is_received() -> void:
	var p := _open(_reward(20, "폭탄", 0))
	assert_eq(p.get_node("%Continue").theme_type_variation, &"")
	assert_true(p.get_node("%LeaveNote").visible, "안 받은 것은 두고 간다")
	p.rows()[0].pressed.emit()
	p.rows()[1].pressed.emit()
	assert_eq(p.get_node("%Continue").theme_type_variation, &"LampButton")
	assert_false(p.get_node("%LeaveNote").visible)


# --- 내가 가진 것 (오른쪽 위) ---

func test_shows_purse_and_bag() -> void:
	_purse.add(35)
	_fill_bag(1)
	GameSettings.ink_motion = false
	var p := _open(_reward())
	assert_eq(p.get_node("%Shards").text, "35")
	assert_eq(p.get_node("%Bag").names(), PackedStringArray(["헌약0"]))
	p.rows()[0].pressed.emit()
	p.rows()[1].pressed.emit()
	assert_eq(p.get_node("%Shards").text, "55")
	assert_eq(p.get_node("%Bag").names(), PackedStringArray(["헌약0", "폭탄"]))


func test_counter_waits_for_the_flying_shards() -> void:
	_purse.add(35)
	var p := _open(_reward())
	p.rows()[0].pressed.emit()
	assert_eq(_purse.shards, 55, "받은 것은 바로 들어간다")
	assert_eq(p.get_node("%Shards").text, "35", "숫자는 조각이 날아가 닿을 때 오른다")
	await wait_until(func(): return p.get_node("%Shards").text == "55", 3.0)
	assert_eq(p.get_node("%Shards").text, "55")


# --- 여러 종류 ---

func test_many_rows_scroll() -> void:
	var p := _open(_reward())
	for i in 5:
		p.add_row().set_item(_item("덤%d" % i))
	await wait_physics_frames(3)
	var scroll: ScrollContainer = p.get_node("%Scroll")
	assert_eq(p.rows().size(), 8)
	assert_gt(scroll.get_v_scroll_bar().max_value, scroll.size.y, "넘치면 굴릴 수 있다")
	p.rows()[7].grab_focus()
	await wait_physics_frames(2)
	assert_true(scroll.get_global_rect().grow(1).encloses(p.rows()[7].get_global_rect()), "글쇠로 내려가면 따라 굴러간다")


# --- 글쇠 ---

func test_first_row_has_focus_not_continue() -> void:
	var p := _open(_reward())
	assert_true(p.rows()[0].has_focus(), "스페이스 한 번에 보상을 두고 가지 않게")


func test_focus_moves_on_after_receiving() -> void:
	var p := _open(_reward(20, "폭탄", 0))
	p.rows()[0].grab_focus()
	p.rows()[0].pressed.emit()
	assert_true(p.rows()[1].has_focus())
	p.rows()[1].pressed.emit()
	assert_true(p.get_node("%Continue").has_focus())


func test_opening_and_closing_cards_moves_focus() -> void:
	var p := _open(_reward())
	p.rows()[2].pressed.emit()
	await wait_until(func(): return p.offers()[0].has_focus(), 2.0)
	assert_true(p.offers()[0].has_focus())
	p.cancel()
	assert_true(p.rows()[2].has_focus())


func test_number_keys_receive_rows_then_pick_cards() -> void:
	var p := _open(_reward())
	p.press_number(1)
	assert_eq(_purse.shards, 20)
	p.press_number(3)
	assert_eq(p.choice(), RewardPanel.Choice.CARDS)
	await wait_until(func(): return p.offers()[1].visible, 2.0)
	p.press_number(2)
	assert_eq(_owner_b.run_deck.size(), 1)
	p.press_number(9)
	assert_eq(p.choice(), RewardPanel.Choice.NONE)


# 카드가 아직 안 보이는데 숫자를 또 누르면 보지도 않은 카드가 골라지지 않게
func test_number_keys_wait_until_choices_are_shown() -> void:
	var p := _open(_reward())
	p.press_number(3)
	for c in p.offers():
		c.hide()
	p.press_number(2)
	assert_eq(p.choice(), RewardPanel.Choice.CARDS)
	assert_eq(_owner_b.run_deck.size(), 0)


# --- 큰 글자 → 보상 ---

func test_banner_comes_first() -> void:
	var p: RewardPanel = PANEL.instantiate()
	add_child_autofree(p)
	watch_signals(p)
	p.open(_reward(), _bag, _purse)
	assert_eq(p.get_node("%Banner").text, tr("UI_BATTLE_VICTORY"))
	assert_true(p.get_node("%Banner").visible)
	assert_false(p.get_node("%Page").visible)
	assert_signal_not_emitted(p, "covered")
	p.skip()
	assert_signal_emitted(p, "covered", "덮인 사이에 전투 화면이 모습을 바꾼다")
	assert_true(p.get_node("%Page").visible)
	assert_false(p.get_node("%Banner").visible)


func test_banner_turns_into_the_page_by_itself() -> void:
	var p: RewardPanel = PANEL.instantiate()
	add_child_autofree(p)
	p.open(_reward(), _bag, _purse)
	await wait_until(func(): return p.get_node("%Page").visible, 3.0)
	assert_true(p.get_node("%Page").visible)


func test_nothing_can_be_received_during_the_banner() -> void:
	var p: RewardPanel = PANEL.instantiate()
	add_child_autofree(p)
	p.open(_reward(), _bag, _purse)
	p.press_number(1)
	assert_eq(_purse.shards, 0)


# --- 보상 없이 끝날 때 (패배, 의뢰 밖의 시험 전투) ---

func test_defeat_shows_what_was_lost_and_one_button() -> void:
	var p: RewardPanel = PANEL.instantiate()
	add_child_autofree(p)
	watch_signals(p)
	p.finish(false, "공허가 다시 덮었다", "사무소로")
	p.skip()
	assert_eq(p.get_node("%Banner").text, tr("UI_BATTLE_DEFEAT"))
	assert_eq(p.get_node("%Banner").get_theme_color("font_color"), UiInk.BAD)
	assert_eq(p.get_node("%EndLine").text, "공허가 다시 덮었다")
	assert_eq(p.get_node("%EndButton").text, "사무소로")
	assert_true(p.get_node("%End").visible)
	assert_false(p.get_node("%Page").visible)
	assert_eq(p.rows().size(), 0)
	assert_true(p.get_node("%EndButton").has_focus())
	p.get_node("%EndButton").pressed.emit()
	assert_signal_emitted(p, "closed")


func test_defeat_floods_but_a_plain_win_does_not() -> void:
	var p: RewardPanel = PANEL.instantiate()
	add_child_autofree(p)
	p.finish(false, "", "다시 하기")
	p.skip()
	assert_true(p.is_flooded())
	p.finish(true, "", "다시 하기")
	p.skip()
	assert_false(p.is_flooded(), "이긴 장면은 그대로 보인다")
	assert_eq(p.get_node("%Banner").get_theme_color("font_color"), UiInk.LAMP)


# --- 모여 선 사람들 ---

func test_party_stands_in_the_hole_with_hp() -> void:
	var p := _open(_reward())
	var party: Array[BattleUnit] = [_unit("하나"), _unit("둘"), _unit("셋"), _unit("넷")]
	party[1].hp = 36
	for n in range(1, 5):
		var spots := p.gather(party.slice(0, n))
		assert_eq(spots.size(), n)
		for at in spots:
			assert_true(p.is_in_hole(at), "%d명일 때 먹에 묻히지 않는다 %s" % [n, at])
	assert_eq(p.hp_tags().size(), 4)
	assert_eq(p.hp_tags()[1].get_node("%Number").text, "36")


func test_people_stay_visible_while_choosing() -> void:
	var p := _open(_reward())
	var spots := p.gather([_unit("하나"), _unit("둘"), _unit("셋")] as Array[BattleUnit])
	p.rows()[2].pressed.emit()
	await wait_seconds(0.4)
	for at in spots:
		assert_true(p.is_in_hole(at - Vector2(0, 60)))
