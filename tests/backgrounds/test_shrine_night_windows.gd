extends GutTest
# 산 신사 먼 누각의 창문 불빛 (설계 2026-12-25-shrine-night-windows-and-ambience-design.md)

var bg: Control
var mood: BattleMood
var windows: WindowLights

func before_each():
	bg = load("res://Scenes/backgrounds/mountain_shrine.tscn").instantiate()
	add_child_autofree(bg)
	mood = bg.get_node("BattleMood")
	mood.time_flows = false
	windows = bg.get_node("PeakWindows")
	bg.get_node("Rain").amount = 0.0

func _at(hour: float) -> float:
	mood.time_of_day = hour
	windows.refresh()
	return (windows.material as ShaderMaterial).get_shader_parameter(&"progress") if windows.visible else 0.0

func test_dark_by_day_and_lit_one_by_one_at_dusk():
	assert_eq(_at(12.0), 0.0)
	var early := _at(18.5)
	assert_between(early, 0.1, 0.6)
	assert_gt(_at(19.5), early)
	assert_eq(_at(23.0), 1.0)
	assert_eq(_at(7.0), 0.0)
	assert_eq(_at(22.0), 1.0, "낮에 숨은 뒤에도 다시 켜진다")

func test_rain_dims_the_windows():
	_at(22.0)
	var m := windows.material as ShaderMaterial
	assert_almost_eq(float(m.get_shader_parameter(&"strength")), 0.9, 0.001)
	assert_almost_eq(float(m.get_shader_parameter(&"glow")), 0.8, 0.001)
	bg.get_node("Rain").amount = 1.0
	windows.refresh()
	assert_almost_eq(float(m.get_shader_parameter(&"strength")), 0.45, 0.001)

func test_clouds_pass_in_front_of_the_windows():
	assert_eq(windows.get_index(), bg.get_node("Peaks").get_index() + 1)
	assert_lt(windows.get_index(), bg.get_node("CloudsFar").get_index())

# 불빛은 산 그림 위에만 있다 (허공에 뜬 창문이 없다)
func test_every_window_is_on_the_mountains():
	var peaks := (bg.get_node("Peaks") as TextureRect).texture.get_image()
	var map := windows.texture.get_image()
	assert_eq(map.get_size(), peaks.get_size())
	var lit := 0
	for y in map.get_height():
		for x in map.get_width():
			if map.get_pixel(x, y).r > 0.0:
				lit += 1
				assert_gt(peaks.get_pixel(x, y).a, 0.9)
	assert_between(lit, 50, 400)
