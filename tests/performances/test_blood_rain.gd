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
	await wait_frames(3)
	assert_gt(r.time, 5.7)

func test_uses_floor_area_of_background():
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([Vector2(0, 500), Vector2(900, 500), Vector2(900, 900), Vector2(0, 900)])
	p.add_to_group(BloodRain.FLOOR_GROUP)
	add_child_autofree(p)
	r.position = Vector2(400, 600)
	r.reset_floor()
	assert_eq(r.floor_polygon()[0], Vector2(-400, -100))
