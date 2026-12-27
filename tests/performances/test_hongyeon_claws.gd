extends GutTest
# 본능의 발톱 연타 연출 (2026-12-28): 네발로 웅크려 달려듦 → 오른손·왼손 번갈아 (횟수 − 1)번 → 뛰어올라 양손 내리찢기.
# 발톱 자국은 타격마다 쌓이고 마무리에 한꺼번에 터진다. 결과(HP)는 마무리에 한 번만.

const SCENE := "res://Scenes/performances/hongyeon/hongyeon_claws.tscn"


func _anim(p: Node, clip: StringName) -> Animation:
	return p.get_node("AnimationPlayer").get_animation(clip)


func _keys(a: Animation, path: String) -> Array:
	var out := []
	for i in a.get_track_count():
		if a.track_get_type(i) == Animation.TYPE_METHOD and String(a.track_get_path(i)) == path:
			for k in a.track_get_key_count(i):
				out.append([snappedf(a.track_get_key_time(i, k), 0.001), String(a.method_track_get_name(i, k))])
	out.sort()
	return out


func _frames(a: Animation) -> Array:
	var t := a.find_track(^"Actor:frame", Animation.TYPE_VALUE)
	return range(a.track_get_key_count(t)).map(func(k): return a.track_get_key_value(t, k))


func test_clips_use_their_frames():
	var p: CardPerformance = load(SCENE).instantiate()
	assert_true(p.is_combo())
	assert_eq(_frames(_anim(p, &"combo_start")), [0, 1, 2, 3])
	assert_eq(_frames(_anim(p, &"combo_1")), [4, 5, 6])
	assert_eq(_frames(_anim(p, &"combo_2")), [7, 8, 9])
	assert_eq(_frames(_anim(p, &"combo_finish")), [10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 1, 0, 0])
	p.free()


func test_each_clip_hits_once_and_only_finish_shows_results():
	var p: CardPerformance = load(SCENE).instantiate()
	assert_eq(_keys(_anim(p, &"combo_start"), "."), [])
	assert_eq(_keys(_anim(p, &"combo_1"), "."), [[0.054, "hit"]])
	assert_eq(_keys(_anim(p, &"combo_2"), "."), [[0.054, "hit"]])
	assert_eq(_keys(_anim(p, &"combo_finish"), "."), [[0.27, "hit"], [0.27, "show_results"]])
	assert_true(p.no_hit_effect, "발톱 자국이 있으니 공통 흰 고리는 끈다")
	p.free()


func test_marks_pile_up_then_burst():
	var layer: Node2D = add_child_autofree(Node2D.new())
	var p: CardPerformance = load(SCENE).instantiate()
	layer.add_child(p)
	var seen := []
	p.hit_reached.connect(func(): seen.append(p.hit_index))
	p.play(null, null, 5)
	var marks := func(): return layer.get_children().filter(func(c): return c is ClawMark)
	await wait_until(func(): return p.hit_index == 3, 3.0)
	await wait_process_frames(2)
	assert_eq(marks.call().size(), 4, "가운데 4번이 모두 남아 있다")
	assert_true(marks.call().all(func(m): return m.animation == &"mark"))
	await wait_until(func(): return p.is_last_hit() and p.hit_index == 4, 3.0)
	await wait_process_frames(2)
	assert_true(marks.call().all(func(m): return m.animation == &"burst"), "마무리에 다 터진다")
	await wait_until(func(): return marks.call().is_empty(), 2.0)
	assert_eq(marks.call().size(), 0)
	assert_eq(seen, [0, 1, 2, 3, 4])


func test_marks_removed_if_performance_is_cut_short():
	var layer: Node2D = add_child_autofree(Node2D.new())
	var p: CardPerformance = load(SCENE).instantiate()
	layer.add_child(p)
	p.play(null, null, 5)
	await wait_until(func(): return p.hit_index == 1, 3.0)
	p.queue_free()
	await wait_process_frames(3)
	assert_eq(layer.get_children().filter(func(c): return c is ClawMark).size(), 0)


func test_actor_never_shows_a_wrong_frame():
	# 동작이 스스로 넘어가 다른 구간의 장이 섞이면 안 된다
	var unit: UnitData = load("res://entities/units/hongyeon/hongyeon.tres")
	var p: CardPerformance = add_child_autofree(load(SCENE).instantiate())
	var ap: AnimationPlayer = p.get_node("AnimationPlayer")
	var ok := {&"combo_start": [0, 1, 2, 3], &"combo_1": [4, 5, 6], &"combo_2": [7, 8, 9]}
	p.play(unit.battle_frames, unit.battle_emission_frames, 6)
	var over := [false]
	p.done.connect(func(): over[0] = true)
	var bad := []
	while not over[0]:
		await wait_process_frames(1)
		var a: AnimatedSprite2D = p.get_node("Actor")
		if ok.has(ap.current_animation) and not ok[ap.current_animation].has(a.frame):
			bad.append([ap.current_animation, a.frame])
	assert_eq(bad, [])
	assert_eq(p.get_node("Actor").animation, &"idle")
	assert_almost_eq(p.get_node("Actor").position, Vector2.ZERO, Vector2(0.1, 0.1))


func test_finish_rip_keeps_playing_through_hitstop():
	# hit 가 연출 속도를 0 으로 만든 뒤에 복제하면 자국도 멈춘 채 남는다 → hit 보다 먼저 띄워야 한다
	var layer: Node2D = add_child_autofree(Node2D.new())
	var p: CardPerformance = load(SCENE).instantiate()
	layer.add_child(p)
	p.hit_reached.connect(func(): p.set_paused(true))
	p.play(null, null, 1)
	await wait_until(func(): return p.hit_index == 0, 3.0)
	await wait_process_frames(2)
	var rip := layer.get_children().filter(func(c): return c is SmokePuff and c.sprite_frames.get_frame_count(&"default") == 10)
	assert_eq(rip.size(), 1)
	if rip.size() == 1:
		assert_eq(rip[0].speed_scale, 1.0)


func test_smear_and_eyes_glow():
	# 붉은 잔상·눈은 HDR 까지 올려 번짐이 있는 배경에서 퍼진다. 조명을 받지 않아야 밤에도 보인다
	var p: CardPerformance = load(SCENE).instantiate()
	var m := p.get_node("Actor/Emission").material as ShaderMaterial
	assert_not_null(m)
	if m:
		assert_true(m.shader.resource_path.ends_with("hdr_glow.gdshader"))
		assert_gt(m.get_shader_parameter("boost"), 1.0)
	p.free()
