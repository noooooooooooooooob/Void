extends GutTest
# 홍연 날아차기 연출 (2026-12-26): flykick 동작 — 웅크린 4장은 제자리, 3번째 장에서 잠깐 멈춤(0.12~0.34초),
# 뜬 첫 장(0.38초)에 대상 앞으로 순간이동 → 차는 장(0.43초)에 타격·결과 → 0.63초에 바로 제자리로 돌아와 착지 3장 → 1.00초 idle.
# 덮치기와 강화 3종이 쓴다. 뜬 높이는 그림 안에 있어서 Actor 의 세로 위치는 늘 0.

const SCENE := "res://Scenes/performances/hongyeon/hongyeon_flykick.tscn"
const CARD := "res://cards/data/홍연/덮치기.tres"
## 연출이 쓰는 장의 시작 시각과 장 번호 (그림은 11장이고, 차는 장 뒤 공중 2장 6·7번은 안 쓴다)
const STARTS := [0.0, 0.06, 0.12, 0.34, 0.38, 0.43, 0.63, 0.69, 0.75]
const FRAMES := [0, 1, 2, 3, 4, 5, 8, 9, 10]
## 차는 장에서 제자리로 돌아오는 시각
const BACK := 0.63
## 착지를 마치고 idle 로 바뀌는 시각
const IDLE := 1.0


func _anim(p: CardPerformance) -> Animation:
	return p.get_node("AnimationPlayer").get_animation(&"perform")


func _method_times(anim: Animation, path: String) -> Dictionary:
	var times := {}
	for i in anim.get_track_count():
		if anim.track_get_type(i) == Animation.TYPE_METHOD and String(anim.track_get_path(i)) == path:
			for k in anim.track_get_key_count(i):
				times[anim.method_track_get_name(i, k)] = anim.track_get_key_time(i, k)
	return times


func test_actor_plays_flykick_then_idle():
	var p: CardPerformance = autofree(load(SCENE).instantiate())
	var anim := _anim(p)
	var t := anim.find_track(^"Actor:animation", Animation.TYPE_VALUE)
	assert_eq(anim.value_track_interpolate(t, 0.0), &"flykick")
	assert_eq(anim.value_track_interpolate(t, IDLE - 0.01), &"flykick")
	assert_eq(anim.value_track_interpolate(t, IDLE), &"idle")
	var f := anim.find_track(^"Actor:frame", Animation.TYPE_VALUE)
	for i in STARTS.size():
		assert_eq(anim.value_track_interpolate(f, STARTS[i] + 0.001), FRAMES[i], "%.2f초 = %d번 장" % [STARTS[i], FRAMES[i]])
	assert_eq(anim.value_track_interpolate(f, 0.33), 2, "공격 전 멈춤: 웅크린 장 유지")
	assert_eq(anim.value_track_interpolate(f, IDLE), 0, "idle 첫 장")
	assert_eq(p.get_node("Actor").animation, &"flykick")


func test_teleport_when_airborne_and_back():
	var p: CardPerformance = autofree(load(SCENE).instantiate())
	var anim := _anim(p)
	var t := anim.find_track(^"Actor:position", Animation.TYPE_VALUE)
	assert_eq(anim.value_track_interpolate(t, 0.37), Vector2.ZERO, "웅크리는 동안 제자리")
	assert_eq(anim.value_track_interpolate(t, 0.38), Vector2(180, 0), "뜬 첫 장에 대상 앞")
	assert_eq(anim.value_track_interpolate(t, BACK - 0.01), Vector2(180, 0), "차는 장 끝까지 대상 앞")
	assert_eq(anim.value_track_interpolate(t, BACK), Vector2.ZERO, "돌아옴")


func test_hit_on_kick_frame():
	var p: CardPerformance = autofree(load(SCENE).instantiate())
	var anim := _anim(p)
	var root := _method_times(anim, ".")
	assert_almost_eq(root.get(&"hit", -1.0), 0.43, 0.001)
	assert_almost_eq(root.get(&"show_results", -1.0), 0.43, 0.001)
	assert_almost_eq(_method_times(anim, "SmokePuff").get(&"puff", -1.0), 0.37, 0.001, "출발 연기")
	assert_almost_eq(_method_times(anim, "SmokePuff2").get(&"puff", -1.0), 0.73, 0.001, "복귀 연기")
	assert_gte(anim.length, 0.73 + 9.0 / 25.0, "연기가 끝까지 돈다")


## 그림이 스스로 넘어가는 시간과 frame 키가 어긋나면 멈춘 장이 중간에 넘어가 버린다
func test_frames_hold_while_playing():
	var hong: UnitData = load("res://entities/units/hongyeon/hongyeon.tres")
	var p: CardPerformance = add_child_autofree(load(SCENE).instantiate())
	p.play(hong.battle_frames, hong.battle_emission_frames)
	p.set_process(false)
	var actor: AnimatedSprite2D = p.get_node("Actor")
	actor.set_process_internal(false)
	# 마지막 장은 반복 없는 동작의 끝 장이라 그림 길이보다 오래 멈춰 있어도 넘어가지 않는다
	for i in STARTS.size() - 1:
		assert_almost_eq(hong.battle_frames.get_frame_duration(&"flykick", FRAMES[i]) / 10.0,
				STARTS[i + 1] - STARTS[i], 0.001, "%d번 장 길이" % FRAMES[i])
	assert_false(hong.battle_frames.get_animation_loop(&"flykick"))
	assert_eq(FRAMES[-1], hong.battle_frames.get_frame_count(&"flykick") - 1)
	var now := 0.0
	for i in STARTS.size():
		p._sync(STARTS[i] + 0.005 - now)
		now = STARTS[i] + 0.005
		assert_eq(actor.animation, &"flykick")
		assert_eq(actor.frame, FRAMES[i], "%.3f초" % now)
	p._sync(IDLE - 0.005 - now)
	assert_eq(actor.animation, &"flykick")
	assert_eq(actor.frame, FRAMES[-1], "idle 직전까지 마지막 장 유지")


func test_pounce_card_and_upgrades_use_flykick():
	var card: CardData = load(CARD)
	assert_eq(card.upgrades.size(), 3)
	for c in [card] + Array(card.upgrades):
		assert_not_null(c.performance, c.loc_name())
		if c.performance:
			assert_eq(c.performance.resource_path, SCENE, c.loc_name())


## 홍연의 기본 공격도 날아차기 (2026-12-26 사용자 결정, 예전 hongyeon_attack 연출은 지움)
func test_default_attack_is_flykick():
	var u: UnitData = load("res://entities/units/hongyeon/hongyeon.tres")
	assert_not_null(u.attack_performance)
	if u.attack_performance:
		assert_eq(u.attack_performance.resource_path, SCENE)


## 타격감 값과 부품: 예전 기본 공격에서 그대로 이어받음
func test_feel_and_parts():
	var p: CardPerformance = add_child_autofree(load(SCENE).instantiate())
	for n in ["Home", "Target", "Target/Preview", "Actor", "Actor/Smear", "Camera", "AnimationPlayer"]:
		assert_not_null(p.get_node_or_null(n), n)
	assert_true(p.has_camera())
	assert_true(p.get_node("Actor/Afterimage") is AfterimageDriver)
	assert_eq(p.get_node("Actor").texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "픽셀 그림")
	assert_eq(p.hit_shake, 30.0)
	assert_almost_eq(p.hitstop_freeze, 0.1, 0.0001)
	assert_almost_eq(p.hitstop_time, 0.1, 0.0001)
	assert_eq(p.knockback, 100.0)
	assert_almost_eq(p.camera_push, 40.0, 0.001)


## 화면 크기로 짠다: Actor = 유닛 박스 그림 배율 × 홍연 battle_scale
func test_authored_at_screen_scale():
	var p: CardPerformance = autofree(load(SCENE).instantiate())
	var token: Node = autofree(load("res://Scenes/ui/battle_screen/unit_token.tscn").instantiate())
	var unit_scale: Vector2 = token.find_child("Sprite", true, false).scale * 10.0
	assert_almost_eq(p.get_node("Actor").scale.x, unit_scale.x, 0.0001)


func test_plays_hit_results_in_order():
	var hong: UnitData = load("res://entities/units/hongyeon/hongyeon.tres")
	var p: CardPerformance = add_child_autofree(load(SCENE).instantiate())
	var log := []
	p.hit_reached.connect(func(): log.append("hit"))
	p.results_requested.connect(func(): log.append("results"))
	p.done.connect(func(): log.append("done"))
	p.play(hong.battle_frames, hong.battle_emission_frames)
	await wait_for_signal(p.done, 3.0)
	assert_eq(log, ["hit", "results", "done"])
