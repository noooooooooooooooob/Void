extends GutTest
# 카드 단계의 타격 세기 (본능의 발톱 연타 2026-12-28): 행위자가 준 피해를 대상마다 순서대로 묶는다

const E := BattleTypes.Event

var me: BattleUnit
var foe: BattleUnit
var foe2: BattleUnit

func before_each():
	me = Fixture.unit(BattleTypes.Side.ALLY, Vector2i(0, 0))
	foe = Fixture.unit(BattleTypes.Side.ENEMY, Vector2i(0, 0))
	foe2 = Fixture.unit(BattleTypes.Side.ENEMY, Vector2i(1, 0))

func _step(events: Array) -> PerformanceStep:
	var s := PerformanceStep.new()
	s.kind = PerformanceStep.Kind.CARD
	s.actor = me
	s.target = foe
	for e in events:
		s.events.append(BattleEvent.make(e[0], e[1], e[2], e[3]))
	return s

func _amounts(s: PerformanceStep) -> Array:
	return s.hits().map(func(h): return h.map(func(e): return e.amount))


func test_each_damage_is_one_hit():
	assert_eq(_amounts(_step([[E.DAMAGE_DEALT, me, foe, 8], [E.DAMAGE_TAKEN, me, foe, 8], [E.DAMAGE_TAKEN, me, foe, 9]])), [[8], [9]])

func test_counter_and_bleed_do_not_count():
	assert_eq(_amounts(_step([[E.DAMAGE_TAKEN, me, foe, 8], [E.DAMAGE_TAKEN, foe, me, 5], [E.DAMAGE_TAKEN, null, foe, 3]])), [[8]])

func test_area_hit_is_grouped():
	assert_eq(_amounts(_step([[E.DAMAGE_TAKEN, me, foe, 8], [E.DAMAGE_TAKEN, me, foe2, 7],
		[E.DAMAGE_TAKEN, me, foe, 6], [E.DAMAGE_TAKEN, me, foe2, 5]])), [[8, 7], [6, 5]])

func test_skipped_hits_follow_real_ones():
	assert_eq(_amounts(_step([[E.DAMAGE_TAKEN, me, foe, 8], [E.UNIT_DIED, me, foe, 0], [E.HIT_SKIPPED, me, foe, 8]])), [[8], [8]])

func test_no_damage_is_no_hit():
	assert_eq(_step([]).hits(), [])
