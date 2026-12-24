extends GutTest
# 산 신사 배경: 다섯 층 모두 640×360 픽셀 그림 (2026-12-22, 픽셀 기준 640×360 결정), Nearest.

const SCENE := "res://Scenes/backgrounds/mountain_shrine.tscn"
const LAYERS := ["Sky", "Peaks", "CloudsFar", "CloudsMid", "Clouds", "Terrace"]

var bg: Control

func before_each():
	bg = load(SCENE).instantiate()
	add_child_autofree(bg)

func test_layers_are_640_pixel_art():
	for n in LAYERS:
		var r := bg.get_node(n) as TextureRect
		assert_eq(r.texture.get_size(), Vector2(640, 360), n)
		assert_eq(r.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, n)

func test_no_light_rays():
	assert_null(bg.get_node_or_null("LightRays"))
