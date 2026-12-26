extends GutTest
# 산 신사 먼 산의 폭포 흐름 (mood_haze 의 fall_*, 설계 2026-12-24-waterfall-design.md)

const ART := "res://Art/backgrounds/battle/mountain_shrine/mountain_shrine_2_peaks"


func _material(scene: String, node: String) -> ShaderMaterial:
	var bg: Control = load("res://Scenes/backgrounds/%s.tscn" % scene).instantiate()
	add_child_autofree(bg)
	return (bg.get_node(node) as CanvasItem).material


func test_shrine_falls_flow():
	var m := _material("mountain_shrine", "Peaks")
	assert_gt(float(m.get_shader_parameter(&"fall_strength")), 0.0)
	assert_eq((m.get_shader_parameter(&"fall_map") as Texture2D).get_size(), Vector2(640, 360))


# 켜지 않은 배경은 그대로
func test_off_by_default():
	var code: String = (load("res://Scenes/backgrounds/parts/mood_haze.gdshader") as Shader).code
	assert_string_contains(code, "fall_strength : hint_range(0.0, 1.0) = 0.0")
	assert_true(_material("shrine_garden", "FarLayer").get_shader_parameter(&"fall_strength") in [null, 0.0])


# 폭포 자리는 물 위에만: 그림이 있는 칸이고, 바위(붉은 기)·나무(초록)는 아니다
func test_map_covers_only_water():
	var art := (load(ART + ".png") as Texture2D).get_image()
	var map := (load(ART + "_falls.png") as Texture2D).get_image()
	var count := 0
	for y in 360:
		for x in 640:
			if map.get_pixel(x, y).r > 0.5:
				count += 1
				var c := art.get_pixel(x, y)
				if c.a < 1.0 or c.b <= c.r or c.g < c.r:
					fail_test("물이 아닌 칸 (%d, %d)" % [x, y])
					return
	assert_between(count, 1200, 3000, "폭포 아홉 줄기쯤")
