extends GutTest
# 홍연 덧난 상처 연출 (2026-12-27): wound 동작 — 표식처럼 뒤로 돌아 손을 펴 뻗고(0.24초) 멈춤 → 0.54초 움켜쥐는 장에
# 피(파티클)·hit·결과, 그 전 멈춤에 X자 흉터가 달아오름 → 0.60초 당김 → 1.17초 idle. 제자리에서 하고, 대상은 밀려나지 않는다.

const SCENE := "res://Scenes/performances/hongyeon/hongyeon_wound.tscn"
const CARD := "res://cards/data/홍연/덧난 상처.tres"
const STARTS := [0.0, 0.10, 0.17, 0.24, 0.31, 0.54, 0.60, 0.67, 1.17]


func _method_times(anim: Animation, path: String) -> Dictionary:
	var times := {}
	for i in anim.get_track_count():
		if anim.track_get_type(i) == Animation.TYPE_METHOD and String(anim.track_get_path(i)) == path:
			for k in anim.track_get_key_count(i):
				times[anim.method_track_get_name(i, k)] = anim.track_get_key_time(i, k)
	return times


func test_actor_plays_wound_then_idle():
	var p: CardPerformance = load(SCENE).instantiate()
	var anim: Animation = p.get_node("AnimationPlayer").get_animation(&"perform")
	var t := anim.find_track(^"Actor:animation", Animation.TYPE_VALUE)
	assert_eq(anim.value_track_interpolate(t, 0.0), &"wound")
	assert_eq(anim.value_track_interpolate(t, 1.16), &"wound")
	assert_eq(anim.value_track_interpolate(t, 1.17), &"idle")
	var f := anim.find_track(^"Actor:frame", Animation.TYPE_VALUE)
	for i in 8:
		assert_eq(anim.value_track_interpolate(f, STARTS[i] + 0.001), i, "%d번 장" % i)
	assert_eq(anim.value_track_interpolate(f, 0.53), 4, "움켜쥐기 전 멈춤")
	assert_eq(anim.value_track_interpolate(f, 1.17), 0, "idle 첫 장")
	assert_eq(anim.find_track(^"Actor:position", Animation.TYPE_VALUE), -1, "제자리")
	p.free()


func test_clench_opens_wound():
	var p: CardPerformance = load(SCENE).instantiate()
	var anim: Animation = p.get_node("AnimationPlayer").get_animation(&"perform")
	# X자 흉터 (그림): 멈춤이 시작될 때부터 달아올라, 7번 장이 움켜쥐는 순간과 맞는다
	var scar := p.get_node_or_null("ScarBurst") as SmokePuff
	assert_not_null(scar, "루트 직계 자식")
	if scar:
		assert_eq(scar.position, p.get_node("Target").position, "대상 발밑")
		assert_eq(scar.scale, Vector2(1.4, 1.4))
		var start: float = _method_times(anim, "ScarBurst").get(&"puff", -1.0)
		assert_almost_eq(start + 7.0 / scar.sprite_frames.get_animation_speed(scar.animation), 0.54, 0.01)
	# 피 (파티클): 움켜쥐는 순간, 흉터 가운데에서
	var blood := p.get_node_or_null("BloodBurst") as BloodBurst
	assert_not_null(blood, "루트 직계 자식")
	if blood:
		assert_almost_eq(blood.position, p.get_node("Target").position + Vector2(0, -80), Vector2(2, 2))
	assert_almost_eq(_method_times(anim, "BloodBurst").get(&"puff", -1.0), 0.54, 0.001)
	assert_null(p.get_node_or_null("ClawHit"), "할퀴기 이펙트는 안 씀")
	# 주먹 (그림): 붉은 기운이 빨려 들다가 4번 장(섬광)이 쥐는 순간과 맞는다. 자리 = 쥔 주먹
	var fist := p.get_node_or_null("FistClench") as SmokePuff
	assert_not_null(fist, "루트 직계 자식")
	if fist:
		assert_almost_eq(fist.position, Vector2(51, -93), Vector2(3, 3))
		var at: float = _method_times(anim, "FistClench").get(&"puff", -1.0)
		assert_almost_eq(at + 4.0 / fist.sprite_frames.get_animation_speed(fist.animation), 0.54, 0.01)
	# 반짝임: 터지는 순간 X자와 주먹에 하나씩, 그림의 밝은 픽셀은 HDR
	for d in [["ScarGlint", "BloodBurst"], ["FistGlint", "FistClench"]]:
		var glint := p.get_node_or_null(d[0]) as BloodBurst
		assert_not_null(glint, d[0])
		if glint:
			assert_almost_eq(glint.position, p.get_node(d[1]).position, Vector2(3, 3))
			assert_almost_eq(_method_times(anim, d[0]).get(&"puff", -1.0), 0.54, 0.001)
	for nm in ["ScarBurst", "FistClench"]:
		var mat := p.get_node(nm).material as ShaderMaterial
		assert_gt(float(mat.get_shader_parameter(&"boost")), 1.0, nm)
	assert_true(p.no_hit_effect, "흰 고리·불똥이 X자를 가리지 않게")
	var root := _method_times(anim, ".")
	assert_almost_eq(root.get(&"hit", -1.0), 0.54, 0.001)
	assert_almost_eq(root.get(&"show_results", -1.0), 0.54, 0.001)
	assert_eq(p.knockback, 0.0, "손이 닿지 않으므로 안 밀림")
	assert_null(p.get_node_or_null("MarkEffect"), "표식 이펙트는 없음")
	p.free()


# 뒤돈 자세의 눈 자리는 표식과 같다. 멈춤이 시작될 때 번쩍
func test_eye_glare_in_hold():
	var p: CardPerformance = load(SCENE).instantiate()
	var g := p.get_node_or_null("EyeGlare") as EyeGlare
	assert_not_null(g)
	if g:
		assert_almost_eq(g.position, Vector2(18, -124), Vector2(2, 2))
	var anim: Animation = p.get_node("AnimationPlayer").get_animation(&"perform")
	assert_almost_eq(_method_times(anim, "EyeGlare").get(&"puff", -1.0), 0.31, 0.001)
	p.free()


func test_card_and_upgrades_use_wound_performance():
	var card: CardData = load(CARD)
	assert_eq(card.upgrades.size(), 3)
	for c in [card] + Array(card.upgrades):
		assert_not_null(c.performance)
		if c.performance:
			assert_eq(c.performance.resource_path, SCENE)


## 그림이 스스로 넘어가는 시간과 frame 키가 어긋나면 멈춘 장이 중간에 넘어가 버린다
func test_frames_hold_while_playing():
	var hong: UnitData = load("res://entities/units/hongyeon/hongyeon.tres")
	var p: CardPerformance = add_child_autofree(load(SCENE).instantiate())
	p.play(hong.battle_frames, hong.battle_emission_frames)
	p.set_process(false)
	var actor: AnimatedSprite2D = p.get_node("Actor")
	actor.set_process_internal(false)
	var now := 0.0
	for i in 8:
		assert_almost_eq(hong.battle_frames.get_frame_duration(&"wound", i) / 10.0, STARTS[i + 1] - STARTS[i], 0.001, "%d번 장 길이" % i)
		p._sync(STARTS[i] + 0.005 - now)
		now = STARTS[i] + 0.005
		assert_eq(actor.animation, &"wound")
		assert_eq(actor.frame, i, "%.3f초" % now)
