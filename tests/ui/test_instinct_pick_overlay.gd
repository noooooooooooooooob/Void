extends GutTest
# 본능 고르기 화면 (홍연 3단계 2026-12-05, 새 모습 2026-12-30): 먹이 화면을 덮고 고르는 사람만 자기 칸에 남는다.
# 아래에 본능 카드 3장, 고를 때까지 다른 입력은 막힌다.

const A := BattleTypes.Side.ALLY
const E := BattleTypes.Side.ENEMY
const SCREEN := preload("res://Scenes/ui/battle_screen/battle_screen.tscn")
const CARD := preload("res://Scenes/ui/battle_screen/instinct_card.tscn")

func _unit_data(name: String, stats: Dictionary, deck: Array) -> UnitData:
	var d := UnitData.new()
	d.name_loc = {"ko": name}
	for k in stats:
		d.set(k, stats[k])
	d.deck.assign(deck)
	return d

func _slot(u: UnitData, cell: Vector2i) -> BattleSlot:
	var s := BattleSlot.new()
	s.unit = u
	s.cell = cell
	return s

func _guard() -> CardData:
	var b := BlockEffect.new()
	b.percent = 100
	b.target = BattleTypes.Target.SELF
	var c := CardData.new()
	c.name_loc = {"ko": "방어"}
	c.attack_type = "self"
	c.effects.assign([b])
	return c

func _instinct(id: String) -> InstinctData:
	var d := InstinctData.new()
	d.id = id
	d.name_loc = {"ko": id}
	d.description_loc = {"ko": "설명 " + id}
	d.build = "bleed"
	d.status = Fixture.status("instinct_" + id, false)
	return d

func _screen(cell := Vector2i(3, 1)) -> BattleScreen:
	var hero := _unit_data("홍연", {"speed_min": 10, "speed_max": 10}, [_guard(), _guard(), _guard(), _guard(), _guard()])
	hero.instincts.assign([_instinct("a"), _instinct("b"), _instinct("c"), _instinct("d")])
	var pal := _unit_data("동료", {"speed_min": 5, "speed_max": 5}, [_guard()])
	var foe := _unit_data("적", {"speed_min": 1, "speed_max": 1}, [_guard()])
	var d := BattleData.new()
	d.allies.assign([_slot(hero, cell), _slot(pal, Vector2i(0, 0) if cell != Vector2i(0, 0) else Vector2i(0, 1))])
	d.enemies.assign([_slot(foe, Vector2i(3, 1))])
	var s: BattleScreen = SCREEN.instantiate()
	s.battle_data = d
	s.enemy_delay = 0.0
	add_child_autofree(s)
	return s


# 혈안처럼 레벨이 있는 상태를 붙인다
func _eye(s: BattleScreen, level: int, line: String) -> void:
	var data := Fixture.status("blood_eye", false)
	data.name_loc = {"ko": "혈안"}
	s.session.battle.apply_status(s.session.active, data, 0, s.session.active)
	var inst := s.session.active.get_status("blood_eye")
	inst.level = level
	inst.notes = PackedStringArray(["첫 줄", line])
	inst.highlighted_note = 1


func _queue_pick(s: BattleScreen) -> void:
	s.session.battle.queue_instinct_pick(s.session.active)
	s.refresh()


func _pick(s: BattleScreen) -> InstinctPick:
	return s.get_node("%InstinctPick")


func _token(s: BattleScreen, u: BattleUnit) -> UnitToken:
	return s._tokens[u]


func test_closed_without_pick():
	var s := _screen()
	assert_false(_pick(s).is_open)
	assert_false(_pick(s).visible)


func test_opens_when_pick_pending():
	var s := _screen()
	_queue_pick(s)
	assert_true(_pick(s).is_open)
	assert_eq(_pick(s).cards().size(), 3)
	assert_eq(_pick(s).cards()[0].get_node("%Name").text, s.session.instinct_offers()[0].loc_name())


func test_fewer_offers_show_fewer_cards():
	var s := _screen()
	s.session.active.data.instincts.resize(2)
	_queue_pick(s)
	assert_eq(_pick(s).cards().size(), 2)


func test_clicking_card_picks_and_closes():
	var s := _screen()
	_queue_pick(s)
	var chosen: InstinctData = s.session.instinct_offers()[0]
	_pick(s).cards()[0].picked.emit()
	assert_not_null(s.session.active.get_status(chosen.status.id))
	assert_false(_pick(s).is_open)


func test_opens_again_when_another_pick_is_left():
	var s := _screen()
	s.session.battle.queue_instinct_pick(s.session.active)
	_queue_pick(s)
	var first: InstinctData = s.session.instinct_offers()[0]
	_pick(s).cards()[0].picked.emit()
	assert_true(_pick(s).is_open)
	var names := _pick(s).cards().map(func(c: InstinctCard): return c.instinct)
	assert_does_not_have(names, first)


func test_end_turn_ignored_while_open():
	var s := _screen()
	_queue_pick(s)
	var hero := s.session.active
	s.press_end_turn()
	assert_same(s.session.active, hero)
	assert_false(s.select_card(0), "카드도 못 고름")


func test_cancel_does_not_close_or_open_settings():
	var s := _screen()
	_queue_pick(s)
	s.cancel()
	assert_true(_pick(s).is_open)
	assert_false(s.get_node("%SettingsPanel").visible)


# --- 고르는 사람만 남는다 ---

func test_the_circle_is_around_the_actor_on_every_cell(cell = use_parameters([
		Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1), Vector2i(1, 1),
		Vector2i(2, 1), Vector2i(3, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2)])):
	var s := _screen(cell)
	await wait_physics_frames(2)
	var token := _token(s, s.session.active)
	var home := token.global_position
	_queue_pick(s)
	await wait_physics_frames(2)
	assert_eq(token.global_position, home, "자기 칸에 그대로 서 있다")
	var hole: Vector4 = _pick(s).ink_value("hole")
	var feet := s._feet_of(s.session.active)
	assert_almost_eq(hole.x, feet.x, 0.5, "가로 가운데")
	assert_almost_eq(hole.y, feet.y - _pick(s).above_feet, 0.5, "세로 가운데는 몸통")


func test_others_fade_out_and_come_back():
	var s := _screen()
	_queue_pick(s)
	for i in 30:
		s._process(0.05)
	for u: BattleUnit in s._tokens:
		assert_eq(_token(s, u).fade, 0.0 if u == s.session.active else 1.0, u.data.loc_name())
	_pick(s).cards()[0].picked.emit()
	for i in 30:
		s._process(0.05)
	for u: BattleUnit in s._tokens:
		assert_eq(_token(s, u).fade, 0.0, u.data.loc_name())


func test_actor_is_outlined_in_red():
	var s := _screen()
	_queue_pick(s)
	assert_eq(_token(s, s.session.active).outline_color(), UiInk.RED)
	_pick(s).cards()[0].picked.emit()
	assert_eq(_token(s, s.session.active).outline_color().a, 0.0)


func test_battle_info_hides_under_the_ink():
	var s := _screen()
	_queue_pick(s)
	await wait_seconds(0.5)
	assert_false(s.get_node("UiLayer").visible)
	_pick(s).cards()[0].picked.emit()
	assert_true(s.get_node("UiLayer").visible)


func test_the_lit_cell_goes_dark():
	var s := _screen()
	var cell: GridCell = s._cells[Vector3i(A, 3, 1)]
	assert_true(cell.active)
	_queue_pick(s)
	assert_false(cell.active)
	_pick(s).cards()[0].picked.emit()
	assert_true(cell.active)


# --- 글 ---

func test_tells_why_with_the_level_line():
	var s := _screen()
	_eye(s, 3, "충혈 — 피해 +20%")
	_queue_pick(s)
	assert_eq(_pick(s).get_node("%Why").text, "혈안 3단계 · 충혈 — 피해 +20%")
	assert_true(_pick(s).get_node("%WhyRow").visible)


func test_no_level_line_without_a_level():
	var s := _screen()
	_queue_pick(s)
	assert_false(_pick(s).get_node("%WhyRow").visible)


func test_lists_the_instincts_woken_so_far():
	var s := _screen()
	_queue_pick(s)
	assert_false(_pick(s).get_node("%SoFar").visible, "처음에는 없음")
	var first: InstinctData = s.session.instinct_offers()[0]
	_pick(s).cards()[0].picked.emit()
	_queue_pick(s)
	assert_true(_pick(s).get_node("%SoFar").visible)
	assert_eq(_pick(s).woken_names(), PackedStringArray([first.loc_name()]))


# --- 카드 한 장 ---

func _card(text := "") -> InstinctCard:
	var c: InstinctCard = CARD.instantiate()
	add_child_autofree(c)
	var d := _instinct("x")
	if text != "":
		d.description_loc = {"ko": text}
	c.set_instinct(d)
	return c


func _click(c: InstinctCard) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	c._gui_input(e)


func test_card_shows_name_text_and_picture():
	var c := _card()
	var d := _instinct("fang")
	d.art = PlaceholderTexture2D.new()
	c.set_instinct(d)
	assert_eq(c.get_node("%Name").text, "fang")
	assert_eq(c.get_node("%Text").get_parsed_text(), "설명 fang")
	assert_same(c.get_node("%Picture").texture, d.art)


func test_card_marks_the_numbers():
	var c := _card("출혈 걸린 적에게 주는 피해 +20%")
	assert_string_contains(c.get_node("%Text").text, "[color=#")
	assert_eq(c.get_node("%Text").get_parsed_text(), "출혈 걸린 적에게 주는 피해 +20%")


func test_card_ignores_clicks_until_it_has_appeared():
	var c := _card()
	watch_signals(c)
	c.appear()
	_click(c)
	assert_signal_not_emitted(c, "picked")
	await wait_seconds(0.4)
	_click(c)
	assert_signal_emitted(c, "picked")


func test_long_text_makes_every_card_taller():
	var s := _screen()
	s.session.active.data.instincts.resize(3)
	s.session.active.data.instincts[0].description_loc = {"ko": "전투당 한 번, 쓰러질 때 버티고 다음 차례까지 내려가지 않음 ".repeat(3)}
	_queue_pick(s)
	await wait_physics_frames(3)
	var cards := _pick(s).cards()
	var bottom := cards[0].get_global_rect().end.y
	for c in cards:
		assert_eq(c.size.y, cards[0].size.y, "높이가 같다")
		assert_almost_eq(c.get_global_rect().end.y, bottom, 0.5, "아래가 맞는다")
		var text: Control = c.get_node("%Text")
		assert_lte(text.get_global_rect().end.y, c.get_global_rect().end.y, "글이 카드 안에 있다")
	assert_gt(cards[0].size.y, 162.0)


func test_every_instinct_has_a_picture():
	var paths := ResDir.tres_paths("res://instincts/hongyeon")
	assert_gt(paths.size(), 0)
	for p in paths:
		var d: InstinctData = load(p)
		assert_not_null(d.art, p)
