extends GutTest
# 전투 화면의 의뢰 모드: 전투 노드로 들어오면 의뢰 파티를 쓰고 결과 버튼이 바뀐다.

const SCREEN := "res://Scenes/ui/battle_screen/battle_screen.tscn"

var _tmp_dir := ""  # 드랍 후보 아이템을 넣어 두는 임시 폴더

func after_each():
	StageRun.end_run()
	if _saved_bg:
		(load("res://battles/test_battle.tres") as BattleData).background = _saved_bg
		_saved_bg = null
	if _tmp_dir != "":
		var cards := _tmp_dir.path_join("cards")
		for f in DirAccess.get_files_at(cards):
			DirAccess.remove_absolute(cards.path_join(f))
		DirAccess.remove_absolute(cards)
		for f in DirAccess.get_files_at(_tmp_dir):
			DirAccess.remove_absolute(_tmp_dir.path_join(f))
		DirAccess.remove_absolute(_tmp_dir)
		_tmp_dir = ""

func _screen() -> BattleScreen:
	var s: BattleScreen = load(SCREEN).instantiate()
	s.enemy_delay = 0.0
	s.shield_effect = null  # 쉴드 막이 끝나길 기다리지 않고 바로 결과를 본다 (쉴드는 test_battle_screen_shield.gd)
	add_child_autofree(s)
	return s

func _enter_battle_node() -> void:
	StageRun.start_run(3)
	_enter_battle_kind()

func _enter_battle_kind() -> void:
	for n in StageRun.progress.nodes:
		if n.kind == StageNode.Kind.BATTLE:
			StageRun.progress.entering = n

func test_stage_battle_uses_request_background():
	var req := RequestData.new()
	req.background = load("res://Scenes/backgrounds/mines.tscn")
	StageRun.start_request(req, 3)
	_enter_battle_kind()
	var s := _screen()
	var layer: Control = s.get_node("%BackgroundLayer")
	assert_eq(layer.get_child(layer.get_child_count() - 1).scene_file_path, "res://Scenes/backgrounds/mines.tscn")

# 비는 그 칸의 날씨가 정한다: 배경 씬에 비가 저장돼 있어도 맑은 칸이면 그친다 (2026-12-27)
func test_stage_battle_rain_follows_weather():
	var want := {"rain": 0.3, "clear": 0.0, "": 0.0}
	for id in want:
		var req := RequestData.new()
		req.background = load("res://Scenes/backgrounds/mountain_shrine.tscn")
		if id != "":
			req.weathers = [load("res://weather/%s.tres" % id)]
		StageRun.start_request(req, 3)
		_enter_battle_kind()
		var s := _screen()
		var rains := s.get_node("%BackgroundLayer").find_children("*", "Rain", true, false)
		assert_eq(rains.size(), 1)
		assert_almost_eq((rains[0] as Rain).amount, want[id], 0.0001, id)
		for u in s.session.battle.units:
			assert_eq(u.get_status("weather_rain") != null, id == "rain")
		StageRun.end_run()

func test_stage_battle_gets_crystal_and_erosion_statuses():
	_enter_battle_node()
	StageRun.progress.erosion = 2
	var s := _screen()
	for u in s.session.battle.units:
		if u.side == BattleTypes.Side.ENEMY:
			assert_not_null(u.get_status("crystal_rage"))
			assert_eq(u.stacks_of("erosion"), 2)
			assert_null(u.get_status("crystal_silence"))
		else:
			assert_not_null(u.get_status("crystal_silence"))
			assert_null(u.get_status("crystal_rage"))

func test_outside_a_run_keeps_restart_button():
	var s := _screen()
	_finish(s, BattleTypes.Side.ALLY)
	assert_eq(_panel(s).get_node("%Banner").text, tr("UI_BATTLE_VICTORY"))
	assert_eq(_panel(s).get_node("%EndButton").text, tr("UI_BATTLE_RETRY"))
	assert_true(s.get_node("UiLayer").visible, "시험 전투는 장면을 덮지 않는다")

func test_stage_battle_uses_the_run_party():
	_enter_battle_node()
	var s := _screen()
	for u in StageRun.party:
		assert_true(u in s.session.battle.units)

func test_stage_battle_keeps_damage_between_battles():
	_enter_battle_node()
	var hurt: BattleUnit = StageRun.party[0]
	var first := _screen()
	hurt.hp = 7
	first.free()
	var second := _screen()
	assert_true(hurt in second.session.battle.units)
	assert_eq(hurt.hp, 7)

func test_each_stage_battle_rolls_a_new_seed():
	_enter_battle_node()
	var seeds := {}
	for i in 5:
		var s := _screen()
		seeds[s.battle_seed] = true
		s.free()
	assert_gt(seeds.size(), 1)

func test_outside_a_run_keeps_the_fixed_seed():
	var s: BattleScreen = load(SCREEN).instantiate()
	s.battle_seed = 42
	add_child_autofree(s)
	assert_eq(s.battle_seed, 42)

func test_stage_battle_leaves_out_fallen_member():
	_enter_battle_node()
	var fallen: BattleUnit = StageRun.party[0]
	fallen.hp = 0
	fallen.alive = false
	var s := _screen()
	assert_false(fallen in s.session.battle.units)

func test_stage_win_goes_on_to_the_map():
	_enter_battle_node()
	var s := _screen()
	_finish(s, BattleTypes.Side.ALLY)
	assert_eq(_panel(s).get_node("%Continue").text, "UI_BATTLE_CONTINUE")
	var at: StageNode = StageRun.progress.entering
	_panel(s).get_node("%Continue").pressed.emit()
	assert_ne(StageRun.progress.entering, at, "칸을 끝냈다")

func test_stage_loss_tells_the_place_and_goes_to_the_office():
	var req := RequestData.new()
	req.region_loc = {"ko": "북서부 · 산 신사"}
	StageRun.start_request(req, 3)
	_enter_battle_kind()
	var s := _screen()
	_finish(s, BattleTypes.Side.ENEMY)
	assert_eq(_panel(s).get_node("%EndButton").text, tr("UI_RESULT_TO_OFFICE"))
	assert_false(s.get_node("%BackButton").visible, "나가는 버튼은 하나만")
	assert_eq(_panel(s).get_node("%EndLine").text, Loc.josa(tr("UI_RESULT_LOST_LINE").format({"place": "산 신사"})))
	_panel(s).get_node("%EndButton").pressed.emit()
	assert_false(StageRun.is_active())

func test_stage_loss_without_a_place_still_reads():
	_enter_battle_node()
	var s := _screen()
	_finish(s, BattleTypes.Side.ENEMY)
	assert_false(_panel(s).get_node("%EndLine").text.contains("{"))
	assert_eq(_panel(s).get_node("%EndLine").text, tr("UI_RESULT_LOST_LINE_PLAIN"))


# --- 이긴 뒤의 모습: 정보가 걷히고 아군만 모여 선다 (2026-12-30) ---

func test_win_hides_the_battle_info_and_gathers_the_party():
	_enter_battle_node()
	var s := _screen()
	s._on_finished(BattleTypes.Side.ALLY)
	assert_true(s.get_node("UiLayer").visible, "큰 글자가 떠 있는 동안은 그대로")
	_panel(s).skip()
	assert_false(s.get_node("UiLayer").visible)
	assert_false(s.get_node("%BackButton").visible)
	for u in s.session.battle.units:
		var t: UnitToken = s._tokens[u]
		assert_eq(t.is_visible_in_tree(), u.side == BattleTypes.Side.ALLY and u.alive)
		if t.visible:
			assert_true(_panel(s).is_in_hole(s._feet_of(u) - Vector2(0, 3)), "%s 이(가) 먹에 묻히지 않는다" % u.data.loc_name())
	assert_eq(_panel(s).hp_tags().size(), StageRun.living_party().size())
	assert_true(s._cells.values().all(func(c): return c.bare), "칸의 표시도 없다")

func test_win_keeps_left_to_right_order():
	_enter_battle_node()
	var s := _screen()
	var allies: Array = s.session.battle.units.filter(func(u): return u.side == BattleTypes.Side.ALLY)
	allies.sort_custom(func(a, b): return s._feet_of(a).x < s._feet_of(b).x)
	_finish(s, BattleTypes.Side.ALLY)
	for i in allies.size() - 1:
		assert_lt(s._feet_of(allies[i]).x, s._feet_of(allies[i + 1]).x)

func test_refresh_does_not_send_them_back_to_their_cells():
	_enter_battle_node()
	var s := _screen()
	_finish(s, BattleTypes.Side.ALLY)
	var u: BattleUnit = StageRun.party[0]
	var at := s._feet_of(u)
	s.refresh()
	assert_almost_eq(s._feet_of(u), at, Vector2.ONE)

func test_restart_brings_everything_back():
	var s := _screen()
	_finish(s, BattleTypes.Side.ENEMY)
	_panel(s).get_node("%EndButton").pressed.emit()
	assert_false(_panel(s).visible)
	assert_true(s.get_node("UiLayer").visible)
	assert_true(s.get_node("%BackButton").visible)
	for u in s.session.battle.units:
		assert_true(s._tokens[u].is_visible_in_tree())
	assert_false(s._cells.values().any(func(c): return c.bare))


# --- 승리 후 보상 목록 (조각·아이템·카드, 클릭해서 챙기기) ---

func _item(n: String) -> ConsumableData:
	var i := ConsumableData.new()
	i.name_loc = {"ko": n}
	return i

# 드랍 후보가 "드랍약" 하나뿐인 임시 폴더 + 카드 후보 n_cards 장(파티 첫 캐릭터의 deck_id)인 임시 카드 폴더를 쓰는 화면.
# chance = 드랍 확률. 카드는 _tmp_dir 의 cards/ 하위 폴더 (after_each 가 지운다)
func _screen_with_pool(chance: float, n_cards := 0) -> BattleScreen:
	_tmp_dir = "user://test_drop_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(_tmp_dir)
	ResourceSaver.save(_item("드랍약"), _tmp_dir.path_join("drop.tres"))
	var card_dir := _tmp_dir.path_join("cards")
	DirAccess.make_dir_recursive_absolute(card_dir)
	var deck_id := ""
	if StageRun.is_active():
		for u in StageRun.party:   # 공용 카드만 가진 캐릭터는 deck_id 가 없다
			var ids := CardPool.deck_ids_of(u.data)
			if not ids.is_empty():
				deck_id = ids[0]
				break
	for i in n_cards:
		var c := CardData.new()
		c.id = "reward_%d" % i
		c.deck_id = deck_id
		c.name_loc = {"ko": "보상카드%d" % i}
		ResourceSaver.save(c, card_dir.path_join("c%d.tres" % i))
	var s: BattleScreen = load(SCREEN).instantiate()
	s.enemy_delay = 0.0
	s.shield_effect = null  # 쉴드 막이 끝나길 기다리지 않고 바로 결과를 본다 (쉴드는 test_battle_screen_shield.gd)
	s.item_drop_chance = chance
	s.drop_pool_dir = _tmp_dir
	s.card_pool_dir = card_dir
	add_child_autofree(s)
	return s

func test_elite_reward_matches_battle():
	# 엘리트 내용은 아직 정하지 않아서 일반 전투와 같은 보상 (보스처럼 조각만 주지 않는다)
	StageRun.start_run(3)
	for n in StageRun.progress.nodes:
		if n.kind == StageNode.Kind.ELITE:
			StageRun.progress.entering = n
	var s := _screen_with_pool(1.0, 3)
	s._on_finished(BattleTypes.Side.ALLY)
	assert_eq(s.reward.shards, StageRun.DEFAULT_BATTLE.shard_reward)
	assert_not_null(s.reward.item)
	assert_eq(s.reward.cards.size(), 3)

func _boss_node() -> StageNode:
	for n in StageRun.progress.nodes:
		if n.kind == StageNode.Kind.BOSS:
			return n
	return null

func _panel(s: BattleScreen) -> RewardPanel:
	return s.get_node("%RewardPanel")

# 전투를 끝내고 큰 글자를 건너뛴다
func _finish(s: BattleScreen, winner: int) -> void:
	s._on_finished(winner)
	_panel(s).skip()

# 아직 안 받은 보상 줄의 글자들
func _rows(s: BattleScreen) -> Array:
	return _panel(s).rows().filter(func(r): return not r.is_taken).map(func(r): return r.title())

func _row(s: BattleScreen, text: String) -> RewardRow:
	for r in _panel(s).rows():
		if r.title() == text:
			return r
	return null

func test_default_drop_chance_and_card_count():
	var s := _screen()
	assert_almost_eq(s.item_drop_chance, 0.4, 0.0001)
	assert_eq(s.card_reward_count, 3)

func test_stage_win_lists_rewards():
	_enter_battle_node()
	var s := _screen_with_pool(1.0, 4)
	_finish(s, BattleTypes.Side.ALLY)
	assert_eq(_rows(s), ["공허 조각 20", "드랍약", tr("UI_REWARD_CARD")])
	assert_eq(StageRun.wallet.shards, 0)   # 누르기 전에는 안 들어감
	assert_eq(_panel(s).get_node("%Banner").text, tr("UI_BATTLE_VICTORY"))
	assert_true(_panel(s).get_node("%Continue").is_visible_in_tree())

func test_click_shards_goes_to_the_run_wallet():
	_enter_battle_node()
	var s := _screen_with_pool(0.0)
	_finish(s, BattleTypes.Side.ALLY)
	_row(s, "공허 조각 20").pressed.emit()
	assert_eq(StageRun.wallet.shards, 20)
	assert_false("공허 조각 20" in _rows(s))

func test_click_item_puts_it_in_the_run_bag():
	_enter_battle_node()
	var s := _screen_with_pool(1.0)
	_finish(s, BattleTypes.Side.ALLY)
	_row(s, "드랍약").pressed.emit()
	assert_eq(StageRun.inventory.items.size(), 1)
	assert_eq(StageRun.inventory.items[0].loc_name(), "드랍약")
	assert_null(s.reward.item)

func test_full_bag_swaps_in_the_run_bag():
	_enter_battle_node()
	for i in Inventory.CAPACITY:
		StageRun.inventory.add(_item("헌약%d" % i))
	var s := _screen_with_pool(1.0)
	_finish(s, BattleTypes.Side.ALLY)
	_row(s, "드랍약").pressed.emit()
	assert_eq(StageRun.inventory.items.size(), 5)
	_panel(s).swaps()[2].pressed.emit()
	assert_null(s.reward.item)
	assert_eq(StageRun.inventory.items[2].loc_name(), "드랍약")
	assert_eq(StageRun.inventory.items[1].loc_name(), "헌약1")

func test_stage_win_offers_three_party_cards():
	_enter_battle_node()
	var s := _screen_with_pool(0.0, 4)
	_finish(s, BattleTypes.Side.ALLY)
	assert_eq(s.reward.cards.size(), 3)
	_row(s, tr("UI_REWARD_CARD")).pressed.emit()
	assert_eq(_panel(s).offers().size(), 3)

func test_pick_card_adds_to_owner_run_deck():
	_enter_battle_node()
	var s := _screen_with_pool(0.0, 4)
	_finish(s, BattleTypes.Side.ALLY)
	var owner: BattleUnit = s.reward.card_owners[0]
	var card: CardData = s.reward.cards[0]
	var before := owner.run_deck.size()
	var deck_before := owner.data.deck.size()
	_row(s, tr("UI_REWARD_CARD")).pressed.emit()
	_panel(s).offers()[0].pressed.emit()
	assert_eq(owner.run_deck.size(), before + 1)
	assert_eq(owner.run_deck[-1], card)
	assert_eq(owner.data.deck.size(), deck_before, "원본 덱은 그대로")
	assert_eq(_rows(s), ["공허 조각 20"])

func test_unclaimed_rewards_change_nothing():
	_enter_battle_node()
	var s := _screen_with_pool(1.0, 4)
	var decks := []
	for u in StageRun.party:
		decks.append(u.run_deck.size())
	_finish(s, BattleTypes.Side.ALLY)
	_panel(s).get_node("%Continue").pressed.emit()
	assert_eq(StageRun.wallet.shards, 0)
	assert_eq(StageRun.inventory.items.size(), 0)
	for i in StageRun.party.size():
		assert_eq(StageRun.party[i].run_deck.size(), decks[i])

func test_no_party_cards_no_card_row():
	_enter_battle_node()
	var s := _screen_with_pool(0.0, 0)
	_finish(s, BattleTypes.Side.ALLY)
	assert_eq(s.reward.cards, [])
	assert_eq(_rows(s), ["공허 조각 20"])

func test_zero_chance_no_item_row():
	_enter_battle_node()
	var s := _screen_with_pool(0.0)
	_finish(s, BattleTypes.Side.ALLY)
	assert_null(s.reward.item)
	assert_eq(_rows(s), ["공허 조각 20"])

func test_empty_pool_gives_no_drop():
	_enter_battle_node()
	var s := _screen()
	s.item_drop_chance = 1.0
	s.drop_pool_dir = "user://없는_폴더"
	_finish(s, BattleTypes.Side.ALLY)
	assert_null(s.reward.item)

func test_boss_win_shards_only():
	_enter_battle_node()
	StageRun.progress.entering = _boss_node()
	var s := _screen_with_pool(1.0, 4)
	_finish(s, BattleTypes.Side.ALLY)
	assert_eq(_rows(s), ["공허 조각 50"])

func test_defeat_gives_no_reward():
	_enter_battle_node()
	var s := _screen_with_pool(1.0, 4)
	_finish(s, BattleTypes.Side.ENEMY)
	assert_null(s.reward)
	assert_eq(_rows(s), [])
	assert_eq(StageRun.wallet.shards, 0)

func test_test_battle_outside_run_gives_no_reward():
	StageRun.end_run()
	var s := _screen_with_pool(1.0, 4)
	_finish(s, BattleTypes.Side.ALLY)
	assert_null(s.reward)
	assert_eq(_rows(s), [])
	assert_eq(StageRun.wallet.shards, 0)
	assert_eq(_panel(s).get_node("%EndButton").text, tr("UI_BATTLE_RETRY"))

func test_stage_battle_uses_the_run_bag():
	_enter_battle_node()
	StageRun.inventory.add(_item("가진약"))
	var s := _screen()
	assert_same(s.session.inventory, StageRun.inventory)
	assert_eq(s.get_node("%BagButton").text, tr("UI_BAG_BUTTON").format({"count": 1, "max": 5}))

func test_cancel_closes_what_is_open_first():
	_enter_battle_node()
	var s := _screen_with_pool(1.0, 4)
	_finish(s, BattleTypes.Side.ALLY)
	_row(s, tr("UI_REWARD_CARD")).pressed.emit()
	assert_true(s.cancel())   # ESC·우클릭
	assert_eq(_panel(s).choice(), RewardPanel.Choice.NONE)
	assert_false(s.cancel(), "열린 것이 없으면 ESC 는 설정 창을 연다")

func test_bag_key_does_nothing_after_the_battle():
	_enter_battle_node()
	var s := _screen_with_pool(1.0, 4)
	_finish(s, BattleTypes.Side.ALLY)
	var key := InputEventAction.new()
	key.action = "toggle_bag"
	key.pressed = true
	s._input(key)
	assert_false(s.is_bag_open())

func test_first_expedition_shards_must_be_clicked_too():
	# 예전에는 "계속"이 남은 조각을 대신 받았다. 보상은 전부 눌러야 받는다 (사용자 결정 2026-12-30)
	StageRun.start_request(StageRun.first_request(), 3)
	_enter_battle_kind()
	var s := _screen()
	_finish(s, BattleTypes.Side.ALLY)
	assert_gt(s.reward.shards, 0)
	var purse := StageRun.wallet
	var before := purse.shards
	_panel(s).get_node("%Continue").pressed.emit()
	assert_eq(purse.shards, before)

# 하루 순환 (2026-11-28): 의뢰 전투는 시작 시각이 무작위, 그 밖은 배경에 정한 시각
# 시험 전투 배경이 하루 순환 없는 배경일 수 있어서, 이 테스트들은 신사 정원(BattleMood 있음)으로 바꿔 두고 끝나면 되돌린다
const MOOD_BG := "res://Scenes/backgrounds/shrine_garden.tscn"
var _saved_bg: PackedScene = null

func _use_mood_background() -> void:
	var data: BattleData = load("res://battles/test_battle.tres")
	_saved_bg = data.background
	data.background = load(MOOD_BG)

func _mood(s: BattleScreen) -> BattleMood:
	return s.find_children("*", "BattleMood", true, false)[0]

func _scene_hour(s: BattleScreen) -> float:
	var bg: BattleMood = s.battle_data.background.instantiate().find_children("*", "BattleMood", true, false)[0]
	var h := bg.time_of_day
	bg.get_parent().free()
	return h

func test_stage_battle_starts_at_random_time():
	_use_mood_background()
	_enter_battle_node()
	seed(1)
	var hours := []
	for i in 3:
		var s := _screen()
		hours.append(_mood(s).time_of_day)
	var base := _scene_hour(_screen())
	assert_true(hours.any(func(h): return absf(h - base) > 0.01))
	assert_ne(hours[0], hours[1])

func test_outside_run_keeps_scene_time():
	_use_mood_background()
	var s := _screen()
	assert_almost_eq(_mood(s).time_of_day, _scene_hour(s), 0.01)
