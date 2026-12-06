extends GutTest


func test_pointer_input_center_is_zero():
	assert_eq(ParallaxDepth.pointer_input(960, 1920), 0.0)


func test_pointer_input_edges_and_clamp():
	assert_eq(ParallaxDepth.pointer_input(0, 1920), -1.0)
	assert_eq(ParallaxDepth.pointer_input(5000, 1920), 1.0)


func test_pointer_input_zero_width():
	assert_eq(ParallaxDepth.pointer_input(10, 0), 0.0)


func test_offset_far_follows_near_opposes_floor_still():
	assert_eq(ParallaxDepth.offset_for(1.0, 20.0), 20.0)
	assert_eq(ParallaxDepth.offset_for(1.0, -10.0), -10.0)
	assert_eq(ParallaxDepth.offset_for(1.0, 0.0), 0.0)


func test_margin_covers_biggest_move():
	assert_true(ParallaxDepth.margin_for(-20.0) >= ParallaxDepth.offset_for(1.0 + ParallaxDepth.SWAY, 20.0))


func test_sway_stays_small():
	for t in [0.0, 3.0, 17.5, 100.0]:
		assert_true(absf(ParallaxDepth.sway_at(t)) <= ParallaxDepth.SWAY + 0.0001)


func test_layer_grows_sideways_only():
	var layer := ParallaxDepth.new()
	layer.strength = 10.0
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child_autofree(layer)
	var m := ParallaxDepth.margin_for(10.0)
	assert_true(layer.offset_left <= -m + 10.0 * (1.0 + ParallaxDepth.SWAY))
	assert_almost_eq(layer.offset_right - layer.offset_left, 2.0 * m, 0.01)
	assert_eq(layer.offset_top, 0.0)
	assert_eq(layer.offset_bottom, 0.0)
