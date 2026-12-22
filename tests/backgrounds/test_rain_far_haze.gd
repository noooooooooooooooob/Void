extends GutTest
# 비가 올 때 먼 산부터 묻힘 (BattleMood.rain_far_haze + mood_haze 의 뎁스맵, 설계 2026-12-23-rain-far-haze-design.md)

const DEPTH := "res://Art/backgrounds/battle/mountain_shrine/mountain_shrine_2_peaks_depth.png"


func _bg(name_: String) -> Control:
	var bg: Control = load("res://Scenes/backgrounds/%s.tscn" % name_).instantiate()
	add_child_autofree(bg)
	return bg


func _param(n: Node, key: StringName):
	return ((n as CanvasItem).material as ShaderMaterial).get_shader_parameter(key)


func test_no_rain_leaves_far_mountains_alone():
	var bg := _bg("mountain_shrine")
	(bg.get_node("Rain") as Rain).amount = 0.0
	assert_eq(_param(bg.get_node("Peaks"), &"far_mix"), 0.0)


func test_more_rain_hides_far_mountains_more():
	var bg := _bg("mountain_shrine")
	var rain := bg.get_node("Rain") as Rain
	var peaks := bg.get_node("Peaks")
	rain.amount = 0.3
	assert_almost_eq(_param(peaks, &"far_mix"), 0.42, 0.001, "사용자가 고른 세기")
	rain.amount = 1.0
	assert_almost_eq(_param(peaks, &"far_mix"), 0.7, 0.001)
	rain.amount = 0.0
	assert_eq(_param(peaks, &"far_mix"), 0.0, "그치면 원래대로")


func test_garden_without_rain_is_unchanged():
	var bg := _bg("shrine_garden")
	assert_eq((bg.get_node("BattleMood") as BattleMood).rain_far_haze, 0.0)
	assert_eq(_param(bg.get_node("FarLayer"), &"far_mix"), 0.0)


func test_depth_map_fits_the_peaks_and_orders_them():
	var peaks := _bg("mountain_shrine").get_node("Peaks") as TextureRect
	var map: Texture2D = _param(peaks, &"depth_map")
	assert_eq(map.resource_path, DEPTH)
	assert_eq(map.get_size(), peaks.texture.get_size())
	var img := map.get_image()
	var near_cliff := img.get_pixel(215, 180).r
	var middle := img.get_pixel(370, 95).r
	var far_peak := img.get_pixel(440, 55).r
	assert_gt(near_cliff, middle)
	assert_gt(middle, far_peak)
