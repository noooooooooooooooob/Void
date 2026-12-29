extends GutTest
# 피 튀기기 파티클 (2026-12-27) — 연출 씬에 놓고 puff 키 시각에 한 번, 연기·눈빛과 같은 규약

const SCENE := "res://Scenes/performances/blood_burst.tscn"

var layer: Node2D
var perf: Node2D
var blood: BloodBurst

func before_each():
	layer = Node2D.new()
	add_child_autofree(layer)
	perf = Node2D.new()
	layer.add_child(perf)
	blood = load(SCENE).instantiate()
	blood.position = Vector2(30, -80)
	perf.add_child(blood)

func _copies() -> Array:
	return layer.get_children().filter(func(c): return c is BloodBurst)

func _parts(b: Node) -> Array:
	return b.get_children().filter(func(c): return c is CPUParticles2D)

# 반짝임(glint_burst, 2026-12-27)도 같은 스크립트를 쓴다
func test_glint_scene_parts():
	var g: BloodBurst = load("res://Scenes/performances/glint_burst.tscn").instantiate()
	add_child_autofree(g)
	assert_eq(_parts(g).size(), 2)
	for p: CPUParticles2D in _parts(g):
		assert_true(p.one_shot)
		assert_true(p.local_coords)
		assert_eq((p.material as CanvasItemMaterial).blend_mode, CanvasItemMaterial.BLEND_MODE_ADD)

func test_scene_parts():
	assert_eq(_parts(blood).size(), 2)
	for p: CPUParticles2D in _parts(blood):
		assert_true(p.one_shot)
		assert_true(p.local_coords, "끄면 화면 배율이 걸린 곳에서 엉뚱한 자리에 그려짐")
		assert_eq(p.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)

func test_nothing_until_keyed():
	assert_eq(_copies().size(), 0)
	for p in _parts(blood):
		assert_false(p.emitting)

func test_puff_bursts_copy_at_placed_spot():
	perf.position = Vector2(50, 10)
	perf.scale = Vector2(-1.4, 1.4)
	blood.puff()
	assert_eq(_copies().size(), 1)
	var c: BloodBurst = _copies()[0]
	assert_almost_eq(c.global_position, blood.global_position, Vector2(0.01, 0.01))
	assert_almost_eq(c.global_transform.x, blood.global_transform.x, Vector2(0.01, 0.01))
	assert_gt(c.get_index(), perf.get_index(), "행위자 앞")
	for p in _parts(c):
		assert_true(p.emitting)
	for p in _parts(blood):
		assert_false(p.emitting, "틀은 그대로")

func test_copy_survives_performance_and_frees_itself():
	blood.puff()
	perf.free()
	var c: BloodBurst = _copies()[0]
	_parts(c)[0].finished.emit()
	await wait_physics_frames(2)
	assert_true(is_instance_valid(c), "하나 남음")
	_parts(c)[1].finished.emit()
	await wait_physics_frames(2)
	assert_false(is_instance_valid(c))
