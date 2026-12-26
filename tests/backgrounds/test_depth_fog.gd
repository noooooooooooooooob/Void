extends GutTest
# 깊이 안개(BattleMood.depth_fog): 바닥이 있는 배경 그림을 멀수록 공기 색으로 섞는다. 유닛엔 안 건다 (설계 2026-12-23-depth-fog-design.md)

const SCENES := {
	"res://Scenes/backgrounds/mountain_shrine.tscn": "Terrace",
	"res://Scenes/backgrounds/shrine_garden.tscn": "NearLayer",
}

const MAPS := {
	"res://Scenes/backgrounds/mountain_shrine.tscn": "res://Art/backgrounds/battle/mountain_shrine/mountain_shrine_4_terrace_depth.png",
	"res://Scenes/backgrounds/shrine_garden.tscn": "res://Art/backgrounds/battle/shrine_garden_near_depth.png",
}


func _bg(path: String) -> Control:
	var bg: Control = load(path).instantiate()
	add_child_autofree(bg)
	(bg.get_node("BattleMood") as BattleMood).time_flows = false
	return bg


func _param(n: Node, key: StringName):
	return ((n as CanvasItem).material as ShaderMaterial).get_shader_parameter(key)


func test_both_shrines_use_fog():
	for path in SCENES:
		var bg := _bg(path)
		var floor_layer: Node = bg.get_node(SCENES[path])
		# 사용자 결정: 산 신사는 원본 그림이 더 또렷하게 보이도록 절반 (2026-12-24)
		var want := 0.12 if path.ends_with("mountain_shrine.tscn") else 0.25
		assert_almost_eq((bg.get_node("BattleMood") as BattleMood).depth_fog, want, 0.001, "사용자 결정")
		assert_almost_eq(_param(floor_layer, &"amount"), want, 0.001, path)
		assert_lt(_param(floor_layer, &"far_y"), _param(floor_layer, &"near_y"))


func test_color_follows_time_of_day():
	for path in SCENES:
		var bg := _bg(path)
		var mood: BattleMood = bg.get_node("BattleMood")
		var floor_layer: Node = bg.get_node(SCENES[path])
		mood.time_of_day = 12.0
		var day: Color = _param(floor_layer, &"haze")
		mood.time_of_day = 0.0
		assert_ne(_param(floor_layer, &"haze"), day)
		if not bg.has_node("Rain"):
			assert_eq(_param(floor_layer, &"haze"), mood.haze_color)


func test_amount_can_be_turned_off():
	var bg := _bg("res://Scenes/backgrounds/shrine_garden.tscn")
	(bg.get_node("BattleMood") as BattleMood).depth_fog = 0.0
	assert_eq(_param(bg.get_node("NearLayer"), &"amount"), 0.0)


func test_bad_targets_are_skipped():
	var bg := _bg("res://Scenes/backgrounds/shrine_garden.tscn")
	var paths: Array[NodePath] = [^"", ^"../Nope", ^"../GroundFog", ^"../NearLayer"]
	(bg.get_node("BattleMood") as BattleMood).depth_targets = paths
	assert_almost_eq(_param(bg.get_node("NearLayer"), &"amount"), 0.25, 0.001)


func test_depth_maps_match_the_art():
	for path in SCENES:
		var layer := _bg(path).get_node(SCENES[path]) as TextureRect
		assert_true(_param(layer, &"use_depth_map"), path)
		var map: Texture2D = _param(layer, &"depth_map")
		assert_eq(map.resource_path, MAPS[path])
		assert_eq(map.get_size(), layer.texture.get_size())


func test_garden_depth_map_orders_near_to_far():
	var img: Image = load("res://Art/backgrounds/battle/shrine_garden_near_depth.png").get_image()
	var v := func(x: int, y: int) -> float: return img.get_pixel(x, y).r
	var lantern: float = v.call(47, 150)
	var tree: float = v.call(60, 90)
	var torii: float = v.call(490, 130)
	var fence: float = v.call(190, 180)
	assert_gt(lantern, tree)
	assert_gt(tree, torii)
	assert_gt(torii, fence)
	assert_gt(v.call(320, 350), v.call(320, 210), "바닥은 앞(아래)이 더 가까움")


# 사용자 결정 (산 신사): 석등은 선 자리의 바닥과 같은 거리, 바닥은 안쪽으로 갈수록 더 멀게
func test_mountain_shrine_lanterns_stand_on_the_floor():
	var img: Image = load(MAPS["res://Scenes/backgrounds/mountain_shrine.tscn"]).get_image()
	var v := func(x: int, y: int) -> int: return img.get_pixel(x, y).r8
	for lamp in [Vector2i(47, 160), Vector2i(600, 160)]:
		assert_almost_eq(v.call(lamp.x, lamp.y), v.call(320, 204), 6, "석등 = 발밑 바닥")
	assert_gt(v.call(47, 160), v.call(90, 172), "석등이 뒤 난간보다 가깝다")
	assert_gt(v.call(47, 160), v.call(60, 90), "석등이 나무보다 가깝다")
	assert_gt(v.call(60, 90), v.call(490, 130), "나무가 토리이보다 가깝다")
	assert_gt(v.call(490, 130), v.call(190, 180), "토리이가 뒤 난간보다 가깝다")


func test_mountain_shrine_floor_recedes():
	var img: Image = load(MAPS["res://Scenes/backgrounds/mountain_shrine.tscn"]).get_image()
	var old: Image = load("res://Art/backgrounds/battle/shrine_garden_near_depth.png").get_image()
	var before := 0
	for y in range(195, 360):
		var d := img.get_pixel(320, y).r8
		assert_true(d >= before - 1, "줄 %d: 아래로 갈수록 가깝다 (받은 그림의 잡음 1단계는 봐줌)" % y)
		before = maxi(before, d)
	assert_almost_eq(old.get_pixel(320, 195).r8 - img.get_pixel(320, 195).r8, 40, 3, "안쪽 끝은 더 멀게")
	assert_eq(img.get_pixel(320, 340).r8, old.get_pixel(320, 340).r8, "가까운 바닥은 그대로")


# 산 신사 낮: 먼 산의 공기 색·흐림도 절반, 공용 낮 프리셋은 그대로 (사용자 결정 2026-12-24)
func test_mountain_shrine_day_is_clearer():
	var bg := _bg("res://Scenes/backgrounds/mountain_shrine.tscn")
	var mood := bg.get_node("BattleMood") as BattleMood
	mood.time_of_day = 12.0
	assert_almost_eq(mood.haze_amount, 0.12, 0.001)
	assert_almost_eq(mood.haze_blur, 0.75, 0.001)
	assert_almost_eq((load("res://moods/time_of_day/day.tres") as TimeOfDayPreset).haze_amount, 0.25, 0.001)
