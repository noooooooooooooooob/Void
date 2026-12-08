extends GutTest

var owner_unit: BattleUnit
var ctx: EffectContext

func before_each():
	owner_unit = Fixture.unit(BattleTypes.Side.ALLY, Vector2i.ZERO, {"max_hp": 100})
	ctx = EffectContext.new()
	ctx.owner = owner_unit
	ctx.actor = owner_unit


func test_fixed():
	assert_eq(FixedValue.new(2).evaluate(ctx), 2.0)

func test_stack_count_of_owner():
	owner_unit.add_status(Fixture.status("bleed"), 4, owner_unit)
	assert_eq(StackCountValue.new("bleed").evaluate(ctx), 4.0)
	assert_eq(StackCountValue.new("none").evaluate(ctx), 0.0)

func test_stack_count_of_actor():
	var other := Fixture.unit(BattleTypes.Side.ENEMY, Vector2i.ZERO)
	other.add_status(Fixture.status("blood"), 2, other)
	ctx.actor = other
	assert_eq(StackCountValue.new("blood", BattleTypes.Who.ACTOR).evaluate(ctx), 2.0)

func test_consumed():
	ctx.values["consumed:blood"] = 5
	assert_eq(ConsumedValue.new("blood").evaluate(ctx), 5.0)
	assert_eq(ConsumedValue.new("other").evaluate(ctx), 0.0)

func test_event_amount():
	assert_eq(EventAmountValue.new().evaluate(ctx), 0.0)
	ctx.event = BattleEvent.make(BattleTypes.Event.DAMAGE_DEALT, null, null, 30)
	assert_eq(EventAmountValue.new().evaluate(ctx), 30.0)

func test_missing_hp_percent():
	owner_unit.hp = 25
	assert_eq(MissingHpPercentValue.new().evaluate(ctx), 75.0)


# --- 홍연 1단계 (2026-12-04) ---

func _foe(bleed: int) -> BattleUnit:
	var u := Fixture.unit(BattleTypes.Side.ENEMY, Vector2i.ZERO)
	if bleed > 0:
		u.add_status(Fixture.status("bleed"), bleed, owner_unit)
	return u

func test_stack_count_target_uses_current_target_then_first_target():
	var a := _foe(3)
	var b := _foe(5)
	ctx.targets.assign([a, b])
	var v := StackCountValue.new("bleed", BattleTypes.Who.TARGET)
	assert_eq(v.evaluate(ctx), 3.0)
	ctx.current_target = b
	assert_eq(v.evaluate(ctx), 5.0)

func test_stack_count_target_without_targets_is_zero():
	assert_eq(StackCountValue.new("bleed", BattleTypes.Who.TARGET).evaluate(ctx), 0.0)

func test_stack_count_target_reads_dead_unit():
	var a := _foe(4)
	a.alive = false
	ctx.targets.assign([a])
	assert_eq(StackCountValue.new("bleed", BattleTypes.Who.TARGET).evaluate(ctx), 4.0)

func test_stack_count_percent_halves():
	owner_unit.add_status(Fixture.status("bleed"), 7, owner_unit)
	var v := StackCountValue.new("bleed")
	v.percent = 50
	assert_eq(v.evaluate(ctx), 3.5)

func test_recorded_value_reads_ctx_values():
	ctx.values["dealt"] = 91
	var v := RecordedValue.new()
	v.key = "dealt"
	v.percent = 25
	assert_eq(v.evaluate(ctx), 22.75)
	v.key = "none"
	assert_eq(v.evaluate(ctx), 0.0)

func test_missing_hp_step():
	var v := MissingHpStepValue.new()
	assert_eq(v.evaluate(ctx), 1.0)  # HP 100
	owner_unit.hp = 91
	assert_eq(v.evaluate(ctx), 1.0)
	owner_unit.hp = 65
	assert_almost_eq(v.evaluate(ctx), 1.3, 0.0001)
	v.per_step = 0.15
	assert_almost_eq(v.evaluate(ctx), 1.45, 0.0001)
	v.base = 0.0
	v.per_step = 1.0
	assert_eq(v.evaluate(ctx), 3.0)

# --- 홍연 3단계 (2026-12-05) ---

func test_status_level_value_reads_level_plus_offset():
	var inst := owner_unit.add_status(Fixture.status("eye"), 0, owner_unit)
	inst.level = 2
	var v := StatusLevelValue.new()
	v.status_id = "eye"
	v.offset = 1
	assert_eq(v.evaluate(ctx), 3.0)

func test_status_level_value_missing_status():
	var v := StatusLevelValue.new()
	v.status_id = "eye"
	v.offset = 1
	assert_eq(v.evaluate(ctx), 1.0)

func test_enemy_stacks_sum():
	var e1 := Fixture.unit(BattleTypes.Side.ENEMY, Vector2i(3, 0))
	var e2 := Fixture.unit(BattleTypes.Side.ENEMY, Vector2i(3, 1))
	var units: Array[BattleUnit] = [owner_unit, e1, e2]
	var battle := Battle.new(units)
	ctx.battle = battle
	battle.apply_status(e1, Fixture.status("bleed"), 3, owner_unit)
	battle.apply_status(e2, Fixture.status("bleed"), 4, owner_unit)
	var v := EnemyStacksSumValue.new()
	v.status_id = "bleed"
	assert_eq(v.evaluate(ctx), 7.0)

func test_recorded_value_plus():
	var v := RecordedValue.new()
	v.key = "dashed"
	v.percent = 25
	v.plus = 1.0
	assert_eq(v.evaluate(ctx), 1.0)
	ctx.values["dashed"] = 2
	assert_eq(v.evaluate(ctx), 1.5)
