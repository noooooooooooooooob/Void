extends GutTest
# 전투 화면의 에너지 쉴드 (2026-12-28): 얻을 때·막을 때 막이 뜨고, 끝날 때까지 다음 행동이 막힌다

const A := BattleTypes.Side.ALLY
const E := BattleTypes.Side.ENEMY
const PerfBuild := preload("res://tests/performances/test_card_performance.gd")


func _card(name: String, type: String, effect: CardEffect, perf: PackedScene = null) -> CardData:
	var c := CardData.new()
	c.name_loc = {"ko": name}
	c.attack_type = type
	c.sp = 0
	c.effects.assign([effect])
	c.performance = perf
	return c

func _hit() -> DamageEffect:
	var d := DamageEffect.new()
	d.percent = 100
	d.can_crit = false
	return d

func _perf(length: float, keys: Array) -> PackedScene:
	var p: CardPerformance = PerfBuild.build(keys, length)
	var ps := PackedScene.new()
	ps.pack(p)
	p.free()
	return ps

func _slot(name: String, cell: Vector2i, speed: int, deck: Array) -> BattleSlot:
	var d := UnitData.new()
	d.name_loc = {"ko": name}
	d.speed_min = speed
	d.speed_max = speed
	d.attack = 10
	d.defense = 10
	d.max_hp = 45
	d.deck.assign(deck)
	var s := BattleSlot.new()
	s.unit = d
	s.cell = cell
	return s

func _screen(hero_cards: Array, enemy_card: CardData = null, fx := true) -> BattleScreen:
	var d := BattleData.new()
	d.allies.assign([_slot("홍연", Vector2i(3, 1), 10, hero_cards)])
	d.enemies.assign([_slot("적", Vector2i(3, 1), 2, [enemy_card if enemy_card else _card("타격", "melee", _hit())])])
	var s: BattleScreen = load("res://Scenes/ui/battle_screen/battle_screen.tscn").instantiate()
	s.battle_data = d
	s.enemy_delay = 0.0
	if not fx:
		s.shield_effect = null
	add_child_autofree(s)
	return s

func _guard(perf: PackedScene = null) -> CardData:
	return _card("방어", "self", BlockEffect.new(), perf)

func _use(s: BattleScreen) -> void:
	s.select_card(0)
	s.select_card(0)

func _q(s: BattleScreen) -> PerformanceQueue:
	return s.get_node("%PerformanceQueue")

func _shields(s: BattleScreen) -> Array:
	return s.get_node("%EffectLayer").get_children().filter(func(n): return n is ShieldEffect and not n.is_queued_for_deletion())

func _side(fx: ShieldEffect) -> float:
	return fx.get_node("%Panel").material.get_shader_parameter("side")

func _unit(s: BattleScreen, side: int) -> BattleUnit:
	return s.session.battle.units.filter(func(u): return u.side == side)[0]


func test_gain_blocks_next_card_until_done():
	var s := _screen([_guard(), _guard(), _guard()])
	var hero := s.session.active
	_use(s)
	assert_eq(_shields(s).size(), 1)
	assert_true(_q(s).is_busy())
	assert_false(s.select_card(0), "막이 떠 있는 동안 카드를 못 쓴다")
	s.press_end_turn()
	assert_same(s.session.active, hero, "차례 끝내기도 막힌다")
	assert_true(await wait_for_signal(_q(s).drained, 1.5))
	assert_false(_q(s).is_busy())
	assert_true(s.select_card(0))

func test_without_effect_everything_is_immediate():
	var s := _screen([_guard(), _guard()], null, false)
	_use(s)
	assert_false(_q(s).is_busy())
	assert_eq(_shields(s).size(), 0)

func test_longer_performance_is_not_extended():
	var s := _screen([_guard(_perf(1.2, [[0.05, "show_results", []]]))])
	watch_signals(_q(s))
	_use(s)
	await wait_seconds(1.0)
	assert_eq(_shields(s).size(), 0, "막은 먼저 끝났다")
	assert_true(_q(s).is_busy(), "연출이 아직 남았다")
	assert_true(await wait_for_signal(_q(s).drained, 1.0))
	assert_signal_emit_count(_q(s), "drained", 1)

func test_shorter_performance_waits_for_shield():
	var s := _screen([_guard(_perf(0.2, [[0.1, "show_results", []]]))])
	watch_signals(_q(s))
	_use(s)
	await wait_seconds(0.5)
	assert_null(_q(s).current_performance())
	assert_true(_q(s).is_busy())
	assert_true(await wait_for_signal(_q(s).drained, 1.0))
	assert_signal_emit_count(_q(s), "drained", 1)

func test_freed_early_releases():
	var s := _screen([_guard()])
	_use(s)
	_shields(s)[0].queue_free()
	await wait_process_frames(4)
	assert_false(_q(s).is_busy())

func test_restart_releases():
	var s := _screen([_guard(), _guard()])
	_use(s)
	s.restart()
	assert_false(_q(s).is_busy())
	assert_eq(_shields(s).size(), 0)

func test_block_shows_only_when_blocked_and_from_the_attacker():
	var s := _screen([_card("타격", "melee", _hit()), _card("타격", "melee", _hit())])
	_use(s)
	assert_eq(_shields(s).size(), 0, "쉴드가 없으면 안 뜬다")
	_unit(s, E).block = 3
	_use(s)
	assert_eq(_shields(s).size(), 1, "일부만 막아도 뜬다")
	assert_eq(_side(_shields(s)[0]), -1.0, "적은 왼쪽을 맞는다")

func test_actorless_damage_hits_from_the_other_side():
	var s := _screen([_guard()])
	var hero := _unit(s, A)
	hero.block = 5
	s.session.battle.apply_damage(null, hero, 3)
	s._flush()
	assert_eq(_side(_shields(s)[0]), 1.0, "아군은 오른쪽")

func test_block_at_each_hit_key_and_replaces_old():
	var s := _screen([_card("타격", "melee", _hit(), _perf(0.6, [[0.1, "hit", []], [0.2, "hit", []], [0.25, "show_results", []]]))])
	_unit(s, E).block = 20
	_use(s)
	assert_eq(_shields(s).size(), 0, "hit 전에는 없다")
	await wait_for_signal(_q(s).hit, 1.0)
	await wait_process_frames(1)
	var first: ShieldEffect = _shields(s)[0]
	await wait_for_signal(_q(s).hit, 1.0)
	await wait_process_frames(1)
	assert_eq(_shields(s).size(), 1, "새 막이 앞의 막을 대신한다")
	assert_true(not is_instance_valid(first) or first != _shields(s)[0])
	await wait_for_signal(_q(s).drained, 2.0)

func test_performance_without_hit_key_shows_block_at_results():
	var s := _screen([_card("타격", "melee", _hit(), _perf(0.3, [[0.1, "show_results", []]]))])
	_unit(s, E).block = 20
	_use(s)
	await wait_seconds(0.15)
	assert_eq(_shields(s).size(), 1)
	await wait_for_signal(_q(s).drained, 2.0)

func test_enemy_turn_waits():
	var s := _screen([_card("타격", "melee", _hit())], _guard())
	s.press_end_turn()
	assert_true(s.session.is_enemy_turn())
	s.session.step_enemy()
	assert_eq(_shields(s).size(), 1)
	assert_true(_q(s).is_busy())
	assert_false(s.select_card(0), "적의 막이 끝날 때까지 내 카드도 기다린다")
	assert_true(await wait_for_signal(_q(s).drained, 1.5))

func test_start_with_shield_draws_the_screen_and_waits():
	# 철벽 결정: 전투가 시작되자마자 적이 쉴드를 얻는다. 막이 떠 있어도 손패·차례 글은 보인다
	var d := BattleData.new()
	d.allies.assign([_slot("홍연", Vector2i(3, 1), 10, [_guard(), _guard()])])
	d.enemies.assign([_slot("적", Vector2i(3, 1), 2, [_guard()])])
	d.enemies[0].unit.passives.assign([load("res://statuses/data/crystal_wall.tres")])
	var s: BattleScreen = load("res://Scenes/ui/battle_screen/battle_screen.tscn").instantiate()
	s.battle_data = d
	s.enemy_delay = 0.0
	add_child_autofree(s)
	assert_eq(_shields(s).size(), 1)
	assert_eq(s.get_node("%Hand").get_child_count(), 2, "손패가 바로 보인다")
	assert_false(s.select_card(0))
	assert_true(await wait_for_signal(_q(s).drained, 1.5))
	assert_true(s.select_card(0))
