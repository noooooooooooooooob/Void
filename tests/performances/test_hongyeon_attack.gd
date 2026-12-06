extends GutTest
# 홍연 기본 공격 연출 (2026-12-06): 타임라인 규약을 지키고, attack 동작 → 0.9초(주먹 뻗는 장) hit·결과 → 끝.

const SCENE := "res://Scenes/performances/hongyeon_attack.tscn"
const FRAMES := "res://entities/units/hongyeon_frames.tres"

func test_hongyeon_uses_attack_performance():
	var u: UnitData = load("res://entities/units/hongyeon.tres")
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

func test_timeline_attack_then_hit_at_punch():
	var p: CardPerformance = load(SCENE).instantiate()
	var anim: Animation = p.get_node("AnimationPlayer").get_animation(&"perform")
	var t := anim.find_track(^"Actor:animation", Animation.TYPE_VALUE)
	assert_ne(t, -1)
	assert_eq(anim.value_track_interpolate(t, 0.0), &"attack")
	var times := {}
	for i in anim.get_track_count():
		if anim.track_get_type(i) == Animation.TYPE_METHOD:
			for k in anim.track_get_key_count(i):
				times[anim.method_track_get_name(i, k)] = anim.track_get_key_time(i, k)
	assert_almost_eq(times.get(&"hit", -1.0), 0.9, 0.001)
	assert_almost_eq(times.get(&"show_results", -1.0), 0.9, 0.001)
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
