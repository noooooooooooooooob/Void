extends GutTest

const A := BattleTypes.Side.ALLY
const E := BattleTypes.Side.ENEMY
const Ev := BattleTypes.Event

var me: BattleUnit
var foe: BattleUnit
var foe2: BattleUnit
var battle: Battle
var log := []

func before_each():
	me = Fixture.unit(A, Vector2i(3, 1), {"attack": 100, "defense": 50})
	foe = Fixture.unit(E, Vector2i(3, 1))
	foe2 = Fixture.unit(E, Vector2i(3, 2))
	var units: Array[BattleUnit] = [me, foe, foe2]
	battle = Battle.new(units, 7)
	log = []
	battle.events.subscribe(Ev.DAMAGE_TAKEN, func(e): log.append(e))

func _ctx(targets: Array) -> EffectContext:
	var c := EffectContext.new()
	c.battle = battle
	c.actor = me
	c.owner = me
	c.source = "test"
	c.targets.assign(targets)
	return c

func _damage(percent: float, mult: ValueSource = null) -> DamageEffect:
	var d := DamageEffect.new()
	d.percent = percent
	d.multiplier = mult
	return d


func test_damage_percent_with_multiplier():
	_damage(40, FixedValue.new(5)).apply(_ctx([foe]))
	assert_eq(foe.hp, 0)  # 200 피해 → HP 100 은 0 (사망)
	assert_eq(log[0].amount, 200)

func test_damage_floor_min_one():
	me.data.attack = 3
	_damage(10).apply(_ctx([foe]))
	assert_eq(log[0].amount, 1)

func test_zero_multiplier_does_nothing():
	_damage(100, FixedValue.new(0)).apply(_ctx([foe]))
	assert_eq(log, [])
	assert_eq(foe.hp, 100)

func test_crit_floors_after_multiplying():
	me.data.attack = 10
	me.data.crit_rate = 100
	me.data.crit_damage = 150
	_damage(15).apply(_ctx([foe]))
	assert_eq(log[0].amount, 2)  # 10 × 0.15 × 1.5 = 2.25 → 2 (먼저 내림하면 1)

func test_flat_damage_goes_through_block():
	me.add_status(Fixture.status("bleed"), 4, me)
	foe.block = 3
	var d := DamageEffect.new()
	d.use_flat = true
	d.flat = 1
	d.multiplier = StackCountValue.new("bleed")
	d.apply(_ctx([foe]))
	assert_eq([foe.block, foe.hp], [0, 99])

func test_flat_damage_without_actor_uses_owner_stats_none_needed():
	var d := DamageEffect.new()
	d.use_flat = true
	d.flat = 5
	var c := _ctx([foe])
	c.actor = null
	d.apply(c)
	assert_eq(foe.hp, 95)

func test_percent_damage_without_actor_uses_owner():
	var c := _ctx([foe])
	c.actor = null
	_damage(10).apply(c)
	assert_eq(foe.hp, 90)  # owner(me) 공격 100 × 10%

func test_damage_events_carry_source():
	_damage(10).apply(_ctx([foe]))
	assert_eq(log[0].source, "test")
	assert_same(log[0].actor, me)

func test_dead_targets_are_skipped():
	foe2.alive = false
	_damage(10).apply(_ctx([foe, foe2]))
	assert_eq(log.size(), 1)
	assert_eq(foe2.hp, 100)

func test_kill_then_second_effect_skips_corpse():
	foe.hp = 5
	var poison := ApplyStatusEffect.new()
	poison.status = Fixture.status("bleed")
	poison.stacks = 2
	var c := _ctx([foe, foe2])
	_damage(10).apply(c)
	poison.apply(c)
	assert_false(foe.alive)
	assert_null(foe.get_status("bleed"))
	assert_eq(foe2.stacks_of("bleed"), 2)

func test_damage_each_target_in_area():
	_damage(10).apply(_ctx([foe, foe2]))
	assert_eq([foe.hp, foe2.hp], [90, 90])

func test_block_effect():
	var b := BlockEffect.new()
	b.percent = 80
	b.target = BattleTypes.Target.SELF
	b.apply(_ctx([]))
	assert_eq(me.block, 40)
	var f := BlockEffect.new()
	f.use_flat = true
	f.flat = 7
	f.target = BattleTypes.Target.SELF
	f.apply(_ctx([]))
	assert_eq(me.block, 47)

func test_heal_effect():
	me.data.attack = 20
	foe.hp = 50
	var h := HealEffect.new()
	h.percent = 50
	h.apply(_ctx([foe]))
	assert_eq(foe.hp, 60)

func test_apply_status_effect():
	var a := ApplyStatusEffect.new()
	a.status = Fixture.status("bleed")
	a.stacks = 2
	a.multiplier = FixedValue.new(2)
	a.apply(_ctx([foe]))
	assert_eq(foe.stacks_of("bleed"), 4)
	assert_same(foe.get_status("bleed").applier, me)

func test_modify_stacks_with_event_amount():
	me.add_status(Fixture.status("blood_drop", false), 0, me)
	var m := ModifyStacksEffect.new()
	m.status_id = "blood_drop"
	m.delta = 1
	m.multiplier = EventAmountValue.new()
	m.target = BattleTypes.Target.OWNER
	var c := _ctx([])
	c.event = BattleEvent.make(Ev.DAMAGE_DEALT, me, foe, 30)
	m.apply(c)
	assert_eq(me.stacks_of("blood_drop"), 30)

func test_modify_stacks_negative_decay():
	foe.add_status(Fixture.status("bleed"), 3, me)
	var m := ModifyStacksEffect.new()
	m.status_id = "bleed"
	m.delta = -1
	m.apply(_ctx([foe]))
	assert_eq(foe.stacks_of("bleed"), 2)

func test_script_effect():
	var s := ScriptEffect.new()
	s.effect_script = preload("res://tests/helpers/flag_script.gd")
	var c := _ctx([])
	s.apply(c)
	assert_true(c.values.get("ran", false))

func test_preview_amount_damage_block_heal():
	var ctx := _ctx([])
	assert_eq(_damage(40, FixedValue.new(5)).preview_amount(ctx), 200)
	var b := BlockEffect.new()
	b.percent = 50
	assert_eq(b.preview_amount(ctx), 25)
	var h := HealEffect.new()
	h.percent = 10
	assert_eq(h.preview_amount(ctx), 10)
	assert_eq(CardEffect.new().preview_amount(ctx), -1)

func test_preview_amount_has_no_crit():
	me.data.crit_rate = 100
	assert_eq(_damage(100).preview_amount(_ctx([])), 100)

func test_preview_amount_zero_multiplier_is_zero():
	assert_eq(_damage(100, FixedValue.new(0)).preview_amount(_ctx([])), 0)


# --- 홍연 1단계 (2026-12-04): 최종 피해 추가 · 준 피해 기록 · 카드 피해 고정 보너스 ---

func test_damage_final_bonus_reads_each_target():
	foe.add_status(Fixture.status("bleed"), 6, me)
	var d := _damage(60)
	d.final_bonus = StackCountValue.new("bleed", BattleTypes.Who.TARGET)
	d.apply(_ctx([foe, foe2]))
	assert_eq([foe.hp, foe2.hp], [100 - 66, 100 - 60])

func test_damage_records_dealt_total():
	var c := _ctx([foe, foe2])
	_damage(60).apply(c)
	assert_eq(c.values.get("dealt", 0), 120)

func test_card_damage_bonus_status_adds_to_base():
	var s := Fixture.status("boiling_blood")
	s.card_damage_bonus_per_stack = 1.0
	me.add_status(s, 3, me)
	_damage(60).apply(_ctx([foe]))
	assert_eq(log[0].amount, 63)
	me.data.crit_rate = 100
	me.data.crit_damage = 200
	_damage(60).apply(_ctx([foe2]))
	assert_eq(log[1].amount, 126)  # (60 + 3) × 2

func test_preview_includes_card_damage_bonus():
	var s := Fixture.status("boiling_blood")
	s.card_damage_bonus_per_stack = 1.0
	me.add_status(s, 3, me)
	assert_eq(_damage(60).preview_amount(_ctx([])), 63)
	var flat := DamageEffect.new()
	flat.use_flat = true
	flat.flat = 10
	assert_eq(flat.preview_amount(_ctx([])), 13)  # 실제 피해와 같게 고정 피해에도 붙음

func test_card_damage_bonus_ignored_without_actor():
	var s := Fixture.status("boiling_blood")
	s.card_damage_bonus_per_stack = 1.0
	me.add_status(s, 3, me)
	var c := _ctx([foe])
	c.actor = null
	_damage(60).apply(c)
	assert_eq(log[0].amount, 60)


# --- 홍연 1단계 (2026-12-04): 수치 2배 · SP 얻기 · 조건부 묶음 ---

func _double_bleed() -> ModifyStacksEffect:
	var m := ModifyStacksEffect.new()
	m.status_id = "bleed"
	m.double = true
	return m

func test_modify_stacks_double_each_target_and_records_added():
	foe.add_status(Fixture.status("bleed"), 4, me)
	foe2.add_status(Fixture.status("bleed"), 2, me)
	var c := _ctx([foe, foe2])
	_double_bleed().apply(c)
	assert_eq([foe.stacks_of("bleed"), foe2.stacks_of("bleed")], [8, 4])
	assert_eq(c.values.get("added:bleed", 0), 6)

func test_modify_stacks_double_without_status_does_nothing():
	var c := _ctx([foe])
	_double_bleed().apply(c)
	assert_null(foe.get_status("bleed"))
	assert_eq(c.values.get("added:bleed", 0), 0)

func test_modify_stacks_double_debuff_blocked_by_immunity():
	var bleed := Fixture.status("bleed")
	bleed.tag = BattleTypes.StatusTag.DEBUFF
	var immune := Fixture.status("immune")
	immune.blocks_debuffs = true
	foe.add_status(bleed, 5, me)
	battle.apply_status(foe, immune, 1, foe)
	var c := _ctx([foe])
	_double_bleed().apply(c)
	assert_eq(foe.stacks_of("bleed"), 5)
	assert_null(foe.get_status("immune"))
	assert_eq(c.values.get("added:bleed", 0), 0)

func test_recorded_multiplier_shows_no_preview():
	var b := BlockEffect.new()
	b.use_flat = true
	b.flat = 1
	b.multiplier = RecordedValue.new()
	assert_eq(b.preview_amount(_ctx([])), -1)
	var h := HealEffect.new()
	h.multiplier = RecordedValue.new()
	assert_eq(h.preview_amount(_ctx([])), -1)

func test_gain_sp_can_exceed_max():
	me.data.max_sp = 3
	me.sp = 3
	var g := GainSpEffect.new()
	g.target = BattleTypes.Target.SELF
	g.apply(_ctx([foe]))
	assert_eq(me.sp, 4)

func test_gain_sp_scaled_by_multiplier():
	me.sp = 0
	var g := GainSpEffect.new()
	g.target = BattleTypes.Target.SELF
	g.multiplier = FixedValue.new(2)
	g.apply(_ctx([]))
	assert_eq(me.sp, 2)

func _if_frenzy(effects: Array[CardEffect]) -> ConditionalEffect:
	var cond := HasStatusCondition.new()
	cond.status_id = "frenzy"
	var e := ConditionalEffect.new()
	e.conditions = [cond] as Array[CardCondition]
	e.effects = effects
	return e

func test_conditional_runs_only_when_condition_holds():
	_if_frenzy([_damage(60)] as Array[CardEffect]).apply(_ctx([foe]))
	assert_eq(foe.hp, 100)
	me.add_status(Fixture.status("frenzy", false), 1, me)
	_if_frenzy([_damage(60)] as Array[CardEffect]).apply(_ctx([foe]))
	assert_eq(foe.hp, 40)

func test_conditional_second_hit_skips_dead_target():
	me.add_status(Fixture.status("frenzy", false), 1, me)
	foe.hp = 50
	var c := _ctx([foe, foe2])
	_damage(60).apply(c)
	assert_false(foe.alive)
	_if_frenzy([_damage(60)] as Array[CardEffect]).apply(c)
	assert_eq(foe2.hp, 0)  # 60 + 60 → 120 피해, 죽은 foe 는 건너뜀
	assert_eq(log.filter(func(e): return e.target == foe).size(), 1)

# --- 혈안 2단계 (2026-12-05): 주인의 상태를 보는 조건, 레벨 조건 ---

func test_has_status_condition_can_check_owner():
	var c := HasStatusCondition.new()
	c.status_id = "frenzy"
	c.of = BattleTypes.Who.OWNER
	var ctx := EffectContext.new()
	ctx.owner = me
	assert_false(c.check(ctx))
	me.add_status(Fixture.status("frenzy", false), 1, me)
	assert_true(c.check(ctx))

func test_level_below_condition():
	var c := LevelBelowCondition.new()
	c.status_id = "eye"
	c.below = 4
	var ctx := EffectContext.new()
	ctx.owner = me
	assert_false(c.check(ctx))
	var inst := me.add_status(Fixture.status("eye"), 0, me)
	inst.level = 3
	assert_true(c.check(ctx))
	inst.level = 4
	assert_false(c.check(ctx))

# --- 혈안 2단계 (2026-12-05): 최대 HP % 잃기 ---

func test_lose_hp_effect_percent_of_max():
	var u := Fixture.unit(A, Vector2i(2, 0), {"max_hp": 100})
	u.block = 10
	var lost := []
	battle.events.subscribe(Ev.HP_LOST, func(e): lost.append(e.amount))
	var eff := LoseHpEffect.new()
	eff.max_hp_percent = 5
	eff.target = BattleTypes.Target.OWNER
	var ctx := _ctx([])
	ctx.owner = u
	eff.apply(ctx)
	assert_eq(u.hp, 95)
	assert_eq(u.block, 10)
	assert_eq(lost, [5])

func test_lose_hp_effect_min_one():
	var u := Fixture.unit(A, Vector2i(2, 0), {"max_hp": 10})
	var eff := LoseHpEffect.new()
	eff.max_hp_percent = 5
	eff.target = BattleTypes.Target.OWNER
	var ctx := _ctx([])
	ctx.owner = u
	eff.apply(ctx)
	assert_eq(u.hp, 9)

# --- 상태가 걸려 있는지 (수치 0 포함, 홍연 3단계 2026-12-05) ---

func test_has_status_min_zero_means_present():
	var cond := HasStatusCondition.new()
	cond.status_id = "mimong"
	cond.min_stacks = 0
	assert_false(cond.check(_ctx([])), "상태 없음")
	battle.apply_status(me, Fixture.status("mimong", false), 0, me)
	assert_true(cond.check(_ctx([])), "수치 0 으로 걸림")

# --- 반복·최소 방어도·자신과 대상 (홍연 3단계 2026-12-05) ---

func _flat_damage(n: int) -> DamageEffect:
	var d := DamageEffect.new()
	d.use_flat = true
	d.flat = n
	d.can_crit = false
	return d

func test_repeat_runs_n_times():
	var inst := battle.apply_status(me, Fixture.status("eye"), 0, me)
	inst.level = 2
	var lv := StatusLevelValue.new()
	lv.status_id = "eye"
	lv.offset = 1
	var r := RepeatEffect.new()
	r.count = lv
	r.effects.assign([_flat_damage(1)])
	r.apply(_ctx([foe]))
	assert_eq(foe.hp, 97)
	assert_eq(log.size(), 3)

func test_repeat_stops_when_targets_dead():
	var r := RepeatEffect.new()
	r.count = FixedValue.new(5)
	r.effects.assign([_flat_damage(60)])
	r.apply(_ctx([foe]))
	assert_eq(log.size(), 2)

# 대상이 죽어 버린 회는 화면용 HIT_SKIPPED 만 낸다 (본능의 발톱 연타 2026-12-28)
func test_repeat_reports_skipped_hits_without_changing_battle():
	var skipped: Array[BattleEvent] = []
	battle.events.subscribe(BattleTypes.Event.HIT_SKIPPED, func(e): skipped.append(e))
	var coins := Fixture.status("bleed")
	var add := ApplyStatusEffect.new()
	add.status = coins
	add.target = BattleTypes.Target.SELF
	var r := RepeatEffect.new()
	r.count = FixedValue.new(5)
	r.effects.assign([_flat_damage(60), add])
	r.apply(_ctx([foe]))
	assert_eq(log.size(), 2, "실제 피해는 두 번")
	assert_eq(skipped.map(func(e): return e.amount), [60, 60, 60])
	assert_eq(skipped[0].target, foe)
	assert_eq(skipped[0].actor, me)
	assert_eq(foe.hp, 0)
	assert_eq(me.get_status(coins.id).stacks, 2, "버린 회의 다른 효과는 없음")

# 반복 밖의 추가 1회(미친 발톱)도 대상이 이미 죽었으면 버린 타격으로 알린다
func test_damage_on_dead_target_is_skipped():
	var skipped: Array[BattleEvent] = []
	battle.events.subscribe(BattleTypes.Event.HIT_SKIPPED, func(e): skipped.append(e))
	_flat_damage(200).apply(_ctx([foe]))
	_flat_damage(30).apply(_ctx([foe]))
	assert_eq(skipped.size(), 1)
	assert_eq(skipped[0].amount, 30)

func test_block_min_percent():
	var b := BlockEffect.new()
	b.use_flat = true
	b.flat = 1
	var sum := EnemyStacksSumValue.new()
	sum.status_id = "bleed"
	b.multiplier = sum
	b.min_percent = 100
	b.target = BattleTypes.Target.SELF
	b.apply(_ctx([]))
	assert_eq(me.block, 50, "출혈 0 → 방어 100%")
	me.block = 0
	battle.apply_status(foe, Fixture.status("bleed"), 30, me)
	battle.apply_status(foe2, Fixture.status("bleed"), 40, me)
	b.apply(_ctx([]))
	assert_eq(me.block, 70, "출혈 합 70")

func test_self_and_targets_dedupes():
	var b := BlockEffect.new()
	b.percent = 100
	b.target = BattleTypes.Target.SELF_AND_TARGETS
	var ally := Fixture.unit(A, Vector2i(3, 0))
	b.apply(_ctx([me]))
	assert_eq(me.block, 50)
	var c := EffectContext.new()
	c.battle = battle
	c.actor = me
	c.owner = me
	c.targets.assign([ally])
	b.apply(c)
	assert_eq([me.block, ally.block], [100, 50], "방어도 수치는 행위자 방어 기준")

func test_block_preview_respects_min_percent():
	var b := BlockEffect.new()
	b.use_flat = true
	b.flat = 1
	var sum := EnemyStacksSumValue.new()
	sum.status_id = "bleed"
	b.multiplier = sum
	b.min_percent = 100
	assert_eq(b.preview_amount(_ctx([])), 50)


# --- 밀어내기·대상 행으로 이동 (홍연 4단계 2026-12-08) ---

func _bleed_on_block(n: int) -> PushEffect:
	var ap := ApplyStatusEffect.new()
	ap.status = Fixture.status("bleed")
	ap.stacks = n
	var p := PushEffect.new()
	p.blocked_effects.assign([ap])
	return p

func _rebuild(units_in: Array) -> void:
	var units: Array[BattleUnit] = []
	units.assign(units_in)
	battle = Battle.new(units, 7)

func test_push_moves_back_one():
	_bleed_on_block(4).apply(_ctx([foe]))
	assert_eq(foe.cell, Vector2i(2, 1))
	assert_null(foe.get_status("bleed"))

func test_push_blocked_by_unit_runs_effects():
	var behind := Fixture.unit(E, Vector2i(2, 1))
	_rebuild([me, foe, foe2, behind])
	_bleed_on_block(4).apply(_ctx([foe, foe2]))
	assert_eq(foe.cell, Vector2i(3, 1))
	assert_eq(foe.get_status("bleed").stacks, 4)
	# foe2 는 밀려남, 출혈 없음
	assert_eq(foe2.cell, Vector2i(2, 2))
	assert_null(foe2.get_status("bleed"))

func test_push_blocked_at_back_edge():
	foe.cell = Vector2i(0, 1)
	_bleed_on_block(4).apply(_ctx([foe]))
	assert_eq(foe.cell, Vector2i(0, 1))
	assert_eq(foe.get_status("bleed").stacks, 4)

func test_move_to_target_row_same_column():
	MoveToTargetRowEffect.new().apply(_ctx([foe2]))
	assert_eq(me.cell, Vector2i(3, 2))

func test_move_to_target_row_nearest_free():
	# (3,2) 막힘 → 가장 가까운 (2,2)
	_rebuild([me, foe, foe2, Fixture.unit(A, Vector2i(3, 2))])
	MoveToTargetRowEffect.new().apply(_ctx([foe2]))
	assert_eq(me.cell, Vector2i(2, 2))

func test_move_to_target_row_tie_prefers_front():
	me.cell = Vector2i(1, 1)
	# (1,2) 막힘 → (0,2) 와 (2,2) 가 같은 거리 → 앞쪽 (2,2)
	_rebuild([me, foe, foe2, Fixture.unit(A, Vector2i(1, 2))])
	MoveToTargetRowEffect.new().apply(_ctx([foe2]))
	assert_eq(me.cell, Vector2i(2, 2))

func test_move_to_target_row_full_row_stays():
	_rebuild([me, foe, foe2, Fixture.unit(A, Vector2i(0, 2)), Fixture.unit(A, Vector2i(1, 2)),
		Fixture.unit(A, Vector2i(2, 2)), Fixture.unit(A, Vector2i(3, 2))])
	MoveToTargetRowEffect.new().apply(_ctx([foe2]))
	assert_eq(me.cell, Vector2i(3, 1))


# --- 이번 라운드에 다른 아군에게 맞은 적 ---

func _hit_card(by: BattleUnit, t: BattleUnit) -> void:
	battle.apply_damage(by, t, 1, CardData.new())

func _hit_cond(negate := false) -> HitThisRoundCondition:
	var c := HitThisRoundCondition.new()
	c.negate = negate
	return c

func test_hit_this_round_condition():
	var bram := Fixture.unit(A, Vector2i(3, 0), {"attack": 100})
	_rebuild([me, bram, foe, foe2])
	_hit_card(bram, foe)
	assert_true(_hit_cond().check(_ctx([foe])))
	_hit_card(me, foe2)
	assert_false(_hit_cond().check(_ctx([foe2])))
	battle.apply_damage(null, foe2, 1, Fixture.status("bleed"), bram)
	assert_false(_hit_cond().check(_ctx([foe2])))

func test_hit_this_round_negate():
	var bram := Fixture.unit(A, Vector2i(3, 0), {"attack": 100})
	_rebuild([me, bram, foe, foe2])
	_hit_card(bram, foe)
	assert_false(_hit_cond(true).check(_ctx([foe])))
	assert_true(_hit_cond(true).check(_ctx([foe2])))

func test_round_hits_cleared_on_new_round():
	var bram := Fixture.unit(A, Vector2i(3, 0), {"attack": 100})
	_rebuild([me, bram, foe, foe2])
	_hit_card(bram, foe)
	battle.start_round()
	assert_false(_hit_cond().check(_ctx([foe])))
