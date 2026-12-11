extends GutTest
# 레벨업 효과 (홍연 2단계 혈안, 2026-12-05)
# 설계: docs/superpowers/specs/2026-12-05-hongyeon-blood-eye-design.md

const A := BattleTypes.Side.ALLY
const E := BattleTypes.Side.ENEMY

var a: BattleUnit
var battle: Battle
var effect: LevelUpEffect

func _step(line: String, coins: int, apply: Array, remove: Array = []) -> LevelStep:
	var s := LevelStep.new()
	s.line_loc = {"ko": line}
	s.coins_needed = coins
	s.apply.assign(apply)
	s.remove_ids.assign(remove)
	return s

func before_each():
	a = Fixture.unit(A, Vector2i(3, 0))
	var units: Array[BattleUnit] = [a, Fixture.unit(E, Vector2i(3, 0))]
	battle = Battle.new(units, 1)
	battle.start_battle()
	var eye := Fixture.status("eye")
	eye.tag = BattleTypes.StatusTag.PASSIVE
	effect = LevelUpEffect.new()
	effect.status_id = "eye"
	effect.steps.assign([
		_step("L0", 0, [Fixture.status("s0", false)]),
		_step("L1", 3, [Fixture.status("s1", false)], ["s0"]),
		_step("L2", 4, [Fixture.status("s2", false)]),
	])
	battle.apply_status(a, eye, 0, a)

func _run(start := false):
	effect.start = start
	var ctx := EffectContext.new()
	ctx.battle = battle
	ctx.owner = a
	effect.apply(ctx)

func test_start_applies_step0_and_notes():
	_run(true)
	var inst := a.get_status("eye")
	assert_eq(inst.level, 0)
	assert_not_null(a.get_status("s0"))
	assert_eq(Array(inst.notes), ["L0", "L1", "L2"])
	assert_eq(inst.highlighted_note, 0)

func test_not_enough_coins_no_level():
	_run(true)
	battle.change_stacks(a, "eye", 2)
	_run()
	assert_eq(a.get_status("eye").level, 0)
	assert_eq(a.stacks_of("eye"), 2)

func test_level_up_swaps_statuses_and_spends_coins():
	_run(true)
	battle.change_stacks(a, "eye", 3)
	_run()
	var inst := a.get_status("eye")
	assert_eq([inst.level, inst.stacks, inst.highlighted_note], [1, 0, 1])
	assert_null(a.get_status("s0"))
	assert_not_null(a.get_status("s1"))
	assert_not_null(a.get_status("eye"))

func test_one_level_per_call_and_carry_over():
	_run(true)
	battle.change_stacks(a, "eye", 12)
	_run()
	assert_eq([a.get_status("eye").level, a.stacks_of("eye")], [1, 9])
	_run()
	assert_eq([a.get_status("eye").level, a.stacks_of("eye")], [2, 5])
	_run()
	assert_eq([a.get_status("eye").level, a.stacks_of("eye")], [2, 5])
