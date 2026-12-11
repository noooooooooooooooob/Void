extends GutTest
# 눈빛 번쩍 (2026-12-11) — 연출 씬에 놓고 puff 키 시각에 한 번, 연기와 같은 규약

const SCENE := "res://Scenes/performances/eye_glare.tscn"

var layer: Node2D
var perf: Node2D
var glare: EyeGlare

func before_each():
	layer = Node2D.new()
	add_child_autofree(layer)
	perf = Node2D.new()
	layer.add_child(perf)
	glare = load(SCENE).instantiate()
	glare.position = Vector2(30, -130)
	perf.add_child(glare)

func _copies() -> Array:
	return layer.get_children().filter(func(c): return c is EyeGlare and c.visible)

func test_scene_parts():
	assert_not_null(glare.get_node_or_null("Glow"))
	assert_not_null(glare.get_node_or_null("Streak"))
	var p: AnimationPlayer = glare.get_node("AnimationPlayer")
	assert_true(p.has_animation(EyeGlare.ANIM))
	assert_almost_eq(glare.length(), 0.35, 0.001)

func test_hidden_until_keyed():
	assert_false(glare.visible)
	assert_eq(_copies().size(), 0)

func test_puff_plays_copy_at_placed_spot():
	perf.position = Vector2(50, 10)
	glare.puff()
	var c := _copies()
	assert_eq(c.size(), 1)
	if c.size() == 1:
		assert_almost_eq(c[0].global_position, Vector2(80, -120), Vector2(0.01, 0.01))
		assert_true(c[0].get_node("AnimationPlayer").is_playing())
	assert_false(glare.visible, "틀은 그대로 숨김")

func test_copy_keeps_transform():
	perf.scale = Vector2(-1.4, 1.4)
	glare.puff()
	var c: EyeGlare = _copies()[0]
	assert_almost_eq(c.global_transform.x, glare.global_transform.x, Vector2(0.01, 0.01))
	assert_almost_eq(c.global_position, glare.global_position, Vector2(0.01, 0.01))

func test_copy_in_front_of_performance():
	glare.puff()
	assert_gt(_copies()[0].get_index(), perf.get_index())

func test_each_key_makes_new_copy():
	glare.puff()
	glare.puff()
	assert_eq(_copies().size(), 2)

func test_copy_freed_after_animation():
	glare.puff()
	var c: EyeGlare = _copies()[0]
	c.get_node("AnimationPlayer").animation_finished.emit(EyeGlare.ANIM)
	await wait_physics_frames(2)
	assert_false(is_instance_valid(c))

func test_copy_survives_performance_freed():
	glare.puff()
	perf.free()
	assert_eq(_copies().size(), 1)

func test_preview_at():
	glare.preview_at(-1.0)
	assert_false(glare.visible)
	glare.preview_at(0.1)
	assert_true(glare.visible)
	glare.preview_at(glare.length())
	assert_false(glare.visible)

# 키 순간 첫 프레임부터 시작 모양 (씬에 저장된 가장 밝은 모양이 한 프레임 번쩍이지 않게)
func test_copy_starts_at_first_pose():
	glare.puff()
	var c: EyeGlare = _copies()[0]
	assert_almost_eq(c.get_node("Glow").scale, Vector2(0.2, 0.2), Vector2(0.01, 0.01))
	assert_almost_eq(c.get_node("Streak").scale.x, 0.0, 0.01)
