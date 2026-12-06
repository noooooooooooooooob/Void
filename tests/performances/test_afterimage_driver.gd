extends GutTest
# 순간 이동 잔상 부품 (2026-12-07, 설계 docs/superpowers/specs/2026-12-07-afterimage-design.md)

const SCENE := "res://Scenes/performances/afterimage.tscn"

var layer: Node2D
var perf: Node2D
var actor: AnimatedSprite2D
var drv: AfterimageDriver
var tex0: Texture2D
var tex1: Texture2D

func before_each():
	layer = Node2D.new()
	add_child_autofree(layer)
	perf = Node2D.new()
	layer.add_child(perf)
	actor = AnimatedSprite2D.new()
	actor.name = "Actor"
	var frames := SpriteFrames.new()
	tex0 = PlaceholderTexture2D.new()
	tex1 = PlaceholderTexture2D.new()
	frames.add_frame(&"default", tex0)
	frames.add_frame(&"default", tex1)
	actor.sprite_frames = frames
	perf.add_child(actor)
	drv = load(SCENE).instantiate()
	actor.add_child(drv)

func _ghosts() -> Array:
	return layer.get_children().filter(func(c): return c is Sprite2D and c.visible)

func test_first_frame_ignored():
	actor.position = Vector2(500, 0)
	drv.step(1.0 / 60.0)
	assert_eq(_ghosts().size(), 0)

func test_small_move_no_ghost():
	drv.step(1.0 / 60.0)
	actor.position = Vector2(10, 0)
	drv.step(1.0 / 60.0)
	assert_eq(_ghosts().size(), 0)

func test_teleport_leaves_ghosts_from_departure():
	drv.step(1.0 / 60.0)
	actor.frame = 1
	actor.position = Vector2(200, 0)
	drv.step(1.0 / 60.0)
	var g := _ghosts()
	assert_eq(g.size(), drv.count)
	if g.size() == drv.count:
		g.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
		assert_almost_eq(g[0].global_position.x, 0.0, 0.01, "출발 자리")
		assert_lt(g[-1].global_position.x, 200.0, "도착 자리엔 안 남김")
		assert_eq(g[0].texture, tex0, "이동 직전 그림")
		assert_almost_eq(g[0].modulate.a, drv.start_alpha, 0.001, "출발 쪽이 가장 진함")
		assert_lt(g[-1].modulate.a, g[0].modulate.a)

func test_ghosts_outside_performance_root():
	drv.step(1.0 / 60.0)
	actor.position = Vector2(200, 0)
	drv.step(1.0 / 60.0)
	for c in perf.get_children():
		assert_false(c is Sprite2D, "연출 루트 직계에 두면 자리 맞추기가 옮김")
	assert_gt(_ghosts().size(), 0)
	# 행위자(연출)보다 뒤에 그림
	assert_lt(_ghosts()[0].get_index(), perf.get_index())

func test_ghosts_fade_and_free():
	drv.fade_time = 0.1
	drv.step(1.0 / 60.0)
	actor.position = Vector2(200, 0)
	drv.step(1.0 / 60.0)
	assert_gt(_ghosts().size(), 0)
	await wait_seconds(0.3)
	assert_eq(_ghosts().size(), 0)

func test_ghost_keeps_sprite_look():
	actor.flip_h = true
	actor.offset = Vector2(0, -64)
	actor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	drv.step(1.0 / 60.0)
	actor.position = Vector2(200, 0)
	drv.step(1.0 / 60.0)
	var g: Sprite2D = _ghosts()[0]
	assert_true(g.flip_h)
	assert_eq(g.offset, Vector2(0, -64))
	assert_eq(g.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)
