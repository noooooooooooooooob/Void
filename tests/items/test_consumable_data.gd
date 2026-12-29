extends GutTest

func _line(type: int, kind: int, amount: int) -> ConsumableLine:
	var l := ConsumableLine.new()
	l.type = type
	l.kind = kind
	l.amount = amount
	return l

func test_flat_amount_ignores_max():
	assert_eq(_line(ConsumableLine.Type.HEAL_HP, ConsumableLine.Kind.FLAT, 30).amount_for(100), 30)

func test_percent_amount_is_floored_share_of_max():
	assert_eq(_line(ConsumableLine.Type.HEAL_HP, ConsumableLine.Kind.PERCENT, 25).amount_for(90), 22)

func test_amount_is_at_least_one():
	assert_eq(_line(ConsumableLine.Type.HEAL_SP, ConsumableLine.Kind.PERCENT, 10).amount_for(3), 1)

func test_zero_amount_is_zero():
	assert_eq(_line(ConsumableLine.Type.HEAL_SP, ConsumableLine.Kind.FLAT, 0).amount_for(3), 0)
	assert_eq(_line(ConsumableLine.Type.HEAL_HP, ConsumableLine.Kind.PERCENT, 0).amount_for(100), 0)

func test_negative_flat_amount_keeps_sign():
	assert_eq(_line(ConsumableLine.Type.HEAL_HP, ConsumableLine.Kind.FLAT, -20).amount_for(100), -20)

func test_negative_percent_is_floored_magnitude_with_sign():
	assert_eq(_line(ConsumableLine.Type.HEAL_HP, ConsumableLine.Kind.PERCENT, -20).amount_for(99), -19)

func test_negative_amount_is_at_most_minus_one():
	assert_eq(_line(ConsumableLine.Type.HEAL_HP, ConsumableLine.Kind.PERCENT, -1).amount_for(10), -1)

func test_describe_negative():
	assert_eq(_line(ConsumableLine.Type.HEAL_HP, ConsumableLine.Kind.FLAT, -20).describe(), tr("UI_ITEM_HEAL_HP") + " -20")
	assert_eq(_line(ConsumableLine.Type.HEAL_SP, ConsumableLine.Kind.PERCENT, -10).describe(), tr("UI_ITEM_HEAL_SP") + " -10%")

func test_new_item_targets_allies_single():
	var item := ConsumableData.new()
	assert_eq(item.target, ConsumableData.Target.ALLY)
	assert_true(item.area.is_empty())

func test_allows_side():
	var item := ConsumableData.new()
	assert_true(item.allows_side(BattleTypes.Side.ALLY))
	assert_false(item.allows_side(BattleTypes.Side.ENEMY))
	item.target = ConsumableData.Target.ENEMY
	assert_false(item.allows_side(BattleTypes.Side.ALLY))
	assert_true(item.allows_side(BattleTypes.Side.ENEMY))
	item.target = ConsumableData.Target.BOTH
	assert_true(item.allows_side(BattleTypes.Side.ALLY))
	assert_true(item.allows_side(BattleTypes.Side.ENEMY))

func test_describe():
	assert_eq(_line(ConsumableLine.Type.HEAL_HP, ConsumableLine.Kind.FLAT, 30).describe(), tr("UI_ITEM_HEAL_HP") + " +30")
	assert_eq(_line(ConsumableLine.Type.HEAL_SP, ConsumableLine.Kind.PERCENT, 20).describe(), tr("UI_ITEM_HEAL_SP") + " +20%")

func test_item_describes_all_lines():
	var item := ConsumableData.new()
	item.lines.assign([
		_line(ConsumableLine.Type.HEAL_HP, ConsumableLine.Kind.FLAT, 30),
		_line(ConsumableLine.Type.HEAL_SP, ConsumableLine.Kind.FLAT, 2)])
	assert_eq(item.describe_lines(), tr("UI_ITEM_HEAL_HP") + " +30\n" + tr("UI_ITEM_HEAL_SP") + " +2")


# 좁은 자리에 쓰는 한 줄 설명 (가방·보상 줄): 설명이 있으면 설명, 없으면 효과 줄들을 가운뎃점으로 (2026-12-30)
func test_one_line_prefers_description():
	var item := ConsumableData.new()
	item.lines.assign([_line(ConsumableLine.Type.HEAL_HP, ConsumableLine.Kind.FLAT, 30), _line(ConsumableLine.Type.HEAL_SP, ConsumableLine.Kind.FLAT, 2)])
	assert_eq(item.one_line(), "%s +30 · %s +2" % [tr("UI_ITEM_HEAL_HP"), tr("UI_ITEM_HEAL_SP")])
	item.description_loc = {"ko": "첫 줄\n둘째 줄"}
	assert_eq(item.one_line(), "첫 줄 · 둘째 줄")
