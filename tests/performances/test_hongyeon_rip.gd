extends GutTest
# 홍연 흡혈 연출 (2026-12-27): rip 동작 — 0.36초 대상 앞에 순간이동해 손을 찔러 넣고(hit) → 0.56초 확 뽑으며 hit·결과·피.
# drain(흡혈·탐식)은 같은 동작 뒤, 제자리로 돌아오면 적에게서 빛나는 회복 알갱이가 날아 들어온다. rip(피 터뜨리기·들끓는 피)은 거기서 끝.

const RIP := "res://Scenes/performances/hongyeon/hongyeon_rip.tscn"
const DRAIN := "res://Scenes/performances/hongyeon/hongyeon_drain.tscn"
const CARD := "res://cards/data/홍연/흡혈.tres"
const STARTS := [0.0, 0.06, 0.36, 0.52, 0.56, 0.62, 1.04, 1.14, 1.28]


func _keys(p: Node, path: String) -> Array:
	var anim: Animation = p.get_node("AnimationPlayer").get_animation(&"perform")
	var out := []
	for i in anim.get_track_count():
		if anim.track_get_type(i) == Animation.TYPE_METHOD and String(anim.track_get_path(i)) == path:
			for k in anim.track_get_key_count(i):
				out.append([snappedf(anim.track_get_key_time(i, k), 0.001), String(anim.method_track_get_name(i, k))])
	out.sort()
	return out


func test_actor_frames_and_position():
	for s in [RIP, DRAIN]:
		var p: CardPerformance = load(s).instantiate()
		var anim: Animation = p.get_node("AnimationPlayer").get_animation(&"perform")
		var t := anim.find_track(^"Actor:animation", Animation.TYPE_VALUE)
		assert_eq(anim.value_track_interpolate(t, 0.0), &"rip")
		assert_eq(anim.value_track_interpolate(t, 1.285), &"idle")
		var f := anim.find_track(^"Actor:frame", Animation.TYPE_VALUE)
		for i in 8:
			assert_eq(anim.value_track_interpolate(f, STARTS[i] + 0.001), i, "%d번 장" % i)
		var pos := anim.find_track(^"Actor:position", Animation.TYPE_VALUE)
		assert_eq(anim.value_track_interpolate(pos, 0.35), Vector2.ZERO)
		var near: Vector2 = anim.value_track_interpolate(pos, 0.361)
		assert_gt(near.x, 260.0 * 2.0 / 3.0, "대상 쪽 1/3 안이라야 먼 적에게도 붙는다 (PerformanceSpace)")
		assert_eq(anim.value_track_interpolate(pos, 1.05), Vector2.ZERO)
		p.free()


func test_stab_then_rip_keys():
	for s in [RIP, DRAIN]:
		var p: CardPerformance = load(s).instantiate()
		assert_eq(_keys(p, "."), [[0.37, "hit"], [0.56, "hit"], [0.56, "show_results"]])
		assert_eq(_keys(p, "StabBlood"), [[0.37, "puff"]])
		assert_eq(_keys(p, "RipBlood"), [[0.56, "puff"]])
		assert_eq(_keys(p, "RipGlint"), [[0.56, "puff"]])
		assert_eq(p.knockback, 0.0, "손이 박혀 있으니 밀려나지 않는다")
		assert_true(p.no_hit_effect)
		p.free()


func test_only_drain_heals_after_return():
	var d: CardPerformance = load(DRAIN).instantiate()
	assert_eq(_keys(d, "HealOrbs"), [[1.08, "puff"]], "제자리로 돌아온(1.04초) 뒤")
	assert_eq(_keys(d, "HealGlow"), [[1.52, "puff"]], "첫 알갱이가 닿을 때")
	var orbs := d.get_node("HealOrbs") as HealOrbs
	assert_almost_eq(1.08 + orbs.fly_time, 1.52, 0.02)
	assert_eq(orbs.get_node(orbs.source), d.get_node("HealSource"))
	assert_eq(d.get_node("HealSource").get_parent(), d, "루트 직계라야 실제 적 자리에 맞춰진다")
	d.free()
	var r: CardPerformance = load(RIP).instantiate()
	for n in ["HealOrbs", "HealGlow", "HealSource"]:
		assert_null(r.get_node_or_null(n))
	r.free()


func test_orbs_path_from_enemy_to_home():
	var from := Vector2(300, -10)
	assert_eq(HealOrbs.path_point(from, -80.0, 0.0), from)
	assert_almost_eq(HealOrbs.path_point(from, -80.0, 1.0), Vector2.ZERO, Vector2(0.01, 0.01))


func test_orbs_start_at_real_target_and_clean_up():
	# 멀리 있는 적(600px)에게서도 나온다
	var layer: Node2D = add_child_autofree(Node2D.new())
	var d: CardPerformance = load(DRAIN).instantiate()
	layer.add_child(d)
	d.set_stage(Vector2.ZERO, Vector2(600, 0))
	d.play(null)
	d.get_node("HealOrbs").puff()
	var copy: HealOrbs = null
	for c in layer.get_children():
		if c is HealOrbs:
			copy = c
	assert_not_null(copy)
	assert_almost_eq(copy.from_offset.x, 600.0, 1.0)
	assert_eq(copy._orbs.size(), copy.count)
	for i in 60:
		copy._process(1.0 / 60.0)
	assert_true(copy.is_queued_for_deletion(), "다 날아오면 스스로 지워짐")


func test_cards_use_rip_or_drain():
	var c: CardData = load(CARD)
	assert_eq(c.performance.resource_path, DRAIN, "흡혈")
	var want := {"탐식": DRAIN, "피 터뜨리기": RIP, "들끓는 피": RIP}
	assert_eq(c.upgrades.size(), 3)
	for u in c.upgrades:
		assert_eq(u.performance.resource_path, want[u.name_loc["ko"]], u.name_loc["ko"])


func test_finishes():
	for s in [RIP, DRAIN]:
		var p: CardPerformance = add_child_autofree(load(s).instantiate())
		var unit: UnitData = load("res://entities/units/hongyeon/hongyeon.tres")
		p.play(unit.battle_frames, unit.battle_emission_frames)
		assert_true(await wait_for_signal(p.done, 2.5), s)
