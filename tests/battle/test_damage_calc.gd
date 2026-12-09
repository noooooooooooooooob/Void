extends GutTest
# DamageCalc: 이름 붙은 피해 계산 단계 (설계 2026-12-10-damage-stages-design.md)

const S := DamageCalc.Stage

func test_stage_order_is_fixed():
	assert_eq(DamageCalc.ORDER, [S.BASE, S.CARD_BONUS, S.MULTIPLIER, S.CRIT, S.ROUND,
		S.GUARD, S.PERCENT, S.FINAL_BONUS, S.BLOCK])

func test_base_attack_percent_or_flat():
	assert_eq(DamageCalc.base(40, 150.0, false, 7), 60.0)
	assert_eq(DamageCalc.base(40, 150.0, true, 7), 7.0)

func test_card_bonus_only_with_card_user():
	var u := Fixture.unit(BattleTypes.Side.ALLY, Vector2i.ZERO)
	var s := Fixture.status("boiling_blood")
	s.card_damage_bonus_per_stack = 1.0
	u.add_status(s, 3, u)
	assert_eq(DamageCalc.card_bonus(60.0, u), 63.0)
	assert_eq(DamageCalc.card_bonus(60.0, null), 60.0)

func test_crit_and_round():
	assert_eq(DamageCalc.crit(1.5, 150), 2.25)
	assert_eq(DamageCalc.round_hit(2.25), 2)
	assert_eq(DamageCalc.round_hit(0.2), 1)

func test_guard_reduces_with_min_one():
	assert_eq(DamageCalc.guard(10, 30.0), 7)
	assert_eq(DamageCalc.guard(1, 90.0), 1)

func test_percent_both_sides_floor_min_one():
	assert_eq(DamageCalc.percent(100, 0.0, 0.0), 100)
	assert_eq(DamageCalc.percent(100, 20.0, 50.0), 180)
	assert_eq(DamageCalc.percent(1, -90.0, 0.0), 1)

func test_final_bonus_never_negative():
	assert_eq(DamageCalc.final_bonus(10, 4), 14)
	assert_eq(DamageCalc.final_bonus(10, -4), 10)

func test_blocked_part():
	assert_eq(DamageCalc.blocked(10, 4), 4)
	assert_eq(DamageCalc.blocked(10, 40), 10)
