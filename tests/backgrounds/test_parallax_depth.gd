extends GutTest


func test_pointer_input_center_is_zero():
	assert_eq(ParallaxDepth.pointer_input(Vector2(960, 540), Vector2(1920, 1080)), Vector2.ZERO)


func test_pointer_input_edges_and_clamp():
	assert_eq(ParallaxDepth.pointer_input(Vector2(0, 0), Vector2(1920, 1080)), Vector2(-1, -1))
	assert_eq(ParallaxDepth.pointer_input(Vector2(5000, -300), Vector2(1920, 1080)), Vector2(1, -1))


func test_pointer_input_zero_size():
	assert_eq(ParallaxDepth.pointer_input(Vector2(10, 10), Vector2.ZERO), Vector2.ZERO)


func test_offset_far_follows_near_opposes_floor_still():
	var input := Vector2(1, 0.5)
	assert_eq(ParallaxDepth.offset_for(input, 20.0, 0.5), Vector2(20, 5))
	assert_eq(ParallaxDepth.offset_for(input, -10.0, 0.5), Vector2(-10, -2.5))
	assert_eq(ParallaxDepth.offset_for(input, 0.0, 0.5), Vector2.ZERO)


func test_margin_covers_biggest_move():
	var m := ParallaxDepth.margin_for(-20.0, 0.5)
	var most := ParallaxDepth.offset_for(Vector2.ONE + ParallaxDepth.SWAY, 20.0, 0.5)
	assert_true(m.x >= most.x and m.y >= most.y)


func test_sway_stays_small():
	for t in [0.0, 3.0, 17.5, 100.0]:
		var s := ParallaxDepth.sway_at(t)
		assert_true(absf(s.x) <= ParallaxDepth.SWAY.x + 0.0001 and absf(s.y) <= ParallaxDepth.SWAY.y + 0.0001)


func test_layer_grows_and_moves():
	var layer := ParallaxDepth.new()
	layer.strength = 10.0
	layer.vertical = 0.0
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child_autofree(layer)
	var m := ParallaxDepth.margin_for(10.0, 0.0)
	assert_almost_eq(layer.offset_left, -m.x, 0.01)
	assert_almost_eq(layer.offset_right, m.x, 0.01)
