extends GutTest
# 홍연 기본 공격 연출 (2026-12-06): 타임라인 규약을 지키고, attack 동작 → 0.9초(주먹 뻗는 장) hit·결과 → 끝.

const SCENE := "res://Scenes/performances/hongyeon_attack.tscn"
const FRAMES := "res://entities/units/hongyeon/hongyeon_frames.tres"

func test_hongyeon_uses_attack_performance():
	var u: UnitData = load("res://entities/units/hongyeon/hongyeon.tres")
	assert_not_null(u.attack_performance)
	if u.attack_performance:
		assert_eq(u.attack_performance.resource_path, SCENE)

func test_scene_follows_timeline_contract():
	var p: CardPerformance = load(SCENE).instantiate()
	add_child_autofree(p)
	for n in ["Home", "Target", "Target/Preview", "Actor", "Camera", "AnimationPlayer"]:
		assert_not_null(p.get_node_or_null(n), n)
	assert_true(p.has_camera())
	assert_eq(p.get_node("Actor").texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "픽셀 그림")

# 브람 돌주먹처럼 (2026-12-07, 1초로 준비 동작을 길게): 3→5번 장 가드(0.1초씩) → 0.3초 6번 장에서 순간 이동 → 0.45초 9번 장(주먹) hit → 0.9초 복귀·idle
func test_timeline_attack_then_hit_at_punch():
	var p: CardPerformance = load(SCENE).instantiate()
	var anim: Animation = p.get_node("AnimationPlayer").get_animation(&"perform")
	var t := anim.find_track(^"Actor:animation", Animation.TYPE_VALUE)
	assert_ne(t, -1)
	assert_eq(anim.value_track_interpolate(t, 0.0), &"attack")
	assert_eq(anim.value_track_interpolate(t, 0.89), &"attack")
	assert_eq(anim.value_track_interpolate(t, 0.9), &"idle")
	var times := {}
	for i in anim.get_track_count():
		if anim.track_get_type(i) == Animation.TYPE_METHOD:
			for k in anim.track_get_key_count(i):
				times[anim.method_track_get_name(i, k)] = anim.track_get_key_time(i, k)
	assert_almost_eq(times.get(&"hit", -1.0), 0.45, 0.001)
	assert_almost_eq(times.get(&"show_results", -1.0), 0.45, 0.001)
	assert_almost_eq(anim.length, 1.3667, 0.001, "연기가 끝까지 돌게 사용자가 늘림 (2026-12-09)")
	p.free()

func test_frames_keyed_and_teleport_at_frame_6():
	var p: CardPerformance = load(SCENE).instantiate()
	var anim: Animation = p.get_node("AnimationPlayer").get_animation(&"perform")
	var f := anim.find_track(^"Actor:frame", Animation.TYPE_VALUE)
	var pos := anim.find_track(^"Actor:position", Animation.TYPE_VALUE)
	assert_ne(f, -1)
	assert_ne(pos, -1)
	# 준비 동작 완급 (2026-12-07, 사용자 선택 A): 3·4번 빠르게 → 5번(가드)에서 0.12~0.36초 멈춤 → 6~9번 0.09초에 몰아침
	assert_eq(anim.value_track_interpolate(f, 0.0), 3)
	assert_eq(anim.value_track_interpolate(f, 0.06), 4)
	assert_eq(anim.value_track_interpolate(f, 0.12), 5)
	assert_eq(anim.value_track_interpolate(f, 0.35), 5, "가드 자세에서 멈춤")
	assert_eq(anim.value_track_interpolate(f, 0.36), 6)
	assert_eq(anim.value_track_interpolate(f, 0.39), 7)
	assert_eq(anim.value_track_interpolate(f, 0.42), 8)
	assert_eq(anim.value_track_interpolate(f, 0.45), 9)
	assert_eq(anim.value_track_interpolate(pos, 0.35), Vector2.ZERO, "6번 장 전엔 제자리")
	assert_eq(anim.value_track_interpolate(pos, 0.36), Vector2(180, 0), "6번 장에서 순간 이동")
	assert_eq(anim.value_track_interpolate(pos, 0.89), Vector2(180, 0))
	assert_eq(anim.value_track_interpolate(pos, 0.9), Vector2.ZERO)
	assert_eq(p.get_node("Actor").position, Vector2.ZERO, "Actor 는 Home 위에서 시작")
	p.free()

func test_punch_feel_like_stone_fist():
	var p: CardPerformance = load(SCENE).instantiate()
	assert_eq(p.hit_shake, 30.0)
	assert_almost_eq(p.hitstop_freeze, 0.1, 0.0001, "완전 정지 (2026-12-07, 사용자가 에디터에서 0.1 로)")
	assert_almost_eq(p.hitstop_time, 0.1, 0.0001, "슬로모션 (2026-12-09, 사용자가 에디터에서 0.1 로)")
	assert_eq(p.knockback, 100.0)
	assert_not_null(p.get_node_or_null("Actor/Smear"), "순간 이동 번짐")
	p.free()

# 화면 크기로 짠다: Actor·미리보기 = 유닛 박스 그림 배율 × 홍연 battle_scale
func test_authored_at_screen_scale():
	var p: CardPerformance = load(SCENE).instantiate()
	var token: Node = load("res://Scenes/ui/battle_screen/unit_token.tscn").instantiate()
	var unit_scale: Vector2 = token.find_child("Sprite", true, false).scale * 10.0
	assert_almost_eq(p.get_node("Actor").scale.x, unit_scale.x, 0.0001)
	p.free()
	token.free()

func test_plays_hit_results_in_order():
	var p: CardPerformance = load(SCENE).instantiate()
	add_child_autofree(p)
	var log := []
	p.hit_reached.connect(func(): log.append("hit"))
	p.results_requested.connect(func(): log.append("results"))
	p.done.connect(func(): log.append("done"))
	p.play(load(FRAMES))
	await wait_for_signal(p.done, 3.0)
	assert_eq(log, ["hit", "results", "done"])

# 순간 이동 잔상 부품 (2026-12-07, 설계 docs/superpowers/specs/2026-12-07-afterimage-design.md)
func test_actor_has_afterimage():
	var p: Node = load(SCENE).instantiate()
	add_child_autofree(p)
	assert_true(p.get_node("Actor/Afterimage") is AfterimageDriver)

# 카메라 밀어 주기 (2026-12-07, 설계 docs/superpowers/specs/2026-12-07-directional-shake-design.md)
func test_camera_push():
	var p: CardPerformance = load(SCENE).instantiate()
	add_child_autofree(p)
	assert_almost_eq(p.camera_push, 40.0, 0.001)
