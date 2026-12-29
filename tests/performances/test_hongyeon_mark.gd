extends GutTest
# 홍연 표식 연출 (2026-12-11): mark 동작 재생 → 손가락을 다 뻗는 8번 장(0.51초)에 표식·결과 → 끝나기 직전 idle.

const SCENE := "res://Scenes/performances/hongyeon/hongyeon_mark.tscn"

func test_timeline_mark_then_puff_at_point():
	var p: CardPerformance = load(SCENE).instantiate()
	var anim: Animation = p.get_node("AnimationPlayer").get_animation(&"perform")
	var t := anim.find_track(^"Actor:animation", Animation.TYPE_VALUE)
	assert_ne(t, -1)
	if t != -1:
		assert_eq(anim.value_track_interpolate(t, 0.0), &"mark")
		assert_eq(anim.value_track_interpolate(t, 1.35), &"mark")
		assert_eq(anim.value_track_interpolate(t, 1.36), &"idle")
	var times := {}
	for i in anim.get_track_count():
		# 눈빛(EyeGlare)도 puff 키를 쓰므로 표식(MarkEffect)·결과(.) 트랙만
		if anim.track_get_type(i) == Animation.TYPE_METHOD and String(anim.track_get_path(i)) != "EyeGlare":
			for k in anim.track_get_key_count(i):
				times[anim.method_track_get_name(i, k)] = anim.track_get_key_time(i, k)
	assert_almost_eq(times.get(&"puff", -1.0), 0.51, 0.001)
	assert_almost_eq(times.get(&"show_results", -1.0), 0.51, 0.001)
	# 표식 효과가 끝까지 돌도록 puff 뒤 0.95초 (예전 0.15 → 1.1 과 같은 여유)
	assert_almost_eq(anim.length, 1.46, 0.001)
	assert_eq(p.get_node("Actor").animation, &"mark")
	p.free()

# 눈빛 번쩍 (2026-12-11, 설계 2026-12-11-eye-glare-design.md): 가리키기 시작(6번째 장, 0.45초)에 눈 자리에서
func test_eye_glare_at_eye_before_mark():
	var p: CardPerformance = load(SCENE).instantiate()
	var g := p.get_node_or_null("EyeGlare") as EyeGlare
	assert_not_null(g, "루트 직계 자식")
	if g:
		assert_almost_eq(g.position, Vector2(18, -124), Vector2(2, 2))
	var anim: Animation = p.get_node("AnimationPlayer").get_animation(&"perform")
	var found := -1.0
	for i in anim.get_track_count():
		if anim.track_get_type(i) == Animation.TYPE_METHOD and String(anim.track_get_path(i)) == "EyeGlare":
			for k in anim.track_get_key_count(i):
				if anim.method_track_get_name(i, k) == &"puff":
					found = anim.track_get_key_time(i, k)
	assert_almost_eq(found, 0.45, 0.001)
	p.free()
