extends GutTest
# 핏빛 비 (BloodRain): 방울이 점점 잦아지고, 비가 천천히 세졌다가 옅게 남는다

const SCENE := "res://Scenes/performances/blood_rain.tscn"

var r: BloodRain

func before_each():
	r = load(SCENE).instantiate()
	add_child_autofree(r)

func test_drops_get_more_frequent():
	var d := r.drops()
	assert_almost_eq(d[0].z, r.drop_time, 0.001, "첫 방울")
	assert_gt(d.size(), 20)
	assert_gt(d[1].z - d[0].z, 0.25)
	assert_lt(d[d.size() - 1].z - d[d.size() - 2].z, 0.06)
	for i in range(1, d.size()):
		assert_gte(d[i].z, d[i - 1].z)

func test_drops_land_on_floor():
	var area := r.floor_polygon()
	for d in r.drops().slice(1):
		assert_true(Geometry2D.is_point_in_polygon(Vector2(d.x, d.y), area), str(d))

func test_heaviness_grows_then_settles():
	assert_eq(r.heaviness(r.rain_time), 0.0)
	assert_lt(r.heaviness(lerpf(r.rain_time, r.pour_time, 0.5)), 0.3, "처음엔 약하게")
	assert_almost_eq(r.heaviness(r.pour_time), 1.0, 0.001)
	assert_almost_eq(r.heaviness(r.settle_time + 10.0), 0.18, 0.001, "옅은 비로 남는다")

func test_nothing_before_first_drop():
	r.time = 0.5
	assert_false(r.get_node("Pool").visible)
	assert_false(r.get_node("Rain").visible)
	assert_false(r.get_node("Grade").visible)

func test_grey_only_between_shot_and_pour():
	assert_eq(r.greyness(1.0), 0.0)
	assert_almost_eq(r.greyness(2.5), 1.0, 0.001)
	assert_eq(r.greyness(r.settle_time), 0.0)

func test_linger_keeps_raining_by_itself():
	r.time = 5.7
	r.linger()
	await wait_process_frames(3)
	assert_gt(r.time, 5.7)

func test_uses_floor_area_of_background():
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([Vector2(0, 500), Vector2(900, 500), Vector2(900, 900), Vector2(0, 900)])
	p.add_to_group(BloodRain.FLOOR_GROUP)
	add_child_autofree(p)
	r.position = Vector2(400, 600)
	r.reset_floor()
	assert_eq(r.floor_polygon()[0], Vector2(-400, -100))

# 첫 큰 방울들은 바닥 왼쪽부터 오른쪽까지 고르게 떨어지고, 고리가 사라져도 웅덩이로 남는다
func test_big_drops_cover_the_floor_and_leave_puddles():
	var area := Polygon2D.new()
	area.polygon = PackedVector2Array([Vector2(336, 372), Vector2(1584, 372), Vector2(1920, 555), Vector2(1920, 1080), Vector2(0, 1080), Vector2(0, 555)])
	area.add_to_group(BloodRain.FLOOR_GROUP)
	add_child_autofree(area)
	var r: BloodRain = load("res://Scenes/performances/blood_rain.tscn").instantiate()
	add_child_autofree(r)
	r.position = Vector2(860, 610)
	r.time = 6.0
	var xs := []
	for i in range(1, BloodRain.BIG_DROPS):
		var d := r.drops()[i]
		assert_true(Geometry2D.is_point_in_polygon(Vector2(d.x, d.y), r.floor_polygon()), "바닥 안 %d" % i)
		xs.append(d.x + 860.0)
	assert_eq(xs.filter(func(x): return x < 640.0).size() >= 2, true, "왼쪽에도")
	assert_eq(xs.filter(func(x): return x > 1280.0).size() >= 2, true, "오른쪽에도")
	var spots: PackedVector4Array = r.get_node("Pool").material.get_shader_parameter(&"spots")
	for i in BloodRain.BIG_DROPS:
		assert_gt(spots[i].w, 15.0, "큰 웅덩이 %d" % i)

# 화면이 16:9 보다 넓거나 높아도 핏물이 1920×1080 에서 잘리지 않는다
func test_pool_reaches_past_the_base_screen():
	var area := Polygon2D.new()
	area.polygon = PackedVector2Array([Vector2(336, 372), Vector2(1584, 372), Vector2(1920, 555), Vector2(1920, 1080), Vector2(0, 1080), Vector2(0, 555)])
	area.add_to_group(BloodRain.FLOOR_GROUP)
	add_child_autofree(area)
	var r: BloodRain = load("res://Scenes/performances/blood_rain.tscn").instantiate()
	add_child_autofree(r)
	r.time = 6.0
	var p: PackedVector2Array = r.get_node("Pool").polygon
	for at: Vector2 in [Vector2(2200, 900), Vector2(900, 1190), Vector2(2200, 1190), Vector2(-100, 900), Vector2(960, 600)]:
		assert_true(Geometry2D.is_point_in_polygon(at, p), str(at))
	for at: Vector2 in [Vector2(100, 380), Vector2(1900, 380), Vector2(2200, 400)]:
		assert_false(Geometry2D.is_point_in_polygon(at, p), "바닥 밖 " + str(at))

# 앞쪽 구석의 바위·통을 뺀 바닥이면, 화면 밖으로 이어도 그 구석은 채우지 않는다
func test_cut_corners_stay_empty_when_widened():
	var area := Polygon2D.new()
	area.polygon = PackedVector2Array([Vector2(0, 500), Vector2(1920, 500), Vector2(1920, 850), Vector2(1500, 1080), Vector2(400, 1080), Vector2(0, 850)])
	area.add_to_group(BloodRain.FLOOR_GROUP)
	add_child_autofree(area)
	var r: BloodRain = load("res://Scenes/performances/blood_rain.tscn").instantiate()
	add_child_autofree(r)
	r.time = 6.0
	var p: PackedVector2Array = r.get_node("Pool").polygon
	for at: Vector2 in [Vector2(-100, 700), Vector2(2000, 700), Vector2(960, 1150)]:
		assert_true(Geometry2D.is_point_in_polygon(at, p), str(at))
	for at: Vector2 in [Vector2(50, 1050), Vector2(1870, 1050), Vector2(-100, 1000), Vector2(2000, 1000)]:
		assert_false(Geometry2D.is_point_in_polygon(at, p), "빼 둔 구석 " + str(at))
