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


# 구름 세 겹 (2026-12-24): 멀수록 느리고, 공기 색이 많이 섞이고, 더 가까운 산에 가린다
func test_three_layers_get_farther():
	var bg := clouds.get_parent()
	var last_speed := 0.0
	var last_depth := 0.0
	var last_air := 1.0
	for n in ["CloudsFar", "CloudsMid", "Clouds"]:
		var layer := bg.get_node(n) as ParallaxDepth
		var m := layer.material as ShaderMaterial
		assert_gt(float(m.get_shader_parameter(&"speed")), last_speed, n)
		assert_gt(float(m.get_shader_parameter(&"depth_at")), last_depth, n)
		assert_lt(float(m.get_shader_parameter(&"air")), last_air, n)
		assert_gt(layer.get_index(), bg.get_node("Peaks").get_index(), n)
		last_speed = m.get_shader_parameter(&"speed")
		last_depth = m.get_shader_parameter(&"depth_at")
		last_air = m.get_shader_parameter(&"air")
		if n != "Clouds":
			assert_eq(layer.strength, 0.0, "뎁스맵과 자리가 어긋나지 않게")
			assert_not_null(m.get_shader_parameter(&"depth_map"), n)
	assert_eq(last_depth, 1.0, "앞 겹은 모든 산 앞")


# 저녁에는 구름도 노을빛 공기 색을 받는다
func test_clouds_take_the_air_color_of_the_time():
	var bg := clouds.get_parent()
	var mood := bg.get_node("BattleMood") as BattleMood
	mood.time_flows = false
	mood.set_gloom(0.0, Color.WHITE)
	for t in [10.0, 18.0, 23.0]:
		mood.time_of_day = t
		for n in ["CloudsFar", "CloudsMid", "Clouds"]:
			var haze: Color = (bg.get_node(n).material as ShaderMaterial).get_shader_parameter(&"haze")
			assert_true(haze.is_equal_approx(mood.haze_color), "%s %d시" % [n, t])


# 폭포는 구름을 뚫고 나오지 않는다: 구름용 뎁스맵에서 폭포가 원래보다 가까워진 칸이 없다
func test_cloud_depth_never_pulls_falls_closer():
	var art := "res://Art/backgrounds/battle/mountain_shrine/mountain_shrine_"
	var before := (load(art + "2_peaks_depth.png") as Texture2D).get_image()
	var after := (load(art + "3_clouds_depth.png") as Texture2D).get_image()
	var falls := (load(art + "2_peaks_falls.png") as Texture2D).get_image()
	var lower := 0
	for y in 360:
		for x in 640:
			if falls.get_pixel(x, y).r > 0.0:
				lower += int(after.get_pixel(x, y).r < before.get_pixel(x, y).r - 0.02)
	assert_gt(lower, 500)
