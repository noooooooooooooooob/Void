extends GutTest
# 홍연 궁극기 핏빛 비: 혈안(레벨 4)에 전투당 한 번, 날씨가 바뀌고 세 효과가 걸린다

const HY := "res://entities/units/hongyeon/hongyeon.tres"
const E := BattleTypes.Event

var b: Battle
var hong: BattleUnit
var pal: BattleUnit
var foe: BattleUnit

func _w(id: String) -> WeatherData:
	return load("res://weather/%s.tres" % id)

func _plain(side: int) -> BattleUnit:
	var d := UnitData.new()
	d.max_hp = 500
	return BattleUnit.new(d, side, Vector2i(3, 0))

func before_each():
	hong = BattleUnit.new(load(HY), BattleTypes.Side.ALLY, Vector2i(3, 1))
	pal = _plain(BattleTypes.Side.ALLY)
	foe = _plain(BattleTypes.Side.ENEMY)
	b = Battle.new([hong, pal, foe] as Array[BattleUnit], 1)
	b.base_weather = _w("rain")
	b.start_battle()

func _awaken() -> void:
	b.apply_status(hong, load("res://statuses/data/hyeoran.tres"), 0, hong)

func _card(category := "attack") -> CardData:
	var c := CardData.new()
	c.category = category
	return c

func test_needs_blood_eye():
	assert_false(b.can_use_ultimate(hong))
	assert_false(b.use_ultimate(hong))
	assert_eq(b.weather, _w("rain"))
	_awaken()
	assert_true(b.can_use_ultimate(hong))
	assert_false(b.can_use_ultimate(pal), "궁극기가 없는 유닛")

func test_replaces_weather_and_its_effect():
	_awaken()
	assert_not_null(foe.get_status("weather_rain"))
	assert_true(b.use_ultimate(hong))
	assert_eq(b.weather, _w("blood_rain"))
	for u in b.units:
		assert_null(u.get_status("weather_rain"))

func test_once_per_battle():
	_awaken()
	b.use_ultimate(hong)
	assert_false(b.can_use_ultimate(hong))
	assert_false(b.use_ultimate(hong))
	b.start_battle()
	assert_eq(b.weather, _w("rain"), "다음 전투는 그 전투의 날씨")
	_awaken()
	assert_true(b.can_use_ultimate(hong), "다음 전투에는 다시")

func test_costs_nothing_and_is_not_a_card():
	_awaken()
	hong.sp = 0
	var played := []
	b.events.subscribe(E.BEFORE_CARD_PLAYED, func(e): played.append(e))
	var hand := hong.hand.size()
	assert_true(b.use_ultimate(hong))
	assert_eq(played.size(), 0)
	assert_eq(hong.hand.size(), hand)
	assert_eq(hong.sp, 0)

func test_attack_leaves_bleed():
	b.set_weather(_w("blood_rain"))
	b.apply_damage(pal, foe, 20, _card())
	assert_eq(foe.stacks_of("bleed"), 1)
	b.apply_damage(pal, foe, 20, _card("skill"))
	assert_eq(foe.stacks_of("bleed"), 1, "공격 카드만")
	foe.block = 100
	b.apply_damage(pal, foe, 20, _card())
	assert_eq(foe.stacks_of("bleed"), 1, "다 막히면 없음")

func test_enemy_attack_leaves_no_bleed():
	b.set_weather(_w("blood_rain"))
	b.apply_damage(foe, pal, 20, _card())
	assert_eq(pal.stacks_of("bleed"), 0)

func test_heals_attacker_only_against_bleeding():
	b.set_weather(_w("blood_rain"))
	pal.hp = 100
	b.apply_damage(pal, foe, 50, _card())
	assert_eq(pal.hp, 100, "때리기 전에 출혈이 없었다")
	b.apply_damage(pal, foe, 50, _card())
	assert_eq(pal.hp, 105)
	b.apply_damage(pal, foe, 4, _card())
	assert_eq(pal.hp, 106, "최소 1")
	b.apply_damage(foe, pal, 50, _card())
	assert_eq(pal.hp, 56)
	assert_eq(foe.hp, 500 - 104, "적은 회복하지 않는다")

func test_bleed_scent_hits_everyone_after_old_bleed():
	b.set_weather(_w("blood_rain"))
	for u: BattleUnit in [pal, foe]:
		b.begin_turn(u)
		assert_eq(u.stacks_of("bleed"), 1)
		assert_eq(u.hp, 500)
		b.begin_turn(u)
		assert_eq(u.hp, 499, "1 이 터지고")
		assert_eq(u.stacks_of("bleed"), 1, "다시 1")

func test_scent_order_does_not_depend_on_when_bleed_was_applied():
	b.apply_status(foe, load("res://statuses/data/blood.tres"), 4, pal)
	b.set_weather(_w("blood_rain"))
	b.begin_turn(foe)
	assert_eq(foe.hp, 496)
	assert_eq(foe.stacks_of("bleed"), 3, "4 → 2 → +1")

func test_performance_step_uses_ultimate_scene():
	var rec := PerformanceRecorder.new(b)
	_awaken()
	rec.take_steps()
	b.use_ultimate(hong)
	var steps := rec.take_steps()
	assert_eq(steps.size(), 1)
	assert_eq(PerformanceQueue.scene_of(steps[0]), hong.data.ultimate_performance)
	assert_true(steps[0].events.any(func(e): return e.type == E.WEATHER_CHANGED))

func test_session_only_on_own_turn():
	var s := BattleSession.new(load("res://battles/test_battle.tres"))
	assert_false(s.can_use_ultimate())
	s.battle = b
	s.active = pal
	_awaken()
	assert_false(s.can_use_ultimate())
	s.active = hong
	assert_true(s.can_use_ultimate())
	hong.pending_instinct_picks = 1
	assert_false(s.use_ultimate(), "본능부터 고른다")
	hong.pending_instinct_picks = 0
	watch_signals(s)
	assert_true(s.use_ultimate())
	assert_signal_emitted(s, "changed")
