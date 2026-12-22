extends GutTest
# 깊이 안개(BattleMood.depth_fog): 바닥이 있는 배경 그림을 멀수록 공기 색으로 섞는다. 유닛엔 안 건다 (설계 2026-12-23-depth-fog-design.md)

const SCENES := {
	"res://Scenes/backgrounds/mountain_shrine.tscn": "Terrace",
	"res://Scenes/backgrounds/shrine_garden.tscn": "NearLayer",
}


func _bg(path: String) -> Control:
	var bg: Control = load(path).instantiate()
	add_child_autofree(bg)
	(bg.get_node("BattleMood") as BattleMood).time_flows = false
	return bg


func _param(n: Node, key: StringName):
	return ((n as CanvasItem).material as ShaderMaterial).get_shader_parameter(key)


func test_both_shrines_use_light_fog():
	for path in SCENES:
		var bg := _bg(path)
		var floor_layer: Node = bg.get_node(SCENES[path])
		assert_almost_eq((bg.get_node("BattleMood") as BattleMood).depth_fog, 0.12, 0.001, "사용자 결정")
		assert_almost_eq(_param(floor_layer, &"amount"), 0.12, 0.001, path)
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
	assert_almost_eq(_param(bg.get_node("NearLayer"), &"amount"), 0.12, 0.001)
