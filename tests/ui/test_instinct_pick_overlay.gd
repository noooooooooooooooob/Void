extends GutTest
# 본능 고르기 화면 (홍연 3단계, 2026-12-05): 회색 반투명 판 + 본능 카드 3장, 고를 때까지 다른 입력 막힘.

const A := BattleTypes.Side.ALLY
const E := BattleTypes.Side.ENEMY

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

func _screen() -> BattleScreen:
	var hero := _unit_data("홍연", {"speed_min": 10, "speed_max": 10}, [_guard(), _guard(), _guard(), _guard(), _guard()])
	hero.instincts.assign([_instinct("a"), _instinct("b"), _instinct("c"), _instinct("d")])
	var foe := _unit_data("적", {"speed_min": 1, "speed_max": 1}, [_guard()])
	var d := BattleData.new()
	d.allies.assign([_slot(hero, Vector2i(3, 1))])
	d.enemies.assign([_slot(foe, Vector2i(3, 1))])
	var s: BattleScreen = load("res://Scenes/ui/battle_screen/battle_screen.tscn").instantiate()
	s.battle_data = d
	s.enemy_delay = 0.0
	add_child_autofree(s)
	return s

func _queue_pick(s: BattleScreen) -> void:
	s.session.battle.queue_instinct_pick(s.session.active)
	s.refresh()

func _overlay(s: BattleScreen) -> Control:
	return s.get_node("%InstinctPick")

func _row(s: BattleScreen) -> Control:
	return s.get_node("%InstinctRow")


func test_overlay_hidden_without_pick():
	var s := _screen()
	assert_false(_overlay(s).visible)

func test_overlay_opens_when_pick_pending():
	var s := _screen()
	_queue_pick(s)
	assert_true(_overlay(s).visible)
	assert_eq(_row(s).get_child_count(), 3)
	var card: InstinctCard = _row(s).get_child(0)
	assert_eq(card.get_node("%Name").text, s.session.instinct_offers()[0].loc_name())

func test_clicking_card_picks_and_closes():
	var s := _screen()
	_queue_pick(s)
	var chosen: InstinctData = s.session.instinct_offers()[0]
	(_row(s).get_child(0) as InstinctCard).picked.emit()
	assert_not_null(s.session.active.get_status(chosen.status.id))
	assert_false(_overlay(s).visible)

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
	assert_true(_overlay(s).visible)
	assert_false(s.get_node("%SettingsPanel").visible)

func test_instinct_card_shows_build_and_description():
	var c: InstinctCard = load("res://Scenes/ui/battle_screen/instinct_card.tscn").instantiate()
	add_child_autofree(c)
	var d := _instinct("x")
	d.build = "frenzy"
	c.set_instinct(d)
	assert_eq(c.get_node("%Build").text, tr("UI_BUILD_FRENZY"))
	assert_eq(c.get_node("%Description").text, "설명 x")
	assert_true(c.get_node("%ArtFallback").visible, "그림 없음 → 빌드 색 판")
