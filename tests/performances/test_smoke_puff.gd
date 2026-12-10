extends GutTest
# 연출 씬에 직접 놓는 연기 (2026-12-09) — 타임라인 puff 키 시각에, 놓은 자리에서 한 번

const SCENE := "res://Scenes/performances/smoke_puff.tscn"

var layer: Node2D
var perf: Node2D
var puff: SmokePuff

func before_each():
	layer = Node2D.new()
	add_child_autofree(layer)
	perf = Node2D.new()
	layer.add_child(perf)
	puff = load(SCENE).instantiate()
	puff.position = Vector2(120, 0)
	perf.add_child(puff)

func _copies() -> Array:
	return layer.get_children().filter(func(c): return c is SmokePuff and c.visible)

func test_hidden_until_keyed():
	assert_false(puff.visible)
	assert_eq(_copies().size(), 0)

func test_puff_plays_copy_at_placed_spot():
	perf.position = Vector2(50, 10)
	puff.puff()
	var c := _copies()
	assert_eq(c.size(), 1)
	if c.size() == 1:
		assert_almost_eq(c[0].global_position, Vector2(170, 10), Vector2(0.01, 0.01))
		assert_true(c[0].is_playing())
		assert_eq(c[0].frame, 0)
	assert_false(puff.visible, "틀은 그대로 숨김")

func test_copy_keeps_flip_and_scale():
	perf.scale = Vector2(2, 2)
	puff.flip_h = true
	puff.scale = Vector2(1.5, 1.5)
	puff.puff()
	var c: SmokePuff = _copies()[0]
	assert_true(c.flip_h)
	assert_almost_eq(c.global_scale, Vector2(3, 3), Vector2(0.01, 0.01))

func test_copy_outside_performance_in_front():
	puff.puff()
	assert_eq(perf.get_children().filter(func(c): return c.visible).size(), 0)
	assert_gt(_copies()[0].get_index(), perf.get_index())

func test_each_key_makes_new_puff():
	puff.puff()
	puff.puff()
	assert_eq(_copies().size(), 2)

func test_copy_freed_after_animation():
	puff.puff()
	var c: SmokePuff = _copies()[0]
	c.animation_finished.emit()
	await wait_physics_frames(2)
	assert_false(is_instance_valid(c))

func test_copy_survives_performance_freed():
	puff.puff()
	perf.free()
	assert_eq(_copies().size(), 1)

# 멀리 갈 때만 (2026-12-10, 설계 2026-12-10-shockwave-min-travel-design.md)
const PerfTest := preload("res://tests/performances/test_card_performance.gd")

func _staged_puff(distance: float, min_travel: float) -> SmokePuff:
	var p: CardPerformance = PerfTest.build([], 0.2)
	layer.add_child(p)
	p.set_stage(Vector2.ZERO, Vector2(distance, 0))
	var s: SmokePuff = load(SCENE).instantiate()
	s.min_travel = min_travel
	p.add_child(s)
	return s

func test_min_travel_skips_short_move():
	_staged_puff(150, 240).puff()
	assert_eq(_copies().size(), 0)

func test_min_travel_plays_long_move():
	_staged_puff(330, 240).puff()
	assert_eq(_copies().size(), 1)

func test_min_travel_zero_always_plays():
	_staged_puff(10, 0).puff()
	assert_eq(_copies().size(), 1)
