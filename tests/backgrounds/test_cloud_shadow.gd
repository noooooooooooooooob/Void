extends GutTest
# 구름 그림자(CloudShadow): 낮에만 바닥·유닛 위로 지나간다 (설계 2026-12-23-cloud-shadow-design.md)

var bg: Control
var mood: BattleMood
var rain: Rain
var shadow: CloudShadow


func before_each():
	bg = load("res://Scenes/backgrounds/mountain_shrine.tscn").instantiate()
	add_child_autofree(bg)
	mood = bg.get_node("BattleMood")
	mood.time_flows = false
	rain = bg.get_node("Rain")
	shadow = bg.get_node("CloudShadow")


func _weather(hour: float, rain_amount: float) -> void:
	mood.time_of_day = hour
	rain.amount = rain_amount
	shadow._process(0.0)


func _param(key: StringName):
	return (shadow.material as ShaderMaterial).get_shader_parameter(key)


func test_clear_noon_uses_chosen_strength():
	_weather(12.0, 0.0)
	assert_true(shadow.visible)
	assert_almost_eq(_param(&"strength"), 0.48, 0.001, "사용자 결정")
	assert_almost_eq(_param(&"speed"), 0.05, 0.001, "사용자 결정")
	assert_almost_eq(_param(&"cover"), 0.44, 0.001, "사용자 결정")


func test_fades_at_dusk_and_gone_at_night():
	_weather(17.8, 0.0)
	assert_between(_param(&"strength"), 0.01, 0.47)
	_weather(23.0, 0.0)
	assert_false(shadow.visible)


func test_rain_keeps_the_shadow_unless_cut():
	for rain_amount in [0.0, 0.3, 1.0]:
		_weather(12.0, rain_amount)
		assert_true(shadow.visible)
		assert_almost_eq(_param(&"strength"), 0.48, 0.001, "비가 와도 같은 진하기 (사용자 결정)")
	shadow.rain_cut = 0.5
	assert_almost_eq(_param(&"strength"), 0.24, 0.001)
	shadow.rain_cut = 1.0
	assert_false(shadow.visible)


func test_inspector_values_reach_shader():
	_weather(12.0, 0.0)
	shadow.amount = 0.8
	shadow.speed = 0.2
	shadow.cover = 0.3
	assert_almost_eq(_param(&"strength"), 0.8, 0.001)
	assert_almost_eq(_param(&"speed"), 0.2, 0.001)
	assert_almost_eq(_param(&"cover"), 0.3, 0.001)
	shadow.amount = 0.0
	assert_false(shadow.visible)


func test_covers_units_ignores_light_and_mouse():
	assert_eq(shadow.z_index, 3)
	assert_eq(shadow.light_mask, 0)
	assert_eq(shadow.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_not_null(_param(&"depth_map"))


# 배경 그림은 화면을 꽉 채우게 잘린다. 넓은 화면에서도 뎁스맵이 그림과 같은 자리에 맞아야 한다
func test_depth_map_follows_cropped_art():
	assert_eq(CloudShadow.visible_part(Vector2(1920, 1080), Vector2(640, 360)), Vector2.ONE)
	assert_almost_eq(CloudShadow.visible_part(Vector2(2560, 1080), Vector2(640, 360)), Vector2(1.0, 0.75), Vector2.ONE * 0.001)
	assert_almost_eq(CloudShadow.visible_part(Vector2(1920, 1200), Vector2(640, 360)), Vector2(0.9, 1.0), Vector2.ONE * 0.001)
	assert_eq(CloudShadow.visible_part(Vector2.ZERO, Vector2(640, 360)), Vector2.ONE)


func test_fills_the_whole_background():
	var holder := Control.new()
	holder.size = Vector2(2592, 1080)
	add_child_autofree(holder)
	bg.reparent(holder, false)
	await wait_process_frames(2)
	assert_eq(shadow.size, holder.size)
	assert_almost_eq(_param(&"visible_part"), Vector2(1.0, 0.7407), Vector2.ONE * 0.001)
