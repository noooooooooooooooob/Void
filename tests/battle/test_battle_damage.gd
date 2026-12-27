extends GutTest

const A := BattleTypes.Side.ALLY
const E := BattleTypes.Side.ENEMY
const Ev := BattleTypes.Event

var attacker: BattleUnit
var target: BattleUnit
var battle: Battle
var log := []

func before_each():
	attacker = Fixture.unit(A, Vector2i(3, 1))
	target = Fixture.unit(E, Vector2i(3, 1))
	var units: Array[BattleUnit] = [attacker, target]
	battle = Battle.new(units)
	log = []
	for type in [Ev.DAMAGE_DEALT, Ev.DAMAGE_TAKEN, Ev.STAMINA_BROKEN, Ev.UNIT_DIED, Ev.HEALED, Ev.BLOCK_GAINED, Ev.STATUS_APPLIED, Ev.STATUS_REMOVED]:
		battle.events.subscribe(type, func(e): log.append(e))

func _types() -> Array:
	return log.map(func(e): return e.type)


func test_block_absorbs_first_and_stamina_counts_full_damage():
	target.block = 20
	battle.apply_damage(attacker, target, 30)
	assert_eq([target.block, target.hp, target.stamina], [0, 90, 70])

func test_attacker_recovers_half_stamina():
	attacker.stamina = 50
	battle.apply_damage(attacker, target, 30)
	assert_eq(attacker.stamina, 65)
	attacker.stamina = 50
	battle.apply_damage(attacker, target, 31)
	assert_eq(attacker.stamina, 65)

func test_attacker_stamina_capped():
	attacker.stamina = 95
	battle.apply_damage(attacker, target, 30)
	assert_eq(attacker.stamina, 100)

func test_damage_events_in_order():
	battle.apply_damage(attacker, target, 30, "src")
	assert_eq(_types(), [Ev.DAMAGE_DEALT, Ev.DAMAGE_TAKEN])
	for e in log:
		assert_eq([e.actor, e.target, e.amount, e.source], [attacker, target, 30, "src"])

func test_zero_damage_does_nothing():
	battle.apply_damage(attacker, target, 0)
	assert_eq(log, [])
	assert_eq(target.hp, 100)

func test_stamina_broken_once():
	target.stamina = 10
	battle.apply_damage(attacker, target, 30)
	assert_eq(target.stamina, 0)
	battle.apply_damage(attacker, target, 5)
	assert_eq(_types().count(Ev.STAMINA_BROKEN), 1)

func test_stamina_break_status_applied():
	battle.stamina_break_status = Fixture.status("exhausted")
	target.stamina = 10
	battle.apply_damage(attacker, target, 30)
	assert_not_null(target.get_status("exhausted"))
	assert_same(target.get_status("exhausted").applier, attacker)

func test_death():
	target.hp = 10
	battle.apply_damage(attacker, target, 30)
	assert_eq([target.hp, target.alive], [0, false])
	assert_eq(_types().count(Ev.UNIT_DIED), 1)

func test_dead_target_ignores_further_damage():
	target.hp = 10
	battle.apply_damage(attacker, target, 30)
	log.clear()
	battle.apply_damage(attacker, target, 30)
	assert_eq(log, [])

func test_null_actor_damage():
	battle.apply_damage(null, target, 30)
	assert_eq(target.hp, 70)
	assert_eq(attacker.stamina, 100)

func test_dead_actor_does_not_recover():
	attacker.stamina = 50
	attacker.alive = false
	battle.apply_damage(attacker, target, 30)
	assert_eq(attacker.stamina, 50)

func test_heal_capped():
	target.hp = 90
	battle.heal(target, 30)
	assert_eq(target.hp, 100)
	assert_eq(_types(), [Ev.HEALED])
	assert_eq(log[0].amount, 10)

func test_add_block():
	battle.add_block(target, 12)
	assert_eq(target.block, 12)
	assert_eq(_types(), [Ev.BLOCK_GAINED])

func test_apply_status_events():
	var bleed := Fixture.status("bleed")
	var inst := battle.apply_status(target, bleed, 3, attacker)
	assert_eq(inst.stacks, 3)
	battle.change_stacks(target, "bleed", -3)
	assert_null(target.get_status("bleed"))
	assert_eq(_types(), [Ev.STATUS_APPLIED, Ev.STATUS_REMOVED])

func test_remove_status_event():
	battle.apply_status(target, Fixture.status("bleed"), 3, attacker)
	battle.remove_status(target, "bleed")
	assert_null(target.get_status("bleed"))
	assert_eq(_types(), [Ev.STATUS_APPLIED, Ev.STATUS_REMOVED])

func _crit_card() -> CardData:
	var d := DamageEffect.new()
	d.use_flat = true
	d.flat = 10
	var c := CardData.new()
	c.attack_type = "melee"
	c.sp = 0
	c.effects.assign([d])
	attacker.hand.append(c)
	return c

func test_crit_flag_on_damage_event():
	attacker.data.crit_rate = 100
	battle.play_card(attacker, _crit_card())
	var taken: Array = log.filter(func(e): return e.type == Ev.DAMAGE_TAKEN)
	assert_eq(taken.size(), 1)
	assert_true(taken[0].crit)

func test_no_crit_flag_without_crit():
	attacker.data.crit_rate = 0
	battle.play_card(attacker, _crit_card())
	var taken: Array = log.filter(func(e): return e.type == Ev.DAMAGE_TAKEN)
	assert_false(taken[0].crit)
	assert_eq(taken[0].amount, 10)

func test_overkill_damage_event_sees_zero_hp():
	target.hp = 10
	var seen := []
	battle.events.subscribe(Ev.DAMAGE_TAKEN, func(e): seen.append(e.target.hp))
	battle.apply_damage(attacker, target, 30)
	assert_eq(seen, [0])


# --- 버프 상태: 피해·회복·방어도 배율, 흡혈 (2026-12-02) ---

func _st(id: String, field: StringName, value) -> StatusData:
	var s := Fixture.status(id)
	s.set(field, value)
	return s

func test_vulnerable_and_protect_on_received_damage():
	battle.apply_status(target, _st("vulnerable", &"damage_taken_percent", 25.0), 1, attacker)
	battle.apply_damage(attacker, target, 40)
	assert_eq(target.hp, 50)  # 40 × 1.25
	battle.apply_status(target, _st("protect", &"damage_taken_percent", -25.0), 1, target)
	battle.apply_damage(attacker, target, 40)
	assert_eq(target.hp, 10)  # 둘 다 → ×1.0

func test_weak_attacker_times_vulnerable_target():
	battle.apply_status(attacker, _st("weak", &"damage_dealt_percent", -25.0), 1, target)
	battle.apply_status(target, _st("vulnerable", &"damage_taken_percent", 25.0), 1, attacker)
	battle.apply_damage(attacker, target, 100)
	assert_eq(target.hp, 7)  # floor(100 × 0.75 × 1.25) = 93
	assert_eq(log.filter(func(e): return e.type == Ev.DAMAGE_DEALT)[0].amount, 93)

func test_status_damage_ignores_dealt_but_uses_taken():
	battle.apply_status(attacker, _st("weak", &"damage_dealt_percent", -25.0), 1, target)
	battle.apply_status(target, _st("protect", &"damage_taken_percent", -25.0), 1, target)
	battle.apply_damage(null, target, 4, null, attacker)
	assert_eq(target.hp, 97)  # floor(4 × 0.75) = 3, 약화는 행위자가 없어 무시

func test_damage_multiplier_minimum_one():
	battle.apply_status(target, _st("wall", &"damage_taken_percent", -100.0), 1, target)
	battle.apply_damage(attacker, target, 10)
	assert_eq(target.hp, 99)

func test_heal_cut_halves_and_keeps_minimum_one():
	target.hp = 50
	battle.apply_status(target, _st("heal_cut", &"heal_received_percent", -50.0), 1, attacker)
	battle.heal(target, 10)
	assert_eq(target.hp, 55)
	battle.heal(target, 1)
	assert_eq(target.hp, 56)

func test_crack_halves_block():
	battle.apply_status(target, _st("crack", &"block_gained_percent", -50.0), 1, attacker)
	battle.add_block(target, 7)
	assert_eq(target.block, 3)

func test_lifesteal_heals_actor_after_damage():
	attacker.hp = 50
	battle.apply_status(attacker, _st("frenzy", &"lifesteal_percent", 10.0), 1, attacker)
	battle.apply_damage(attacker, target, 100)
	assert_eq(attacker.hp, 60)
	# 상태 피해(행위자 없음)는 흡혈 없음
	battle.apply_damage(null, target, 5, null, attacker)
	assert_eq(attacker.hp, 60)


# --- 불굴·면역 (2026-12-02) ---

func _undying() -> StatusData:
	var s := Fixture.status("undying")
	s.prevents_death = true
	s.tag = BattleTypes.StatusTag.BUFF
	return s

func _immune() -> StatusData:
	var s := Fixture.status("immune")
	s.blocks_debuffs = true
	return s

func _debuff(id: String) -> StatusData:
	var s := Fixture.status(id)
	s.tag = BattleTypes.StatusTag.DEBUFF
	return s

func test_undying_keeps_one_hp_and_spends_a_stack():
	battle.apply_status(target, _undying(), 2, target)
	target.hp = 10
	battle.apply_damage(attacker, target, 50)
	assert_eq(target.hp, 1)
	assert_true(target.alive)
	assert_eq(target.stacks_of("undying"), 1)
	assert_true(_types().has(Ev.DAMAGE_TAKEN))

func test_undying_also_stops_lose_hp():
	battle.apply_status(target, _undying(), 1, target)
	battle.lose_hp(target, 999)
	assert_eq(target.hp, 1)
	assert_true(target.alive)
	assert_null(target.get_status("undying"))

func test_undying_runs_out():
	battle.apply_status(target, _undying(), 1, target)
	battle.apply_damage(attacker, target, 500)
	battle.apply_damage(attacker, target, 500)
	assert_false(target.alive)
	assert_null(target.get_status("undying"))

func test_undying_and_vulnerable_use_guard():
	var guard_unit := Fixture.unit(E, Vector2i(2, 1))
	var units: Array[BattleUnit] = [attacker, target, guard_unit]
	battle = Battle.new(units)
	var guarded := Fixture.status("guarded")
	guarded.guarded_by_applier = true
	battle.apply_status(target, guarded, 1, guard_unit)
	var vul := Fixture.status("vulnerable")
	vul.damage_taken_percent = 25
	battle.apply_status(guard_unit, vul, 1, attacker)
	battle.apply_status(guard_unit, _undying(), 1, guard_unit)
	guard_unit.hp = 10
	battle.apply_damage(attacker, target, 100)
	assert_eq(guard_unit.hp, 1)
	assert_eq(target.hp, 100)

func test_immune_blocks_one_debuff_only():
	battle.apply_status(target, _immune(), 1, target)
	log.clear()
	battle.apply_status(target, _debuff("weak"), 1, attacker)
	assert_null(target.get_status("weak"))
	assert_null(target.get_status("immune"))
	assert_false(log.any(func(e): return e.type == Ev.STATUS_APPLIED))
	battle.apply_status(target, _debuff("slow"), 1, attacker)
	assert_not_null(target.get_status("slow"))

func test_immune_ignores_buffs():
	battle.apply_status(target, _immune(), 1, target)
	battle.apply_status(target, Fixture.status("haste"), 1, target)
	assert_not_null(target.get_status("haste"))
	assert_eq(target.stacks_of("immune"), 1)

func test_immune_blocks_stack_increase():
	battle.apply_status(target, _debuff("bleed"), 3, attacker)
	battle.apply_status(target, _immune(), 2, target)
	battle.apply_status(target, _debuff("bleed"), 2, attacker)
	assert_eq(target.stacks_of("bleed"), 3)
	assert_eq(target.stacks_of("immune"), 1)


# --- 최종 피해 추가 (홍연 1단계 2026-12-04, 피 터뜨리기) ---

func test_bonus_added_after_percent_modifiers_before_block():
	battle.apply_status(attacker, _st("frenzy", &"damage_dealt_percent", 20.0), 1, attacker)
	target.block = 10
	var dealt := battle.apply_damage(attacker, target, 60, null, null, false, 6)
	assert_eq(dealt, 78)  # 60 × 1.2 = 72, + 6 = 78
	assert_eq(target.block, 0)
	assert_eq(target.hp, 100 - 68)
	assert_eq(log.filter(func(e): return e.type == Ev.DAMAGE_DEALT)[0].amount, 78)

func test_apply_damage_returns_final_amount():
	assert_eq(battle.apply_damage(attacker, target, 30), 30)

func test_apply_damage_returns_zero_on_dead_target():
	target.alive = false
	assert_eq(battle.apply_damage(attacker, target, 10), 0)

# --- 혈안 2단계 (2026-12-05): 대상 상태별 주는 피해 % (충혈) ---

func test_bonus_vs_status_only_when_target_has_it():
	var st := Fixture.status("chung", false)
	st.bonus_vs_status_id = "bleed"
	st.bonus_vs_status_percent = 20
	attacker.add_status(st, 0, attacker)
	assert_eq(battle.damage_after_modifiers(attacker, target, 100), 100)
	target.add_status(Fixture.status("bleed"), 3, attacker)
	assert_eq(battle.damage_after_modifiers(attacker, target, 100), 120)
	assert_eq(battle.damage_after_modifiers(null, target, 100), 100)

# --- 홍연 3단계 범용 칸 (2026-12-05) ---

func test_damage_dealt_per_stack():
	var st := Fixture.status("wound")
	st.damage_dealt_percent_per_stack = 10
	battle.apply_status(attacker, st, 3, attacker)
	battle.apply_damage(attacker, target, 50)
	assert_eq(target.hp, 100 - 65)

func test_requires_status_gates_rule_fields():
	var beast := Fixture.status("beast", false)
	beast.damage_taken_percent = -20
	beast.requires_status_id = "frenzy"
	battle.apply_status(target, beast, 0, target)
	battle.apply_damage(attacker, target, 50)
	assert_eq(target.hp, 50)
	battle.apply_status(target, Fixture.status("frenzy"), 1, target)
	battle.apply_damage(attacker, target, 50)
	assert_eq(target.hp, 10)

# --- 죽인 유닛·불굴 발동 (홍연 3단계 2026-12-05) ---

func test_unit_died_actor_is_killer():
	battle.apply_damage(attacker, target, 500, CardData.new())
	var died: Array = log.filter(func(e): return e.type == Ev.UNIT_DIED)
	assert_eq(died[0].actor, attacker)

func test_unit_died_from_status_damage_has_no_killer():
	battle.apply_damage(null, target, 500, Fixture.status("bleed"), attacker)
	var died: Array = log.filter(func(e): return e.type == Ev.UNIT_DIED)
	assert_null(died[0].actor)

func test_death_prevented_event_before_stacks_drop():
	battle.apply_status(target, _undying(), 1, target)
	var seen := []
	battle.events.subscribe(Ev.DEATH_PREVENTED, func(e): seen.append([e.target, e.source.id, target.get_status("undying") != null]))
	battle.apply_damage(attacker, target, 500)
	assert_eq(seen, [[target, "undying", true]])
	assert_eq(target.hp, 1)

func test_death_prevented_event_on_hp_loss():
	battle.apply_status(target, _undying(), 1, target)
	var seen := []
	battle.events.subscribe(Ev.DEATH_PREVENTED, func(e): seen.append(target.get_status("undying") != null))
	battle.lose_hp(target, 500)
	assert_eq(seen, [true])

func test_taken_percent_attacks_only():
	var st := Fixture.status("prey", false)
	st.damage_taken_percent_attacks = 20.0
	battle.apply_status(target, st, 1, attacker)
	var before := target.hp
	battle.apply_damage(attacker, target, 10)
	assert_eq(before - target.hp, 12)
	before = target.hp
	battle.apply_damage(null, target, 10, Fixture.status("bleed"), attacker)
	assert_eq(before - target.hp, 10)


# --- 막은 양 (에너지 쉴드 이펙트, 2026-12-28) ---

func _blocked_of(block: int, damage: int) -> Array:
	var seen := []
	for t in [BattleTypes.Event.DAMAGE_DEALT, BattleTypes.Event.DAMAGE_TAKEN]:
		battle.events.subscribe(t, func(e): seen.append(e.blocked))
	target.block = block
	battle.apply_damage(attacker, target, damage)
	return seen

func test_blocked_full():
	assert_eq(_blocked_of(50, 30), [30, 30])

func test_blocked_partial():
	assert_eq(_blocked_of(5, 30), [5, 5])

func test_blocked_none():
	assert_eq(_blocked_of(0, 30), [0, 0])

func test_undying_damage_is_not_blocked():
	var s := Fixture.status("undying_test")
	s.set(&"prevents_death", true)
	target.add_status(s, 1, target)
	assert_eq(_blocked_of(5, 9999), [5, 5], "불굴로 버틴 피해는 막은 양이 아니다")
