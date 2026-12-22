extends GutTest
# 푸른 궁전 배경: 두 층 모두 640×360 픽셀 그림, Nearest (2026-12-22).
# 바닥에 닿은 것(기둥·거울·받침대)은 바닥과 한 장이라 고정, 안쪽 홀만 움직인다.

const SCENE := "res://Scenes/backgrounds/blue_palace.tscn"

var bg: Control

func before_each():
	bg = load(SCENE).instantiate()
	add_child_autofree(bg)

func test_layers_are_640_pixel_art():
	for n in ["Far", "Floor"]:
		var r := bg.get_node(n) as TextureRect
		assert_eq(r.texture.get_size(), Vector2(640, 360), n)
		assert_eq(r.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, n)

func test_only_far_layer_moves():
	assert_gt((bg.get_node("Far") as ParallaxDepth).strength, 0.0)
	assert_eq((bg.get_node("Floor") as ParallaxDepth).strength, 0.0)

# 뒤 층은 화면을 꽉 채워서 움직여도 빈틈이 없고, 앞 층은 반투명 픽셀이 없다
func test_far_is_solid_and_floor_alpha_is_hard():
	var far := (bg.get_node("Far") as TextureRect).texture.get_image()
	var near := (bg.get_node("Floor") as TextureRect).texture.get_image()
	var holes := 0
	var soft := 0
	for y in far.get_height():
		for x in far.get_width():
			if far.get_pixel(x, y).a < 1.0:
				holes += 1
			var a := near.get_pixel(x, y).a
			if a > 0.0 and a < 1.0:
				soft += 1
	assert_eq(holes, 0)
	assert_eq(soft, 0)
