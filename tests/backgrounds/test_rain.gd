extends GutTest
# 비(Rain): 세기·색·흐린 정도를 인스펙터에서 조절. 세기 0 이면 아무것도 안 바뀐다 (설계 2026-12-22-rain-design.md)

const SHRINE := "res://Scenes/backgrounds/mountain_shrine.tscn"

var bg: Control
var rain: Rain
var mood: BattleMood
var wet: WetFloor


func before_each():
	bg = load(SHRINE).instantiate()
	add_child_autofree(bg)
	rain = bg.get_node("Rain")
	mood = bg.get_node("BattleMood")
	wet = bg.get_node("WetFloor")
	mood.time_flows = false
	mood.time_of_day = 10.0
	rain.amount = 0.0


func _dark() -> Color:
	return (mood.get_node("Darkness") as CanvasModulate).color


func _param(node: String, key: StringName):
	return ((rain.get_node(node) as CanvasItem).material as ShaderMaterial).get_shader_parameter(key)


func test_part_default_is_off_and_shrine_rains_lightly():
	var part: Rain = load("res://Scenes/backgrounds/parts/rain.tscn").instantiate()
	assert_eq(part.amount, 0.0)
	part.free()
	var fresh: Node = load(SHRINE).instantiate()
	assert_almost_eq((fresh.get_node("Rain") as Rain).amount, 0.3, 0.001, "사용자 결정")
	fresh.free()


func test_zero_amount_changes_nothing():
	assert_false(rain.visible)
	assert_eq(_dark(), mood.darkness)
	assert_eq(mood.current_shadow_color(), mood.shadow_color)
	assert_almost_eq(wet.current_wetness(), wet.wetness, 0.0001)
	assert_eq((bg.get_node("Sun") as CanvasItem).modulate.a, 1.0)


func test_drawn_right_after_wet_floor():
	assert_eq(rain.get_index(), wet.get_index() + 1)
	assert_gt((rain.get_node("Near") as CanvasItem).z_index, 1, "가까운 비는 유닛 앞")


func test_amount_controls_density_and_wetness():
	rain.amount = 0.3
	assert_true(rain.visible)
	var light: float = _param("Far", &"density")
	assert_gt(light, 0.0)
	assert_almost_eq(wet.current_wetness(), lerpf(wet.wetness, 1.0, 0.6), 0.0001)
	rain.amount = 1.0
	assert_gt(float(_param("Far", &"density")), light)
	assert_gt(float(_param("Near", &"density")), 0.0)
	assert_almost_eq(wet.current_wetness(), 1.0, 0.0001)
	assert_ne(wet.wetness, 1.0, "저장되는 평소 값은 안 바뀜")


func test_rain_color_reaches_streaks_and_splash():
	rain.amount = 0.5
	rain.rain_color = Color(1, 0, 0, 0.5)
	for n in ["Far", "Near", "Splash"]:
		var c: Color = _param(n, &"tint")
		assert_eq(Color(c.r, c.g, c.b), Color(1, 0, 0), n)
		assert_gt(c.a, 0.0, n)


func test_gloom_darkens_and_can_be_turned_off():
	rain.amount = 1.0
	rain.gloom = 1.0
	assert_lt(_dark().get_luminance(), mood.darkness.get_luminance())
	assert_lt(mood.current_shadow_color().a, mood.shadow_color.a)
	assert_almost_eq((bg.get_node("Sun") as CanvasItem).modulate.a, 0.0, 0.001)
	rain.gloom = 0.0
	assert_eq(_dark(), mood.darkness)


func test_gloom_color_tints():
	rain.amount = 1.0
	rain.gloom = 1.0
	rain.gloom_color = Color(1, 0.2, 0.2)
	assert_gt(_dark().r, _dark().b)


# 시각이 흘러 프리셋이 다시 들어가도 흐린 색이 풀리지 않는다 (시험판에서 겪은 문제)
func test_gloom_survives_time_change():
	rain.amount = 1.0
	mood.time_of_day = 22.0
	assert_lt(_dark().get_luminance(), mood.darkness.get_luminance())


func test_removed_rain_restores():
	rain.amount = 1.0
	bg.remove_child(rain)
	assert_eq(_dark(), mood.darkness)
	assert_almost_eq(wet.current_wetness(), wet.wetness, 0.0001)
	rain.free()


func test_grid_matches_covered_pixel_art():
	assert_eq(Rain.grid_for(Vector2(1920, 1080)), Vector2(640, 360))
	assert_eq(Rain.grid_for(Vector2(1920, 1200)), Vector2(576, 360))


# 젖은 바닥이 없는 배경에서는 튀는 물방울만 빠진다
func test_no_wet_floor_hides_splash_only():
	bg.remove_child(wet)
	rain.amount = 0.5
	assert_false((rain.get_node("Splash") as CanvasItem).visible)
	assert_true((rain.get_node("Far") as CanvasItem).visible)
	wet.free()
