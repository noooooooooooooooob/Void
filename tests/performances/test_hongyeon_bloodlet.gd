extends GutTest
# 홍연 사혈 연출 (2026-12-28): 제자리에서 심장을 움켜쥠. 결과는 움켜쥐는 순간 한 번, 대상(수혈의 아군)은 반응하지 않는다

const SCENE := "res://Scenes/performances/hongyeon/hongyeon_bloodlet.tscn"
const GRIP := 0.22


func _anim() -> Animation:
	var p: CardPerformance = autofree(load(SCENE).instantiate())
	return p.get_node("AnimationPlayer").get_animation(&"perform")


func _calls(a: Animation) -> Array:
	var out := []
	for t in a.get_track_count():
		if a.track_get_type(t) == Animation.TYPE_METHOD:
			for k in a.track_get_key_count(t):
				out.append([str(a.track_get_path(t)), a.method_track_get_name(t, k), a.track_get_key_time(t, k)])
	return out


func test_results_once_at_grip_and_no_hit():
	var calls := _calls(_anim())
	var results := calls.filter(func(c): return c[1] == &"show_results")
	assert_eq(results.size(), 1)
	assert_almost_eq(float(results[0][2]), GRIP, 0.001)
	assert_eq(calls.filter(func(c): return c[1] == &"hit").size(), 0, "hit 를 쓰면 수혈을 받는 아군이 움찔한다")


func test_grip_frame_starts_with_results():
	var a := _anim()
	var t := a.find_track(^"Actor:frame", Animation.TYPE_VALUE)
	assert_eq(a.value_track_interpolate(t, GRIP + 0.001), 3)


func test_stays_in_place_and_returns_to_normal():
	var a := _anim()
	var pos := a.find_track(^"Actor:position", Animation.TYPE_VALUE)
	for k in a.track_get_key_count(pos):
		assert_lt((a.track_get_key_value(pos, k) as Vector2).length(), 10.0)
	assert_eq(a.value_track_interpolate(pos, a.length), Vector2.ZERO)
	var tint := a.find_track(^"Actor:modulate", Animation.TYPE_VALUE)
	assert_eq(a.value_track_interpolate(tint, a.length), Color.WHITE)
	assert_lte(a.length, 1.1, "자주 쓰는 카드라 짧게")


func test_far_target_does_not_move_hongyeon():
	var p: CardPerformance = add_child_autofree(load(SCENE).instantiate())
	var u: UnitData = load("res://entities/units/hongyeon/hongyeon.tres")
	p.set_stage(Vector2.ZERO, Vector2(-900, 120))
	p.play(u.battle_frames, u.battle_emission_frames)
	for i in 20:
		p._process(0.05)
		assert_lt((p.get_node("Actor") as Node2D).position.length(), 10.0)
