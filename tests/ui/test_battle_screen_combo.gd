extends GutTest
# 전투 화면 + 연타 연출 (2026-12-28): 타격마다 그 숫자만 뜨고, HP 는 마무리의 show_results 에 한 번에 준다

const Base := preload("res://tests/ui/test_battle_screen_performance.gd")
const Combo := preload("res://tests/performances/test_card_performance_combo.gd")

var _base: GutTest
var pops: Array = []

func before_each():
	_base = autofree(Base.new())
	pops = []

func _packed(names = null) -> PackedScene:
	var p: CardPerformance = Combo.build(names) if names else Combo.build()
	var ps := PackedScene.new()
	ps.pack(p)
	p.free()
	return ps

# 공격 10 짜리 아군이 count 번 때리는 카드로 시작한 전투 화면
func _screen(count: int, enemy_hp := 100, names = null) -> BattleScreen:
	var card: CardData = _base._card("연타", "melee", _packed(names))
	var r := RepeatEffect.new()
	r.count = FixedValue.new(count)
	r.effects.assign(card.effects)
	card.effects.assign([r])
	var d: BattleData = _base._data(enemy_hp)
	d.allies[0].unit.deck.assign([card, card, card])
	var s: BattleScreen = load("res://Scenes/ui/battle_screen/battle_screen.tscn").instantiate()
	s.battle_data = d
	s.enemy_delay = 0.0
	s.shield_effect = null
	add_child_autofree(s)
	s.damage_shown.connect(func(u, amount): pops.append([u.data.loc_name(), amount]))
	return s

func _use(s: BattleScreen) -> void:
	_base._use(s, "연타")

func _done(s: BattleScreen) -> void:
	await wait_until(func(): return not s.get_node("%PerformanceQueue").is_busy(), 4.0)


func test_each_hit_pops_its_own_number():
	var s := _screen(3)
	var foe: BattleUnit = _base._unit(s, "적A")
	var hp_before: String = _base._hp_text(s, foe)
	_use(s)
	assert_eq(pops, [], "카드를 놓은 순간에는 숫자가 없다")
	await wait_until(func(): return pops.size() == 1, 2.0)
	assert_eq(pops, [["적A", 10]])
	assert_eq(_base._hp_text(s, foe), hp_before, "HP 는 아직 그대로")
	await _done(s)
	assert_eq(pops, [["적A", 10], ["적A", 10], ["적A", 10]])
	assert_ne(_base._hp_text(s, foe), hp_before)
	assert_eq(foe.hp, 70)

func test_dead_target_still_takes_every_hit():
	var s := _screen(5, 15)
	_use(s)
	await _done(s)
	assert_eq(pops.size(), 5, "두 번째에 죽을 피해여도 다섯 번")
	assert_eq(pops[4], ["적A", 10])

func test_missing_hit_keys_show_rest_with_results():
	var s := _screen(4, 100, {&"combo_start": 0.1, &"combo_finish": 0.2})
	_use(s)
	await _done(s)
	assert_eq(pops.size(), 4)

func test_counter_damage_pops_once_separately():
	var s := _screen(2)
	var step := PerformanceStep.new()
	step.kind = PerformanceStep.Kind.CARD
	step.actor = _base._unit(s, "홍연")
	step.target = _base._unit(s, "적A")
	step.card = step.actor.data.deck[0]
	var T := BattleTypes.Event.DAMAGE_TAKEN
	for e in [[step.actor, step.target, 10], [step.target, step.actor, 4], [step.actor, step.target, 11]]:
		step.events.append(BattleEvent.make(T, e[0], e[1], e[2]))
	step.snapshot(s.session.battle.units)
	s.get_node("%PerformanceQueue").push([step] as Array[PerformanceStep])
	await _done(s)
	assert_eq(pops, [["적A", 10], ["적A", 11], ["홍연", 4]])

func test_only_last_hit_has_hitstop():
	var s := _screen(3)
	s.hitstop_freeze = 0.1
	s.hitstop_time = 0.1
	_use(s)
	await wait_until(func(): return pops.size() == 1, 2.0)
	var foe: UnitToken = s._tokens[_base._unit(s, "적A")]
	assert_false(foe.sprite().has_meta(&"_hitstop"))
	await wait_until(func(): return pops.size() == 3, 2.0)
	assert_true(foe.sprite().has_meta(&"_hitstop"))
	await _done(s)

func test_single_performance_still_sums():
	var s := _screen(3)
	var card: CardData = s.session.active.hand[0]
	card.performance = _base._std_perf()
	_use(s)
	await _done(s)
	assert_eq(pops, [["적A", 30]])
