extends GutTest
# 홍연 광란 연출 (2026-12-28): 심장에서 뿜은 피가 꼬챙이가 되어 적 몸 가운데에 한꺼번에 내리꽂힌다. 꼬챙이 수 = 1 + 잃은 HP 10% 단계

const SCENE := "res://Scenes/performances/hongyeon/hongyeon_frenzy.tscn"
const A := BattleTypes.Side.ALLY
const E := BattleTypes.Side.ENEMY


func _anim(p: CardPerformance) -> Animation:
	return p.get_node("AnimationPlayer").get_animation(&"perform")


func _calls(a: Animation, method: StringName) -> Array:
	var out := []
	for t in a.get_track_count():
		if a.track_get_type(t) == Animation.TYPE_METHOD:
			for k in a.track_get_key_count(t):
				if a.method_track_get_name(t, k) == method:
					out.append(a.track_get_key_time(t, k))
	return out


func test_count_follows_ten_percent_steps():
	for c in [[0.0, 1], [0.09, 1], [0.1, 2], [1.0 - 0.7, 4], [0.35, 4], [0.95, 10], [1.0, 10]]:
		assert_eq(BloodSpears.count_for(c[0]), c[1], "잃은 HP %s" % c[0])


func test_step_remembers_missing_hp_when_card_was_played():
	var hero := Fixture.unit(A, Vector2i(3, 1), {"attack": 10, "max_hp": 100})
	var foe := Fixture.unit(E, Vector2i(3, 1), {"max_hp": 500})
	var battle := Battle.new([hero, foe] as Array[BattleUnit])
	var rec := PerformanceRecorder.new(battle)
	hero.hp = 65
	# 굶주린 광란처럼 때린 뒤 회복해도 쓴 순간의 값이 남는다
	var heal := HealEffect.new()
	heal.use_flat = true
	heal.flat = 30
	heal.target = 1
	var card := CardData.new()
	card.attack_type = "melee"
	card.sp = 0
	card.effects.assign([heal])
	hero.hand.append(card)
	assert_true(battle.play_card(hero, card))
	assert_gt(hero.hp, 65, "회복이 실제로 일어나야 의미 있는 테스트")
	var step: PerformanceStep = rec.take_steps().filter(func(s): return s.kind == PerformanceStep.Kind.CARD)[0]
	assert_almost_eq(step.missing_hp, 0.35, 0.0001)


func test_hits_once_when_spears_land():
	var p: CardPerformance = autofree(load(SCENE).instantiate())
	var a := _anim(p)
	var land: float = (p.get_node("BloodSpears") as BloodSpears).hit_time
	assert_eq(_calls(a, &"hit").size(), 1)
	assert_eq(_calls(a, &"show_results").size(), 1)
	assert_almost_eq(float(_calls(a, &"hit")[0]), land, 0.001)
	assert_almost_eq(float(_calls(a, &"show_results")[0]), land, 0.001)
	assert_lte(a.length, 1.45, "자주 쓰는 공격이라 짧게")


func test_every_spear_is_solid_before_launch_and_lands_together():
	var s: BloodSpears = autofree(load("res://Scenes/performances/blood_spears.tscn").instantiate())
	for n in [1, 4, 10]:
		for i in n:
			assert_lt(s.born_at(i, n) + s.harden_time, s.launch_time)
			for to in [Vector2(130, 0), Vector2(900, 60)]:
				# 적이 가깝든 멀든 같은 시각에, 몸 가운데에, 일직선으로 날아와 박힌다
				var pose := s.spear_pose(i, n, s.hit_time, to)
				var tip := Vector2(pose.x, pose.y) + Vector2.from_angle(deg_to_rad(pose.z)) * (BloodSpears.TIP - BloodSpears.BURIED)
				assert_almost_eq(tip.distance_to(s.landing(i, n, to)), 0.0, 0.01)
				assert_lt(absf(s.landing(i, n, to).y - to.y), 20.0)
				# 쏜 순간부터 박힐 때까지 각도가 그대로고 길에서 벗어나지 않는다
				var start := s.spear_pose(i, n, s.launch_time, to)
				var mid := s.spear_pose(i, n, lerpf(s.launch_time, s.hit_time, 0.6), to)
				var line := Vector2.from_angle(deg_to_rad(pose.z))
				assert_almost_eq(start.z, pose.z, 0.01)
				assert_almost_eq((Vector2(mid.x, mid.y) - Vector2(start.x, start.y)).cross(line), 0.0, 0.05, "일직선")
				assert_between(pose.z, 0.0, BloodSpears.ANGLES[-1], "그려 둔 각도 안")
				assert_lt(absf(s.landing(i, n, to).x - to.x), 24.0, "적 한가운데로 모인다")


func test_spears_reach_a_far_target():
	var p: CardPerformance = add_child_autofree(load(SCENE).instantiate())
	var u: UnitData = load("res://entities/units/hongyeon/hongyeon.tres")
	p.missing_hp = 0.95
	p.set_stage(Vector2.ZERO, Vector2(900, 100))
	p.play(u.battle_frames, u.battle_emission_frames)
	for i in 10:
		p._process(0.05)
	var s: BloodSpears = p.get_node("BloodSpears")
	assert_eq(s.count(), 10)
	var aim: Vector2 = s.to_global(s.aim_point())
	assert_almost_eq(aim.x, 900.0, 60.0)
	assert_lt((p.get_node("Actor") as Node2D).position.length(), 10.0, "홍연은 제자리")


func test_all_frenzy_cards_use_it():
	var card: CardData = load("res://cards/data/홍연/광란.tres")
	assert_eq(card.upgrades.size(), 3)
	for c in [card] + card.upgrades:
		assert_eq(c.performance.resource_path if c.performance else "", SCENE, c.loc_name())
