extends GutTest
# BattleSession: 전투 화면과 Battle 사이의 진행 담당 (차례 진행, 입력, 적 차례, 승패).

const A := BattleTypes.Side.ALLY
const E := BattleTypes.Side.ENEMY
const Ev := BattleTypes.Event

func _card(name: String, attack_type: String, eff: CardEffect, sp := 1) -> CardData:
	var c := CardData.new()
	c.name_loc = {"ko": name}
	c.attack_type = attack_type
	c.sp = sp
	c.effects.assign([eff])
	return c

func _strike() -> CardData:
	var d := DamageEffect.new()
	d.percent = 100
	return _card("타격", "melee", d)

func _shot() -> CardData:
	var d := DamageEffect.new()
	d.percent = 100
	return _card("사격", "ranged", d)

func _guard() -> CardData:
	var b := BlockEffect.new()
	b.percent = 100
	b.target = BattleTypes.Target.SELF
	return _card("방어", "self", b)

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

# 아군이 먼저 움직이도록 속도 고정: 아군 10, 적 1·2
func _data(enemy_hp := 45) -> BattleData:
	var hero := _unit_data("홍연", {"speed_min": 10, "speed_max": 10, "attack": 10, "defense": 15},
		[_strike(), _strike(), _shot(), _shot(), _guard()])
	var e1 := _unit_data("적A", {"max_hp": enemy_hp, "speed_min": 2, "speed_max": 2, "attack": 9}, [_strike()])
	var e2 := _unit_data("적B", {"max_hp": enemy_hp, "speed_min": 1, "speed_max": 1, "attack": 9}, [_shot()])
	var d := BattleData.new()
	d.allies.assign([_slot(hero, Vector2i(3, 1))])
	d.enemies.assign([_slot(e1, Vector2i(3, 1)), _slot(e2, Vector2i(2, 2))])
	return d

func _started(data := _data()) -> BattleSession:
	var s := BattleSession.new(data, [], 5)
	s.start()
	return s

func _hand_card(s: BattleSession, name: String) -> CardData:
	for c in s.active.hand:
		if c.loc_name() == name:
			return c
	return null


func test_start_stops_at_first_player_turn():
	var s := _started()
	assert_not_null(s.active)
	assert_eq(s.active.data.loc_name(), "홍연")
	assert_false(s.is_enemy_turn())
	assert_eq(s.active.hand.size(), 5)

func test_allies_can_be_given_from_outside():
	var hero := BattleUnit.new(_unit_data("파티", {"speed_min": 10, "speed_max": 10}, [_guard()]), A, Vector2i(3, 0))
	hero.hp = 30
	var given: Array[BattleUnit] = [hero]
	var s := BattleSession.new(_data(), given, 1)
	s.start()
	assert_same(s.active, hero)
	assert_eq(hero.hp, 30)  # 의뢰 안에서 HP 유지
	assert_eq(s.battle.units.size(), 3)

func test_play_card_spends_sp_and_emits_changed():
	var s := _started()
	watch_signals(s)
	var sp := s.active.sp
	assert_true(s.play(_hand_card(s, "방어")))
	assert_eq(s.active.sp, sp - 1)
	assert_eq(s.active.block, 15)
	assert_signal_emitted(s, "changed")

func test_play_ignored_when_not_active():
	var s := _started()
	var card := _hand_card(s, "방어")
	var hero := s.active
	s.end_player_turn()
	assert_false(s.play(card))
	assert_eq(hero.block, 0)

func test_end_player_turn_moves_to_enemy_turn():
	var s := _started()
	s.end_player_turn()
	assert_null(s.active)
	assert_true(s.is_enemy_turn())
	assert_eq(s.pending_enemy().data.loc_name(), "적A")

func test_step_enemy_runs_enemy_and_advances():
	var s := _started()
	var hero := s.active
	s.end_player_turn()
	s.step_enemy()  # 적A: 타격 9
	assert_eq(hero.hp, hero.data.max_hp - 9)
	assert_eq(s.pending_enemy().data.loc_name(), "적B")
	s.step_enemy()  # 적B: 사격 → 새 라운드 → 홍연 차례
	assert_same(s.active, hero)

func test_player_kills_last_enemy_ends_immediately():
	var s := _started(_data(1))
	watch_signals(s)
	assert_true(s.play(_hand_card(s, "타격")))
	assert_true(s.play(_hand_card(s, "사격"), s.battle.living(E)[0]))
	assert_signal_emit_count(s, "finished", 1)
	assert_signal_emitted_with_parameters(s, "finished", [A])
	assert_null(s.active)
	assert_false(s.is_enemy_turn())
	s.advance()
	assert_signal_emit_count(s, "finished", 1)

func test_both_sides_wiped_in_one_action_ends_in_defeat():
	var s := _started()
	watch_signals(s)
	# 마지막 적이 먼저 죽어도, 행동이 끝났을 때 아군도 전멸이면 패배
	for u in s.battle.living(E):
		s.battle.apply_damage(null, u, 99999)
	for u in s.battle.living(A):
		s.battle.apply_damage(null, u, 99999)
	s.end_player_turn()
	assert_signal_emit_count(s, "finished", 1)
	assert_signal_emitted_with_parameters(s, "finished", [E])
	assert_null(s.active)

func test_dead_at_draw_phase_skips_turn():
	# 아군 차례 시작(드로우 페이즈)에 출혈로 죽으면 그 아군에서 멈추지 않는다 → 아군 전멸이면 패배
	var d := DamageEffect.new()
	d.use_flat = true
	d.flat = 999
	d.target = BattleTypes.Target.OWNER
	var trig := StatusTrigger.new()
	trig.event = Ev.DRAW_PHASE
	trig.filter = BattleTypes.Filter.OWNER_IS_ACTOR
	trig.effects.assign([d])
	var doom := Fixture.status("doom", false)
	doom.triggers.assign([trig])
	var s := _started()
	watch_signals(s)
	var hero := s.active
	s.battle.apply_status(hero, doom, 1, hero)
	s.end_player_turn()
	s.step_enemy()
	s.step_enemy()
	assert_false(hero.alive)
	assert_null(s.active)
	assert_signal_emitted_with_parameters(s, "finished", [E])

func test_targets_for_ranged_lists_living_enemies():
	var s := _started()
	assert_eq(s.targets_for(_hand_card(s, "사격")).size(), 2)

func test_targets_for_melee_is_front_enemy():
	var s := _started()
	var t := s.targets_for(_hand_card(s, "타격"))
	assert_eq(t.size(), 1)
	assert_eq(t[0].data.loc_name(), "적A")

func test_targets_for_self_is_active():
	var s := _started()
	assert_eq(s.targets_for(_hand_card(s, "방어")), [s.active] as Array[BattleUnit])

func test_targets_for_empty_when_no_sp():
	var s := _started()
	s.active.sp = 0
	assert_true(s.targets_for(_hand_card(s, "사격")).is_empty())

func test_reachable_cells_respects_move_left():
	var s := _started()
	var cells := s.reachable_cells()
	assert_true(cells.has(Vector2i(2, 1)))
	assert_true(cells.has(Vector2i(1, 1)))  # 이동력 2
	assert_false(cells.has(Vector2i(0, 1)))  # 3칸
	assert_false(cells.has(Vector2i(3, 1)))  # 자기 칸
	assert_true(s.move(Vector2i(3, 0)))
	assert_eq(s.active.cell, Vector2i(3, 0))
	assert_false(s.reachable_cells().has(Vector2i(1, 0)))  # 이동력 1 남음

func test_turn_queue_matches_turn_order():
	var s := _started()
	var q := s.turn_queue()
	assert_same(q[0].unit, s.active)
	var rest := s.battle.turn_order.remaining()
	assert_eq(q.size(), rest.size() + 1)
	for i in rest.size():
		assert_same(q[i + 1].unit, rest[i].unit)

func test_restart_creates_fresh_battle():
	var s := _started()
	s.play(_hand_card(s, "타격"))
	var s2 := s.restart()
	s2.start()
	assert_ne(s2.battle, s.battle)
	for u in s2.battle.units:
		assert_eq(u.hp, u.data.max_hp)

func test_card_preview():
	var s := _started()
	assert_eq(s.card_preview(_hand_card(s, "타격")), 10)
	assert_eq(s.card_preview(_hand_card(s, "방어")), 15)
	assert_eq(s.card_preview(CardData.new()), -1)

func test_card_preview_for_enemy_uses_its_stats():
	var s := _started()
	var foe: BattleUnit = s.battle.living(E)[0]  # 적A 공격 9, 타격 100%
	assert_eq(s.card_preview_for(foe, foe.intents[0].card), 9)

# 쓰면 사용자가 죽는 자신 카드
func _self_destruct() -> CardData:
	var d := DamageEffect.new()
	d.percent = 100000
	d.can_crit = false
	d.target = BattleTypes.Target.SELF
	return _card("자폭", "self", d)

func test_ally_dying_on_own_turn_passes_the_turn():
	var first := _unit_data("선봉", {"speed_min": 10, "speed_max": 10, "attack": 10}, [_self_destruct()])
	var second := _unit_data("후위", {"speed_min": 9, "speed_max": 9}, [_guard()])
	var e1 := _unit_data("적A", {"speed_min": 1, "speed_max": 1}, [_strike()])
	var d := BattleData.new()
	d.allies.assign([_slot(first, Vector2i(3, 1)), _slot(second, Vector2i(3, 0))])
	d.enemies.assign([_slot(e1, Vector2i(3, 1))])
	var s := _started(d)
	var dying := s.active
	assert_eq(dying.data.loc_name(), "선봉")
	assert_true(s.play(_hand_card(s, "자폭")))
	assert_false(dying.alive)
	assert_false(s.is_finished())
	assert_not_null(s.active)
	if s.active:
		assert_eq(s.active.data.loc_name(), "후위")

# --- 본능 고르기 대기 (홍연 3단계 2026-12-05) ---

func _instinct(id: String) -> InstinctData:
	var d := InstinctData.new()
	d.id = id
	d.build = "common"
	d.status = Fixture.status("instinct_" + id, false)
	return d

# 아군 차례 유닛에 본능 풀을 주고 대기 n 개를 남긴다
func _pending(s: BattleSession, n := 1) -> void:
	s.active.data.instincts.assign([_instinct("a"), _instinct("b"), _instinct("c"), _instinct("d")])
	for i in n:
		s.battle.queue_instinct_pick(s.active)

func _heal_item() -> ConsumableData:
	var l := ConsumableLine.new()
	l.amount = 5
	var item := ConsumableData.new()
	item.name_loc = {"ko": "시험약"}
	item.lines.assign([l])
	return item

func test_actions_blocked_while_pick_pending():
	var s := _started()
	_pending(s)
	assert_true(s.pick_pending())
	var u := s.active
	var sp := u.sp
	assert_false(s.play(_hand_card(s, "방어")))
	assert_eq(u.sp, sp)
	assert_false(s.move(u.cell + Vector2i(-1, 0)))
	u.hp -= 10
	s.inventory.add(_heal_item())
	assert_true(s.battle.can_use_item(s.inventory.items[0], u), "대기가 없으면 쓸 수 있는 아이템")
	assert_false(s.use_item(0, u))
	s.end_player_turn()
	assert_same(s.active, u, "차례 그대로")

func test_pick_instinct_unblocks():
	var s := _started()
	_pending(s)
	watch_signals(s)
	assert_eq(s.instinct_offers().size(), 3)
	assert_true(s.pick_instinct(0))
	assert_signal_emit_count(s, "changed", 1)
	assert_false(s.pick_pending())
	assert_true(s.play(_hand_card(s, "방어")))

func test_two_pending_picks_in_a_row():
	var s := _started()
	_pending(s, 2)
	var first: InstinctData = s.instinct_offers()[0]
	s.pick_instinct(0)
	assert_true(s.pick_pending())
	assert_false(s.instinct_offers().has(first))
	s.pick_instinct(0)
	assert_false(s.pick_pending())

func test_no_pick_pending_without_active():
	var s := _started()
	s.end_player_turn()
	assert_false(s.pick_pending())
	assert_eq(s.instinct_offers(), [])


# --- 덮치기 카드 (홍연 4단계 2026-12-08) ---

func test_session_dash_cells_and_target():
	var s := _started()
	var c := _strike()
	c.dash_range = 2
	s.active.hand.append(c)
	var cells := s.dash_cells(c)
	assert_has(cells, Vector2i(3, 1))
	assert_has(cells, Vector2i(3, 2))
	assert_true(s.targets_for(c).is_empty())
	assert_eq(s.dash_target(c, Vector2i(3, 2)).data.loc_name(), "적B")
	assert_eq(s.dash_target(c, Vector2i(3, 0)), null)
	assert_true(s.play(c, null, Vector2i(3, 2)))
	assert_eq(s.active.cell if s.active else Vector2i(3, 2), Vector2i(3, 2))

func test_session_dash_cells_empty_without_sp():
	var s := _started()
	var c := _strike()
	c.dash_range = 2
	s.active.hand.append(c)
	s.active.sp = 0
	assert_true(s.dash_cells(c).is_empty())

# --- 왜 못 쓰는지 (손패의 안내 글) ---

func test_why_not_is_empty_for_usable_cards():
	var s := _started()
	for c in s.active.hand:
		assert_eq(s.why_not(c), "", c.loc_name())

func test_why_not_names_the_missing_thing():
	var s := _started()
	var strike := _hand_card(s, "타격")
	var shot := _hand_card(s, "사격")
	s.active.sp = 0
	assert_eq(s.why_not(strike), "sp")
	assert_eq(s.why_not(shot), "sp", "고를 대상이 있어도 SP 가 먼저")
	s.active.sp = 3
	var foe := s.battle.melee_target(s.active)
	foe.cell = Vector2i(3, 0)
	assert_eq(s.why_not(strike), "melee_target")
	assert_eq(s.why_not(shot), "")

func test_why_not_tells_which_cost_is_missing():
	var s := _started()
	var shot := _hand_card(s, "사격")
	var hp := HpCost.new()
	hp.amount = 10
	shot.costs.assign([hp])
	assert_eq(s.why_not(shot), "")
	s.active.hp = 10
	assert_eq(s.why_not(shot), "hp")
	shot.costs.assign([BlockCost.new()])
	assert_eq(s.why_not(shot), "block")

func test_why_not_condition_and_no_target():
	var s := _started()
	var shot := _hand_card(s, "사격")
	var need := HasStatusCondition.new()
	need.status_id = "frenzy"
	shot.conditions.assign([need])
	assert_eq(s.why_not(shot), "condition")
	shot.conditions.clear()
	shot.attack_type = "nothing"
	assert_eq(s.why_not(shot), "origin")
