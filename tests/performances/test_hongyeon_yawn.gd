extends GutTest
# 홍연 하품 연출 (2026-12-27): yawn 동작 — 하품하며 이불을 두르고(0.30초 결과) → 0.86초 풀썩 엎드려(먼지) 자다가 → 콧방울이 터져 벌떡 → 2.12초 idle.
# 하품과 강화 3종이 같이 쓴다. 제자리 연출이고 때리지 않는다 (hit 없음).

const SCENE := "res://Scenes/performances/hongyeon/hongyeon_yawn.tscn"
const FRAMES := "res://entities/units/hongyeon/hongyeon_frames.tres"
const STARTS := [0.0, 0.11, 0.22, 0.30, 0.66, 0.79, 0.86, 0.99, 1.10, 1.23, 1.36, 1.49, 1.62, 1.75, 1.95, 2.04, 2.12]


func _keys(p: Node, path: String) -> Array:
	var anim: Animation = p.get_node("AnimationPlayer").get_animation(&"perform")
	var out := []
	for i in anim.get_track_count():
		if anim.track_get_type(i) == Animation.TYPE_METHOD and String(anim.track_get_path(i)) == path:
			for k in anim.track_get_key_count(i):
				out.append([snappedf(anim.track_get_key_time(i, k), 0.001), String(anim.method_track_get_name(i, k))])
	out.sort()
	return out


func test_frames_follow_art_timing():
	var p: CardPerformance = load(SCENE).instantiate()
	var anim: Animation = p.get_node("AnimationPlayer").get_animation(&"perform")
	var t := anim.find_track(^"Actor:animation", Animation.TYPE_VALUE)
	assert_eq(anim.value_track_interpolate(t, 0.0), &"yawn")
	assert_eq(anim.value_track_interpolate(t, 2.115), &"yawn")
	assert_eq(anim.value_track_interpolate(t, 2.125), &"idle")
	var f := anim.find_track(^"Actor:frame", Animation.TYPE_VALUE)
	var sf: SpriteFrames = load(FRAMES)
	for i in 16:
		assert_eq(anim.value_track_interpolate(f, STARTS[i] + 0.001), i, "%d번 장" % i)
		assert_almost_eq(sf.get_frame_duration(&"yawn", i) / 10.0, STARTS[i + 1] - STARTS[i], 0.001, "%d번 장 길이" % i)
	p.free()


func test_result_when_wrapped_and_dust_when_flopped():
	var p: CardPerformance = load(SCENE).instantiate()
	assert_eq(_keys(p, "."), [[0.3, "show_results"]], "이불을 두를 때 쉴드. 때리지 않으니 hit 은 없다")
	for n in ["SmokePuff", "SmokePuff2"]:
		assert_eq(_keys(p, n), [[0.86, "puff"]], n)
		var smoke := p.get_node(n) as SmokePuff
		assert_eq(smoke.get_parent(), p)
		assert_lt(smoke.position.x, 260.0 / 3.0, "행위자 쪽 1/3 안이라야 잠꼬대의 먼 아군에게 끌려가지 않는다 (PerformanceSpace)")
	p.free()


func test_stays_home_with_far_ally():
	# 잠꼬대: 대상이 다른 아군이어도 홍연과 먼지는 제자리
	var layer: Node2D = add_child_autofree(Node2D.new())
	var p: CardPerformance = load(SCENE).instantiate()
	layer.add_child(p)
	p.set_stage(Vector2.ZERO, Vector2(-300, 160))
	var at: Vector2 = p.get_node("SmokePuff2").position
	p.play(null)
	for i in 4:
		await wait_process_frames(1)
		assert_almost_eq(p.get_node("Actor").position, Vector2.ZERO, Vector2(0.1, 0.1))
		assert_almost_eq(p.get_node("SmokePuff2").position, at, Vector2(0.1, 0.1))


func test_finishes():
	var p: CardPerformance = add_child_autofree(load(SCENE).instantiate())
	var unit: UnitData = load("res://entities/units/hongyeon/hongyeon.tres")
	p.play(unit.battle_frames, unit.battle_emission_frames)
	assert_true(await wait_for_signal(p.done, 3.5))
