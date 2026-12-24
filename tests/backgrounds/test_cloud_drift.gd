extends GutTest
# 산 신사 구름 흐름 (cloud_drift.gdshader, 설계 2026-12-24-cloud-drift-design.md)

var clouds: TextureRect


func before_each():
	var bg: Control = load("res://Scenes/backgrounds/mountain_shrine.tscn").instantiate()
	add_child_autofree(bg)
	clouds = bg.get_node("Clouds")


func test_drifts_with_the_wind():
	assert_gt(float((clouds.material as ShaderMaterial).get_shader_parameter(&"speed")), 0.0, "양수 = 왼쪽으로")
	assert_eq(clouds.texture.get_size(), Vector2(640, 360))


# 띠의 왼쪽 끝과 오른쪽 끝이 이어진다: 이웃한 두 줄의 구름 유무가 그림 안쪽만큼 비슷하다
func test_strip_has_no_seam():
	var img := clouds.texture.get_image()
	var worst := 0
	for x in range(1, 640):
		worst = maxi(worst, _edges(img, x - 1, x))
	assert_lte(_edges(img, 639, 0), worst)


# 난간(y 165) 바로 위는 어디나 구름, 높은 산꼭대기(y 90 위)는 안 가린다
func test_covers_below_and_leaves_peaks():
	var img := clouds.texture.get_image()
	for x in 640:
		if img.get_pixel(x, 180).a < 0.5:
			fail_test("구름이 끊긴 줄 %d" % x)
			return
	assert_gte(img.get_used_rect().position.y, 90)


func _edges(img: Image, a: int, b: int) -> int:
	var n := 0
	for y in 360:
		n += int((img.get_pixel(a, y).a > 0.5) != (img.get_pixel(b, y).a > 0.5))
	return n


# 하늘과 먼 산은 고정: 흔들림도 마우스 패럴랙스도 없다 (사용자 결정 2026-12-24)
func test_sky_and_peaks_stay_still():
	var bg := clouds.get_parent()
	for n in ["Sky", "Peaks"]:
		var layer := bg.get_node(n) as ParallaxDepth
		layer._input = 1.0
		layer._apply()
		assert_eq(layer.offset_left, layer._base_left, n)
		assert_eq(layer.offset_right, layer._base_right, n)
