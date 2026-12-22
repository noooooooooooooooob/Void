extends GutTest
# 전투 배경 다섯 개: 모든 층이 640×360 픽셀 그림·Nearest (2026-12-22).
# 바닥에 닿은 것(건물·벽·기둥)은 바닥과 한 장이라 고정, 떨어진 먼 것만 움직인다.

# 씬 이름 → 층 노드 이름 (뒤 → 앞, 마지막이 바닥)
const LAYERS := {
	"purple_room": ["Far", "Floor"],
	"neon_city": ["Sky", "FarCity", "Floor"],
	"castle": ["Sky", "Islands", "Floor"],
	"factory_town": ["Far", "Floor"],
	"mines": ["Far", "Floor"],
}

func _bg(id: String) -> Control:
	var bg: Control = load("res://Scenes/backgrounds/%s.tscn" % id).instantiate()
	add_child_autofree(bg)
	return bg

func test_layer_nodes(id = use_parameters(LAYERS.keys())):
	var names := []
	for c in _bg(id).get_children():
		if c is ParallaxDepth:
			names.append(String(c.name))
	assert_eq(names, LAYERS[id], id)

func test_layers_are_640_pixel_art(id = use_parameters(LAYERS.keys())):
	var bg := _bg(id)
	for n in LAYERS[id]:
		var r := bg.get_node(n) as TextureRect
		assert_eq(r.texture.get_size(), Vector2(640, 360), "%s %s" % [id, n])
		assert_eq(r.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "%s %s" % [id, n])

func test_only_floor_is_fixed(id = use_parameters(LAYERS.keys())):
	var bg := _bg(id)
	for n in LAYERS[id]:
		var s: float = (bg.get_node(n) as ParallaxDepth).strength
		if n == "Floor":
			assert_eq(s, 0.0, id)
		else:
			assert_gt(s, 0.0, "%s %s" % [id, n])

# 맨 뒤 층은 화면을 꽉 채워 움직여도 빈틈이 없고, 앞 층들은 반투명 픽셀이 없다
func test_back_is_solid_and_front_alpha_is_hard(id = use_parameters(LAYERS.keys())):
	var bg := _bg(id)
	for i in LAYERS[id].size():
		var im := (bg.get_node(LAYERS[id][i]) as TextureRect).texture.get_image()
		im.convert(Image.FORMAT_RGBA8)
		var data := im.get_data()
		var bad := 0
		for k in range(3, data.size(), 4):
			if data[k] != 255 and (i == 0 or data[k] != 0):
				bad += 1
		assert_eq(bad, 0, "%s %s" % [id, LAYERS[id][i]])
