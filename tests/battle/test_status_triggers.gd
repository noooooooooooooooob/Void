extends GutTest

const A := BattleTypes.Side.ALLY
const E := BattleTypes.Side.ENEMY
const Ev := BattleTypes.Event
const T := BattleTypes.Target
const F := BattleTypes.Filter

var a: BattleUnit
var b: BattleUnit
var battle: Battle

func before_each():
	a = Fixture.unit(A, Vector2i(3, 0), {"attack": 100})
	b = Fixture.unit(E, Vector2i(3, 0))
	var units: Array[BattleUnit] = [a, b]
	battle = Battle.new(units, 1)
	battle.start_battle()

func _trigger(event: int, filter: int, effects: Array, source_id := "") -> StatusTrigger:
	var t := StatusTrigger.new()
	t.event = event
	t.filter = filter
	t.source_status_id = source_id
	t.effects.assign(effects)
	return t

# 출혈: 주인의 드로우 페이즈에 수치만큼 고정 피해
func _bleed() -> StatusData:
	var d := DamageEffect.new()
	d.use_flat = true
	d.flat = 1
	d.multiplier = StackCountValue.new("bleed")
	d.target = T.OWNER
	var st := Fixture.status("bleed")
	st.triggers.assign([_trigger(Ev.DRAW_PHASE, F.OWNER_IS_ACTOR, [d])])
	return st

# 시험용 상태: 주인의 차례 종료 시 수치만큼 방어도
func _stack_guard() -> StatusData:
	var bl := BlockEffect.new()
	bl.use_flat = true
	bl.flat = 1
	bl.multiplier = StackCountValue.new("stack_guard")
	bl.target = T.OWNER
	var st := Fixture.status("stack_guard")
	st.triggers.assign([_trigger(Ev.TURN_END, F.OWNER_IS_ACTOR, [bl])])
	return st

# 핏방울(패시브): 적이 출혈 피해를 받을 때마다(누가 걸었든) 그 피해량만큼 쌓임 (사용자 결정)
func _blood_drop() -> StatusData:
	var m := ModifyStacksEffect.new()
	m.status_id = "blood_drop"
	m.delta = 1
	m.multiplier = EventAmountValue.new()
	m.target = T.OWNER
	var st := Fixture.status("blood_drop", false)
	st.triggers.assign([_trigger(Ev.DAMAGE_TAKEN, F.TARGET_IS_ENEMY_OF_OWNER, [m], "bleed")])
	return st


func test_bleed_ticks_on_owner_draw_phase():
	a.stamina = 50
	b.stamina = 50
	battle.apply_status(b, _bleed(), 4, a)
	battle.begin_turn(b)
	assert_eq(b.hp, 96)
	# 상태로 생긴 피해는 아무도 "준" 것이 아니다 → 건 유닛도, 주인도 스태미너를 회복하지 않는다 (사용자 결정)
	assert_eq(a.stamina, 50)
	assert_eq(b.stamina, 46)  # 맞은 쪽은 피해만큼 깎인다

func test_status_damage_event_has_no_actor_but_remembers_applier():
	var seen := []
	battle.events.subscribe(Ev.DAMAGE_DEALT, func(e): seen.append(e))
	battle.apply_status(b, _bleed(), 4, a)
	battle.begin_turn(b)
	assert_eq(seen.size(), 1)
	assert_null(seen[0].actor)
	assert_same(seen[0].applier, a)
	assert_same(seen[0].target, b)

func test_status_damage_never_crits():
	a.data.crit_rate = 100
	b.data.crit_rate = 100
	battle.apply_status(b, _bleed(), 4, a)
	battle.begin_turn(b)
	assert_eq(b.hp, 96)

func test_bleed_does_not_tick_on_other_units_turn():
	battle.apply_status(b, _bleed(), 4, a)
	battle.begin_turn(a)
	assert_eq(b.hp, 100)

func test_bleed_with_dead_applier():
	battle.apply_status(b, _bleed(), 4, a)
	a.stamina = 50
	a.alive = false
	battle.begin_turn(b)
	assert_eq(b.hp, 96)
	assert_eq(a.stamina, 50)

func test_unit_killed_by_bleed_loses_turn():
	var c := Fixture.unit(E, Vector2i(2, 0))
	battle.units.append(c)
	c.battle = battle
	b.hp = 3
	battle.apply_status(b, _bleed(), 4, a)
	assert_false(battle.begin_turn(b))
	assert_false(b.alive)
	assert_does_not_have(battle.turn_order.remaining_units(), b)

func test_removed_status_stops_reacting():
	battle.apply_status(b, _bleed(), 4, a)
	battle.remove_status(b, "bleed")
	battle.begin_turn(b)
	assert_eq(b.hp, 100)

func test_stacking_does_not_double_subscribe():
	battle.apply_status(b, _bleed(), 2, a)
	battle.apply_status(b, _bleed(), 2, a)
	battle.begin_turn(b)
	assert_eq(b.hp, 96)  # 4 한 번 (구독이 두 번이면 8)

func test_stack_guard_blocks_on_turn_end():
	battle.apply_status(a, _stack_guard(), 6, a)
	battle.begin_turn(a)
	battle.end_turn(a)
	assert_eq(a.block, 6)

func test_blood_drop_counts_only_bleed_damage():
	battle.apply_status(a, _blood_drop(), 0, a)
	battle.apply_status(b, _bleed(), 4, a)
	battle.begin_turn(b)
	assert_eq(a.stacks_of("blood_drop"), 4)
	# A 의 카드 피해(출처가 출혈이 아님)는 쌓이지 않는다
	var card := CardData.new()
	card.attack_type = "melee"
	var d := DamageEffect.new()
	d.percent = 10
	card.effects.assign([d])
	a.hand.append(card)
	a.sp = 3
	assert_true(battle.play_card(a, card))
	assert_eq(a.stacks_of("blood_drop"), 4)

func test_blood_drop_counts_bleed_applied_by_anyone():
	var ally := Fixture.unit(A, Vector2i(2, 0))
	battle.units.append(ally)
	ally.battle = battle
	battle.apply_status(a, _blood_drop(), 0, a)
	battle.apply_status(b, _bleed(), 3, ally)  # 다른 아군이 건 출혈
	battle.begin_turn(b)
	assert_eq(a.stacks_of("blood_drop"), 3)

func test_blood_drop_ignores_bleed_on_allies():
	var ally := Fixture.unit(A, Vector2i(2, 0))
	battle.units.append(ally)
	ally.battle = battle
	battle.apply_status(a, _blood_drop(), 0, a)
	battle.apply_status(ally, _bleed(), 3, b)  # 아군이 받은 출혈은 세지 않음
	battle.begin_turn(ally)
	assert_eq(a.stacks_of("blood_drop"), 0)

func test_owner_is_target_filter():
	# 피격 시 방어도 1: 주인이 피해를 받을 때만
	var bl := BlockEffect.new()
	bl.use_flat = true
	bl.flat = 1
	bl.target = T.OWNER
	var st := Fixture.status("thorns", false)
	st.triggers.assign([_trigger(Ev.DAMAGE_TAKEN, F.OWNER_IS_TARGET, [bl])])
	battle.apply_status(b, st, 0, b)
	battle.apply_damage(a, b, 5)
	assert_eq(b.block, 1)
	battle.apply_damage(b, a, 5)  # b 가 준 피해 → 반응 없음
	assert_eq(b.block, 1)

func _sword_data() -> UnitData:
	var bonus := Fixture.status("sword", false)
	bonus.modifiers.assign([Fixture.modifier(BattleTypes.Stat.ATTACK, BattleTypes.ModKind.FLAT, 5)])
	var eq := EquipmentData.new()
	eq.statuses.assign([bonus])
	var data := UnitData.new()
	data.attack = 10
	data.equipment.assign([eq])
	return data

func test_equipment_always_applies_even_outside_battle():
	# 장비는 착용하고 있으면 항상 적용 (전투 밖에서도) — 사용자 결정
	var u := BattleUnit.new(_sword_data(), A, Vector2i(3, 1))
	assert_eq(u.get_stat(BattleTypes.Stat.ATTACK), 15)

func test_equipment_not_doubled_in_battle():
	var u := BattleUnit.new(_sword_data(), A, Vector2i(3, 1))
	var units: Array[BattleUnit] = [u, Fixture.unit(E, Vector2i(3, 1))]
	var bt := Battle.new(units)
	bt.start_battle()
	assert_eq(u.get_stat(BattleTypes.Stat.ATTACK), 15)

func _stat_gear_unit(mods: Array) -> BattleUnit:
	var eq := EquipmentData.new()
	eq.stats.assign(mods)
	var data := UnitData.new()
	data.attack = 10
	data.max_hp = 100
	data.equipment.assign([eq])
	return BattleUnit.new(data, A, Vector2i(3, 1))

func test_equipment_stats_apply_flat_and_percent():
	# floor(10 × 1.5) + 3 = 18
	var u := _stat_gear_unit([
		Fixture.modifier(BattleTypes.Stat.ATTACK, BattleTypes.ModKind.PERCENT, 50),
		Fixture.modifier(BattleTypes.Stat.ATTACK, BattleTypes.ModKind.FLAT, 3)])
	assert_eq(u.get_stat(BattleTypes.Stat.ATTACK), 18)

func test_equipment_stats_removed_when_unequipped():
	var u := _stat_gear_unit([Fixture.modifier(BattleTypes.Stat.ATTACK, BattleTypes.ModKind.FLAT, 5)])
	u.data.equipment.clear()
	assert_eq(u.get_stat(BattleTypes.Stat.ATTACK), 10)

func test_equipment_hp_bonus_fills_start_hp():
	var u := _stat_gear_unit([Fixture.modifier(BattleTypes.Stat.HP, BattleTypes.ModKind.FLAT, 20)])
	assert_eq(u.hp, 120)

func test_equipment_trigger_works_in_battle():
	# 장비의 트리거도 전투에서 동작: 차례 종료 시 방어도 2
	var bl := BlockEffect.new()
	bl.use_flat = true
	bl.flat = 2
	bl.target = T.OWNER
	var st := Fixture.status("shield_gear", false)
	st.triggers.assign([_trigger(Ev.TURN_END, F.OWNER_IS_ACTOR, [bl])])
	var eq := EquipmentData.new()
	eq.statuses.assign([st])
	var data := UnitData.new()
	data.equipment.assign([eq])
	var u := BattleUnit.new(data, A, Vector2i(3, 1))
	var units: Array[BattleUnit] = [u, Fixture.unit(E, Vector2i(3, 1))]
	var bt := Battle.new(units)
	bt.start_battle()
	bt.begin_turn(u)
	bt.end_turn(u)
	assert_eq(u.block, 2)

func test_passive_applied_at_battle_start():
	var u := Fixture.unit(A, Vector2i(3, 1))
	u.data.passives.assign([_blood_drop()])
	var units: Array[BattleUnit] = [u, Fixture.unit(E, Vector2i(3, 1))]
	var bt := Battle.new(units)
	bt.start_battle()
	var inst := u.get_status("blood_drop")
	assert_not_null(inst)
	assert_same(inst.applier, u)
	assert_eq(inst.stacks, 0)  # 패시브는 수치 0 으로 시작 (쌓는 패시브가 0 부터 세도록)


# --- 반격 (2026-12-02) ---

# 반격: 근접 카드 피해를 받으면 때린 유닛에게 주인의 ATK 50% (주인이 친 공격)
func _counter() -> StatusData:
	var d := DamageEffect.new()
	d.percent = 50
	d.target = T.EVENT_ACTOR
	d.act_as_owner = true
	var trig := _trigger(Ev.DAMAGE_TAKEN, F.OWNER_IS_TARGET, [d])
	trig.source_attack_type = "melee"
	var st := Fixture.status("counter")
	st.triggers.assign([trig])
	return st

func _attack_card(attack_type: String, area: Array[Vector2i] = []) -> CardData:
	var c := CardData.new()
	c.attack_type = attack_type
	c.sp = 0
	c.area = area
	var d := DamageEffect.new()
	d.percent = 10
	c.effects.assign([d])
	return c

func test_counter_hits_melee_attacker_with_half_attack():
	b.data.attack = 40
	battle.apply_status(b, _counter(), 1, b)
	var dealt := []
	battle.events.subscribe(Ev.DAMAGE_DEALT, func(e): dealt.append(e))
	var c := _attack_card("melee")
	a.hand.append(c)
	assert_true(battle.play_card(a, c))
	assert_eq(a.hp, 80)
	assert_same(dealt[1].actor, b)
	assert_same(dealt[1].target, a)

func test_counter_ignores_ranged_and_status_damage():
	battle.apply_status(b, _counter(), 1, b)
	var c := _attack_card("ranged")
	a.hand.append(c)
	assert_true(battle.play_card(a, c, b))
	battle.apply_damage(null, b, 5, _bleed(), a)
	assert_eq(a.hp, 100)

func test_counter_does_not_counter_a_counter():
	battle.apply_status(a, _counter(), 1, a)
	battle.apply_status(b, _counter(), 1, b)
	var c := _attack_card("melee")
	a.hand.append(c)
	battle.play_card(a, c)
	assert_eq(a.hp, 95)  # b 의 반격 한 번 (공격 10 × 50%)
	assert_eq(b.hp, 90)  # a 의 카드만

func test_counter_kills_attacker_mid_card():
	var b2 := Fixture.unit(E, Vector2i(3, 1), {"attack": 400})
	b.data.attack = 400
	var units: Array[BattleUnit] = [a, b, b2]
	battle = Battle.new(units, 1)
	battle.start_battle()
	battle.apply_status(b, _counter(), 1, b)
	battle.apply_status(b2, _counter(), 1, b2)
	var c := _attack_card("melee", [Vector2i(0, 0), Vector2i(0, 1)])
	a.hand.append(c)
	var dealt := []
	battle.events.subscribe(Ev.DAMAGE_DEALT, func(e): dealt.append(e))
	assert_true(battle.play_card(a, c))
	assert_false(a.alive)
	assert_eq(dealt.filter(func(e): return e.actor != a).size(), 1)


# --- 재생·낮잠·출혈 반감·피의 갈망·지속 시간 (2026-12-02) ---

func _dec(id: String, event: int) -> StatusTrigger:
	var m := ModifyStacksEffect.new()
	m.status_id = id
	m.delta = -1
	m.target = T.OWNER
	return _trigger(event, F.OWNER_IS_ACTOR, [m])

func _halving_bleed() -> StatusData:
	var st := _bleed()
	var h := ModifyStacksEffect.new()
	h.status_id = "bleed"
	h.halve = true
	h.target = T.OWNER
	st.triggers[0].effects.append(h)
	return st

func _frenzy() -> StatusData:
	var st := Fixture.status("frenzy", false)
	st.damage_dealt_percent = 20
	st.lifesteal_percent = 10
	return st

func _blood_lust() -> StatusData:
	var eff := HpThresholdStatusEffect.new()
	eff.status = _frenzy()
	eff.hp_percent = 40
	var st := Fixture.status("blood_lust", false)
	st.tag = BattleTypes.StatusTag.PASSIVE
	var trigs: Array[StatusTrigger] = []
	for ev in [Ev.BATTLE_START, Ev.DAMAGE_TAKEN, Ev.HEALED, Ev.HP_LOST, Ev.STATUS_APPLIED, Ev.STATUS_REMOVED]:
		trigs.append(_trigger(ev, F.ANY, [eff]))
	st.triggers.assign(trigs)
	return st

func test_bleed_halves_after_tick():
	battle.apply_status(b, _halving_bleed(), 5, a)
	battle.begin_turn(b)
	assert_eq(b.hp, 95)
	assert_eq(b.stacks_of("bleed"), 2)
	battle.change_stacks(b, "bleed", -1)
	battle.begin_turn(b)
	assert_eq(b.hp, 94)
	assert_null(b.get_status("bleed"))

func test_regen_heals_stacks_then_decays():
	var heal := HealEffect.new()
	heal.use_flat = true
	heal.flat = 1
	heal.multiplier = StackCountValue.new("regen")
	heal.target = T.OWNER
	var st := Fixture.status("regen")
	var trig := _dec("regen", Ev.TURN_START)
	trig.effects.push_front(heal)
	st.triggers.assign([trig])
	b.hp = 50
	battle.apply_status(b, st, 3, b)
	battle.begin_turn(b)
	assert_eq(b.hp, 53)
	assert_eq(b.stacks_of("regen"), 2)

func test_nap_heals_ten_percent_at_battle_end():
	var heal := HealEffect.new()
	heal.max_hp_percent = 10
	heal.target = T.OWNER
	var st := Fixture.status("nap", false)
	st.tag = BattleTypes.StatusTag.PASSIVE
	st.triggers.assign([_trigger(Ev.BATTLE_END, F.ANY, [heal])])
	battle.apply_status(a, st, 0, a)
	a.hp = 50
	battle.apply_damage(a, b, 999)
	assert_eq(a.hp, 60)

func test_blood_lust_toggles_frenzy_at_forty_percent():
	battle.apply_status(a, _blood_lust(), 0, a)
	a.hp = 41
	battle.apply_damage(b, a, 1)
	assert_not_null(a.get_status("frenzy"))
	battle.heal(a, 1)
	assert_null(a.get_status("frenzy"))

func test_blood_lust_does_not_loop():
	var applied := []
	battle.events.subscribe(Ev.STATUS_APPLIED, func(e): if e.source.id == "frenzy": applied.append(e))
	battle.apply_status(a, _blood_lust(), 0, a)
	a.hp = 30
	battle.apply_damage(b, a, 1)
	battle.apply_damage(b, a, 1)
	assert_eq(applied.size(), 1)
	assert_eq(a.statuses.filter(func(i): return i.data.id == "frenzy").size(), 1)

func test_frenzy_boosts_damage_and_lifesteals():
	battle.apply_status(a, _frenzy(), 0, a)
	a.hp = 50
	var card := CardData.new()
	card.attack_type = "melee"
	card.sp = 0
	var d := DamageEffect.new()
	d.percent = 100
	card.effects.assign([d])
	a.hand.append(card)
	var dealt := []
	battle.events.subscribe(Ev.DAMAGE_DEALT, func(e): dealt.append(e.amount))
	battle.play_card(a, card)
	assert_eq(dealt, [120])
	assert_eq(a.hp, 62)

func test_duration_counts_down_on_its_phase():
	var ids := {"s_start": Ev.TURN_START, "s_stand": Ev.STANDBY_PHASE, "s_end": Ev.TURN_END}
	for id in ids:
		var st := Fixture.status(id)
		st.triggers.assign([_dec(id, ids[id])])
		battle.apply_status(a, st, 2, a)
	battle.begin_turn(a)
	assert_eq([a.stacks_of("s_start"), a.stacks_of("s_stand"), a.stacks_of("s_end")], [1, 1, 2])
	battle.end_turn(a)
	assert_eq(a.stacks_of("s_end"), 1)
	battle.begin_turn(b)
	battle.end_turn(b)
	assert_eq([a.stacks_of("s_start"), a.stacks_of("s_stand"), a.stacks_of("s_end")], [1, 1, 1])

func test_focus_applied_mid_turn_gives_sp_next_turn():
	var st := Fixture.status("focus")
	st.modifiers.assign([Fixture.modifier(BattleTypes.Stat.SP, BattleTypes.ModKind.FLAT, 1)])
	st.triggers.assign([_dec("focus", Ev.STANDBY_PHASE)])
	var base_sp := a.get_stat(BattleTypes.Stat.SP)
	battle.begin_turn(a)
	battle.apply_status(a, st, 1, a)
	battle.end_turn(a)
	assert_not_null(a.get_status("focus"))
	battle.begin_turn(a)
	assert_eq(a.sp, base_sp + 1)
	assert_null(a.get_status("focus"))


# --- 최종 리뷰 수정 (2026-12-02) ---

func test_lethally_hit_counter_holder_dies_without_countering():
	battle.apply_status(b, _counter(), 1, b)
	battle.apply_status(b, _frenzy(), 0, b)  # 흡혈로 되살아나면 안 됨
	b.hp = 5
	var c := _attack_card("melee")
	c.effects[0].percent = 100
	a.hand.append(c)
	battle.play_card(a, c)
	assert_false(b.alive)
	assert_eq(a.hp, 100)

func test_heal_does_nothing_at_zero_hp():
	b.hp = 0
	battle.heal(b, 10)
	assert_eq(b.hp, 0)

# --- 혈안 2단계 (2026-12-05): 피해 이벤트의 HP 피해량, HP 피해만·카드만 필터 ---

func _count_status(event: int, filter: int) -> StatusTrigger:
	var m := ModifyStacksEffect.new()
	m.status_id = "count"
	m.delta = 1
	m.target = T.OWNER
	return _trigger(event, filter, [m])

func test_hp_damage_on_damage_events():
	b.block = 3
	var seen := []
	battle.events.subscribe(Ev.DAMAGE_TAKEN, func(e): seen.append([e.amount, e.hp_damage]))
	battle.apply_damage(a, b, 10)
	assert_eq(seen, [[10, 7]])

func test_hp_damage_with_undying():
	var st := Fixture.status("undying")
	st.prevents_death = true
	b.add_status(st, 1, b)
	b.hp = 5
	var seen := []
	battle.events.subscribe(Ev.DAMAGE_TAKEN, func(e): seen.append(e.hp_damage))
	battle.apply_damage(a, b, 50)
	assert_eq(seen, [4])

func test_only_hp_damage_filter_skips_fully_blocked():
	var st := Fixture.status("count")
	var t := _count_status(Ev.DAMAGE_TAKEN, F.OWNER_IS_TARGET)
	t.only_hp_damage = true
	st.triggers.assign([t])
	battle.apply_status(b, st, 1, b)
	b.block = 100
	battle.apply_damage(a, b, 10)
	assert_eq(b.stacks_of("count"), 1)
	b.block = 0
	battle.apply_damage(a, b, 10)
	assert_eq(b.stacks_of("count"), 2)

func test_only_card_source_filter():
	var st := Fixture.status("count")
	var t := _count_status(Ev.DAMAGE_DEALT, F.OWNER_IS_ACTOR)
	t.only_card_source = true
	st.triggers.assign([t])
	battle.apply_status(a, st, 1, a)
	battle.apply_damage(a, b, 5, Fixture.status("counter"))
	assert_eq(a.stacks_of("count"), 1)
	battle.apply_damage(a, b, 5, CardData.new())
	assert_eq(a.stacks_of("count"), 2)

# --- 홍연 3단계 범용 칸 (2026-12-05) ---

func _mark_effect(id: String) -> ApplyStatusEffect:
	var ap := ApplyStatusEffect.new()
	ap.status = Fixture.status(id)
	ap.stacks = 1
	ap.target = T.OWNER
	return ap

func _card_of(category: String) -> CardData:
	var c := CardData.new()
	c.category = category
	return c

func test_trigger_source_category_filters_cards():
	var t := _trigger(Ev.DAMAGE_TAKEN, F.OWNER_IS_TARGET, [_mark_effect("hit")])
	t.source_category = "attack"
	var st := Fixture.status("watch", false)
	st.triggers.assign([t])
	battle.apply_status(b, st, 0, b)
	battle.apply_damage(a, b, 5, _card_of("attack"))
	battle.apply_damage(a, b, 5, _card_of("skill"))
	battle.apply_damage(null, b, 5, Fixture.status("bleed"))
	assert_eq(b.stacks_of("hit"), 1)

func test_max_stacks_caps_apply():
	var st := Fixture.status("cap")
	st.max_stacks = 5
	battle.apply_status(a, st, 3, a)
	battle.apply_status(a, st, 4, a)
	assert_eq(a.stacks_of("cap"), 5)

func test_remove_status_effect():
	var st := Fixture.status("gone", false)
	battle.apply_status(a, st, 0, a)
	var removed := []
	battle.events.subscribe(Ev.STATUS_REMOVED, func(e): removed.append(e.source.id))
	var eff := RemoveStatusEffect.new()
	eff.status_id = "gone"
	eff.target = T.OWNER
	var ctx := EffectContext.new()
	ctx.battle = battle
	ctx.owner = a
	eff.apply(ctx)
	assert_null(a.get_status("gone"))
	assert_eq(removed, ["gone"])

func test_threshold_raised_by_status():
	var lust := _blood_lust()
	var eff: HpThresholdStatusEffect = lust.triggers[0].effects[0]
	eff.raise_status_id = "taste"
	eff.raised_percent = 60
	battle.apply_status(a, lust, 0, a)
	battle.lose_hp(a, 50)
	assert_null(a.get_status("frenzy"), "HP 50% — 문턱 40% 위")
	battle.apply_status(a, Fixture.status("taste", false), 0, a)
	assert_not_null(a.get_status("frenzy"), "올림 상태 → 문턱 60%")


# --- 표식 부품 (홍연 4단계 2026-12-08) ---

# 표식: 출혈 비슷한 시험 상태 — 맞을 때(행위자 있음)마다 출혈 1, 라운드당 max 회, 건 유닛이 출혈을 건 것으로
func _mark(max_per_round := 3) -> StatusData:
	var ap := ApplyStatusEffect.new()
	ap.status = Fixture.status("bleed")
	ap.stacks = 1
	ap.target = T.OWNER
	ap.by_applier = true
	var tr := _trigger(Ev.DAMAGE_TAKEN, F.OWNER_IS_TARGET, [ap])
	tr.only_with_actor = true
	var st := Fixture.status("mark_test")
	st.tag = BattleTypes.StatusTag.DEBUFF
	st.max_triggers_per_round = max_per_round
	st.triggers.assign([tr])
	return st

func _stacks(u: BattleUnit, id: String) -> int:
	var inst := u.get_status(id)
	return inst.stacks if inst else 0

func test_keep_higher_stacks():
	var st := Fixture.status("kh")
	st.keep_higher_stacks = true
	battle.apply_status(b, st, 2, a)
	battle.apply_status(b, st, 1, a)
	assert_eq(_stacks(b, "kh"), 2)
	battle.apply_status(b, st, 3, a)
	assert_eq(_stacks(b, "kh"), 3)

func test_trigger_limit_per_round():
	battle.apply_status(b, _mark(3), 1, a)
	for i in 4:
		battle.apply_damage(a, b, 1)
	assert_eq(_stacks(b, "bleed"), 3)
	battle.start_round()
	battle.apply_damage(a, b, 1)
	assert_eq(_stacks(b, "bleed"), 4)

func test_mark_ignores_status_damage():
	battle.apply_status(b, _mark(1), 1, a)
	# 행위자 없는 피해(상태 피해) — 반응도, 횟수 세기도 안 함
	battle.apply_damage(null, b, 1, Fixture.status("bleed"), a)
	assert_eq(_stacks(b, "bleed"), 0)
	battle.apply_damage(a, b, 1)
	assert_eq(_stacks(b, "bleed"), 1)

func test_by_applier_sets_applier():
	battle.apply_status(b, _mark(), 1, a)
	battle.apply_damage(a, b, 1)
	assert_same(b.get_status("bleed").applier, a)

func test_actor_is_other_ally_filter():
	var ally2 := Fixture.unit(A, Vector2i(3, 1), {"attack": 100})
	var units: Array[BattleUnit] = [a, ally2, b]
	battle = Battle.new(units, 1)
	battle.start_battle()
	var ap := ApplyStatusEffect.new()
	ap.status = Fixture.status("hit_mark")
	ap.stacks = 1
	var st := Fixture.status("pack_test", false)
	st.triggers.assign([_trigger(Ev.DAMAGE_TAKEN, F.ACTOR_IS_OTHER_ALLY, [ap])])
	battle.apply_status(a, st, 0, a)
	battle.apply_damage(a, b, 1)
	assert_eq(_stacks(b, "hit_mark"), 0)
	battle.apply_damage(b, ally2, 1)
	assert_eq(_stacks(ally2, "hit_mark"), 0)
	battle.apply_damage(ally2, b, 1)
	assert_eq(_stacks(b, "hit_mark"), 1)

func test_mark_removed_at_round_end():
	var rm := RemoveStatusEffect.new()
	rm.status_id = "round_mark"
	rm.target = T.OWNER
	var st := Fixture.status("round_mark")
	st.triggers.assign([_trigger(Ev.ROUND_END, F.ANY, [rm])])
	battle.apply_status(b, st, 1, a)
	battle.events.emit(BattleEvent.make(Ev.ROUND_END))
	assert_null(b.get_status("round_mark"))

func test_round_limit_exempt_trigger_still_runs():
	# 라운드당 1회 제한 상태: 한 번 발동한 뒤에도 제외 표시한 라운드 끝 제거 트리거는 돈다
	var st := _mark(1)
	st.id = "mark_ex"
	var rm := RemoveStatusEffect.new()
	rm.status_id = "mark_ex"
	rm.target = T.OWNER
	var end := _trigger(Ev.ROUND_END, F.ANY, [rm])
	end.exempt_from_round_limit = true
	st.triggers.append(end)
	battle.apply_status(b, st, 1, a)
	battle.apply_damage(a, b, 1)
	battle.events.emit(BattleEvent.make(Ev.ROUND_END))
	assert_null(b.get_status("mark_ex"))
