extends GutTest
# 홍연 덧난 상처 연출 (2026-12-27): wound 동작 — 표식처럼 뒤로 돌아 손을 펴 뻗고(0.24초) 멈춤 → 0.54초 움켜쥐는 장에
# 할퀸 상처 이펙트(claw_hit)·hit·결과 → 0.60초 당김 → 1.17초 idle. 제자리에서 하고, 대상은 밀려나지 않는다.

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
	var fx := p.get_node_or_null("ClawHit") as SmokePuff
	assert_not_null(fx, "루트 직계 자식")
	if fx:
		# 할퀴기와 달리 좌우를 뒤집어 대상 가운데에 — 피가 홍연 쪽으로 끌려 나오는 모양
		assert_eq(fx.position, p.get_node("Target").position + Vector2(0, -30))
		assert_true(fx.flip_h)
		assert_eq(fx.scale, Vector2(1.4, 1.4))
	assert_almost_eq(_method_times(anim, "ClawHit").get(&"puff", -1.0), 0.54, 0.001)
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
