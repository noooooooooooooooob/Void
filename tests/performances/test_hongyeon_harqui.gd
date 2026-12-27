extends GutTest
# 홍연 할퀴기 연출 (2026-12-13): harqui 동작 — 준비 3장은 제자리, 웅크린 3번째 장에서 잠깐 멈춤(0.18~0.44초),
# 낮게 쓰는 장(0.44초)에 대상 앞으로 순간이동 + 대상 발밑 할퀴기 적중 이펙트(claw_hit), 위로 찢는 장(0.49초)에 타격·결과 → 1.05초에 돌아와 idle.

const SCENE := "res://Scenes/performances/hongyeon/hongyeon_harqui.tscn"
const CARD := "res://cards/data/홍연/할퀴기.tres"


func _method_times(anim: Animation, path: String) -> Dictionary:
	var times := {}
	for i in anim.get_track_count():
		if anim.track_get_type(i) == Animation.TYPE_METHOD and String(anim.track_get_path(i)) == path:
			for k in anim.track_get_key_count(i):
				times[anim.method_track_get_name(i, k)] = anim.track_get_key_time(i, k)
	return times


func test_actor_plays_harqui_then_idle():
	var p: CardPerformance = load(SCENE).instantiate()
	var anim: Animation = p.get_node("AnimationPlayer").get_animation(&"perform")
	var t := anim.find_track(^"Actor:animation", Animation.TYPE_VALUE)
	assert_ne(t, -1)
	if t != -1:
		assert_eq(anim.value_track_interpolate(t, 0.0), &"harqui")
		assert_eq(anim.value_track_interpolate(t, 1.04), &"harqui")
		assert_eq(anim.value_track_interpolate(t, 1.05), &"idle")
	# 에디터·연출 화면 독에선 Actor 가 스스로 재생되지 않으므로 장마다 frame 키 (공격 연출과 같은 방식)
	var f := anim.find_track(^"Actor:frame", Animation.TYPE_VALUE)
	assert_ne(f, -1)
	if f != -1:
		var starts := [0.0, 0.09, 0.18, 0.44, 0.49, 0.54, 0.60]
		for i in starts.size():
			assert_eq(anim.value_track_interpolate(f, starts[i] + 0.001), i, "%.2f초 = %d번 장" % [starts[i], i])
		assert_eq(anim.value_track_interpolate(f, 0.43), 2, "공격 전 멈춤: 웅크린 장 유지")
		assert_eq(anim.value_track_interpolate(f, 1.05), 0, "idle 첫 장")
	p.free()


func test_teleport_on_sweep_frame_and_back():
	var p: CardPerformance = load(SCENE).instantiate()
	var anim: Animation = p.get_node("AnimationPlayer").get_animation(&"perform")
	var t := anim.find_track(^"Actor:position", Animation.TYPE_VALUE)
	assert_ne(t, -1)
	if t != -1:
		assert_eq(anim.value_track_interpolate(t, 0.43), Vector2.ZERO, "준비 동작·멈춤은 제자리")
		assert_eq(anim.value_track_interpolate(t, 0.44), Vector2(180, 0), "낮게 쓰는 장에 대상 앞")
		assert_eq(anim.value_track_interpolate(t, 1.05), Vector2.ZERO, "돌아옴")
	p.free()


func test_claw_hit_at_target_before_hit():
	var p: CardPerformance = load(SCENE).instantiate()
	var fx := p.get_node_or_null("ClawHit") as SmokePuff
	assert_not_null(fx, "루트 직계 자식 (대상 자리에 맞춰 옮겨짐)")
	if fx:
		# 자리는 사용자가 에디터에서 정함 (대상에서 오른쪽 128, 위로 30). Target 자식이면 미리보기로 숨겨지므로 루트 직계
		assert_eq(fx.get_parent(), p, "Target 아래면 숨겨짐")
		assert_eq(fx.position, p.get_node("Target").position + Vector2(128, -30))
		assert_eq(fx.scale, Vector2(1.4, 1.4), "행위자와 같은 픽셀 크기")
	var anim: Animation = p.get_node("AnimationPlayer").get_animation(&"perform")
	assert_almost_eq(_method_times(anim, "ClawHit").get(&"puff", -1.0), 0.44, 0.001)
	var root := _method_times(anim, ".")
	assert_almost_eq(root.get(&"hit", -1.0), 0.49, 0.001)
	assert_almost_eq(root.get(&"show_results", -1.0), 0.49, 0.001)
	p.free()


func test_claw_card_and_upgrades_use_harqui_performance():
	var card: CardData = load(CARD)
	assert_eq(card.performance.resource_path, SCENE)
	assert_eq(card.upgrades.size(), 3)
	for u in card.upgrades:
		assert_not_null(u.performance, "강화 카드도 할퀴기 연출")
		if u.performance:
			assert_eq(u.performance.resource_path, SCENE)


# 눈빛 (2026-12-13): 공격 바로 전 — 웅크린 3번째 장(0.18초, 멈춤 시작)에 앞쪽 눈 자리, 멈춘 동안 번쩍
func test_eye_glare_before_attack():
	var p: CardPerformance = load(SCENE).instantiate()
	var g := p.get_node_or_null("EyeGlare") as EyeGlare
	assert_not_null(g, "루트 직계 자식")
	if g:
		# 웅크린 장 앞쪽 눈 = 128 캔버스 (67, 78) → (67 − 64, 78 − 128) × 1.4 (2026-12-26 새 그림)
		assert_almost_eq(g.position, Vector2(4, -70), Vector2(2, 2))
	var anim: Animation = p.get_node("AnimationPlayer").get_animation(&"perform")
	assert_almost_eq(_method_times(anim, "EyeGlare").get(&"puff", -1.0), 0.18, 0.001)
	p.free()


## 그림이 스스로 넘어가는 시간과 frame 키가 어긋나면 멈춘 장이 중간에 넘어가 버린다
func test_frames_hold_while_playing():
	var hong: UnitData = load("res://entities/units/hongyeon/hongyeon.tres")
	var p: CardPerformance = add_child_autofree(load(SCENE).instantiate())
	p.play(hong.battle_frames, hong.battle_emission_frames)
	p.set_process(false)
	var actor: AnimatedSprite2D = p.get_node("Actor")
	actor.set_process_internal(false)
	var starts := [0.0, 0.09, 0.18, 0.44, 0.49, 0.54, 0.60, 1.05]
	for i in 7:
		assert_almost_eq(hong.battle_frames.get_frame_duration(&"harqui", i) / 10.0, starts[i + 1] - starts[i], 0.001, "%d번 장 길이" % i)
	var now := 0.0
	for i in 7:
		p._sync(starts[i] + 0.005 - now)
		now = starts[i] + 0.005
		assert_eq(actor.animation, &"harqui")
		assert_eq(actor.frame, i, "%.3f초" % now)
