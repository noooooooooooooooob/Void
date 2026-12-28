extends GutTest
# 홍연 각성 연출 (2026-12-28, 광기의 문턱): 제자리에서 핏줄기가 휘어 모이다 0.40초에 터짐. 동작 그림 없이 이펙트만

const SCENE := "res://Scenes/performances/hongyeon/hongyeon_awaken.tscn"
const BURST := 0.4


func _anim(p: CardPerformance) -> Animation:
	return p.get_node("AnimationPlayer").get_animation(&"perform")


func _calls(a: Animation) -> Dictionary:
	var out := {}
	for t in a.get_track_count():
		if a.track_get_type(t) == Animation.TYPE_METHOD:
			for k in a.track_get_key_count(t):
				out["%s:%s" % [a.track_get_path(t), a.method_track_get_name(t, k)]] = a.track_get_key_time(t, k)
	return out


func test_results_and_impact_at_burst_without_hit():
	var p: CardPerformance = autofree(load(SCENE).instantiate())
	var c := _calls(_anim(p))
	assert_almost_eq(float(c.get(".:show_results", -1.0)), BURST, 0.001)
	assert_almost_eq(float(c.get(".:impact", -1.0)), BURST, 0.05)
	assert_false(c.has(".:hit"), "자신에게 쓰는 카드라 맞는 반응이 없다")


func test_effect_frames_cover_whole_sheet_and_wrap_actor():
	var p: CardPerformance = autofree(load(SCENE).instantiate())
	var a := _anim(p)
	assert_lt(p.get_node("Back").get_index(), p.get_node("Actor").get_index())
	assert_gt(p.get_node("Front").get_index(), p.get_node("Actor").get_index())
	for n in ["Back", "Front"]:
		var s := p.get_node(n) as Sprite2D
		assert_eq(s.scale, Vector2(2.8, 2.8), "캐릭터와 같은 픽셀 크기")
		var t := a.find_track(NodePath(n + ":frame"), Animation.TYPE_VALUE)
		assert_eq(a.value_track_interpolate(t, 0.0), 0)
		assert_eq(a.value_track_interpolate(t, BURST + 0.001), 12, "터지는 첫 장")
		assert_eq(a.value_track_interpolate(t, a.length), 43)


func test_stays_in_place_and_returns_to_normal():
	var p: CardPerformance = autofree(load(SCENE).instantiate())
	var a := _anim(p)
	var pos := a.find_track(^"Actor:position", Animation.TYPE_VALUE)
	for k in a.track_get_key_count(pos):
		assert_lt((a.track_get_key_value(pos, k) as Vector2).length(), 10.0)
	assert_eq(a.value_track_interpolate(pos, a.length), Vector2.ZERO)
	var dim := a.find_track(^"Dim:modulate", Animation.TYPE_VALUE)
	assert_eq((a.value_track_interpolate(dim, a.length) as Color).a, 0.0, "어두워진 배경이 돌아온다")


# 터질 때 이펙트의 붉은 빛이 홍연 몸에 비쳤다가 불꽃과 함께 사라진다 (사용자 요청)
func test_red_light_follows_actor_and_fades():
	var p: CardPerformance = add_child_autofree(load(SCENE).instantiate())
	var u: UnitData = load("res://entities/units/hongyeon/hongyeon.tres")
	p.play(u.battle_frames, u.battle_emission_frames)
	var red := p.get_node("Actor/RedLight") as EmissionOverlay
	assert_lt(red.get_index(), p.get_node("Actor/Emission").get_index(), "눈빛은 붉은 빛보다 위에")
	p.get_node("Actor").frame = 2
	assert_eq([red.animation, red.frame], [&"idle", 2])
	var a := _anim(p)
	var t := a.find_track(^"Actor/RedLight:modulate", Animation.TYPE_VALUE)
	assert_eq((a.value_track_interpolate(t, 0.0) as Color).a, 0.0)
	assert_gt((a.value_track_interpolate(t, BURST + 0.1) as Color).a, 0.8)
	assert_eq((a.value_track_interpolate(t, a.length) as Color).a, 0.0)
	# 불꽃이 꺼진(1.3초) 뒤에도 남아 천천히 식는다: 한 번에 뚝 꺼지지 않는다
	assert_gt((a.value_track_interpolate(t, 1.3) as Color).a, 0.4)
	var before := (a.value_track_interpolate(t, 1.0) as Color).a
	for i in range(1, 12):
		var now := (a.value_track_interpolate(t, 1.0 + i * 0.1) as Color).a
		assert_between(before - now, 0.0, 0.12, "%.1f초" % (1.0 + i * 0.1))
		before = now


func test_finishes():
	var p: CardPerformance = add_child_autofree(load(SCENE).instantiate())
	var u: UnitData = load("res://entities/units/hongyeon/hongyeon.tres")
	p.play(u.battle_frames, u.battle_emission_frames)
	assert_true(await wait_for_signal(p.done, 2.5))


# 모여드는 이펙트는 모두 꼬리가 가는 줄기 그림을 쓴다 (사용자 결정)
func test_blood_seep_is_stream_sheet():
	var s: SmokePuff = autofree(load("res://Scenes/performances/blood_seep.tscn").instantiate())
	assert_eq(s.sprite_frames.get_frame_count(&"default"), 15)
	assert_false(s.sprite_frames.get_animation_loop(&"default"))


func test_heal_stream_tapers_from_head_to_tail():
	assert_gt(HealOrbs.width_at(0.0), HealOrbs.width_at(0.5))
	assert_eq(HealOrbs.width_at(1.0), 1)


# 광폭일 때만 쓰는 카드도 연출 미리보기(F6)에서는 바로 볼 수 있다
func test_preview_plays_conditional_card():
	var p: PerformancePreview = load("res://Scenes/performances/performance_preview.tscn").instantiate()
	p.card = load("res://cards/data/홍연/광기의 문턱.tres")
	p.autoplay = false
	add_child_autofree(p)
	p.play_once()
	await wait_process_frames(3)
	var perf: CardPerformance = p.get_node("BattleScreen").get_node("%PerformanceQueue").current_performance()
	assert_not_null(perf)
	if perf:
		assert_eq(perf.scene_file_path, SCENE)
	assert_eq(p.card.conditions.size(), 1, "원본 카드는 그대로")
