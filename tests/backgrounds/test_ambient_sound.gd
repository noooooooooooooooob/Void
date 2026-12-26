extends GutTest
# 산 신사의 바람·먼 폭포·종소리 (설계 2026-12-25-shrine-night-windows-and-ambience-design.md)

var bg: Control
var ambient: AmbientSound
var _old_effects: float

func before_each():
	_old_effects = StageRun.sound.effects
	StageRun.sound.effects = 1.0
	bg = load("res://Scenes/backgrounds/mountain_shrine.tscn").instantiate()
	add_child_autofree(bg)
	ambient = bg.get_node("AmbientSound")
	ambient.set_process(false)
	bg.get_node("Rain").amount = 0.0

func after_each():
	StageRun.sound.effects = _old_effects

func _volume(player: String) -> float:
	ambient._process(10.0)
	var p: AudioStreamPlayer = ambient.get_node(player)
	return p.volume_linear if p.playing else 0.0

func test_wind_and_waterfall_loop_but_bell_rings_once():
	assert_true(ambient.get_node("Wind").stream.loop)
	assert_true(ambient.get_node("Waterfall").stream.loop)
	assert_false(ambient.get_node("Bell").stream.loop)

func test_rain_covers_wind_and_waterfall():
	for n in ["Wind", "Waterfall"]:
		bg.get_node("Rain").amount = 0.0
		var dry := _volume(n)
		bg.get_node("Rain").amount = 1.0
		assert_almost_eq(_volume(n), dry * 0.4, 0.001, n)

func test_effects_volume_is_respected():
	assert_gt(_volume("Wind"), 0.0)
	StageRun.sound.effects = 0.0
	assert_eq(_volume("Wind"), 0.0)
	assert_eq(_volume("Waterfall"), 0.0)

func test_bell_rings_now_and_then():
	var bell: AudioStreamPlayer = ambient.get_node("Bell")
	ambient._bell_left = 1.0
	ambient._process(0.5)
	assert_false(bell.playing)
	ambient._process(0.6)
	assert_true(bell.playing)
	assert_between(ambient._bell_left, ambient.bell_every.x, ambient.bell_every.y)

func test_bell_stays_silent_when_effects_are_off():
	StageRun.sound.effects = 0.0
	ambient._bell_left = 0.1
	ambient._process(0.2)
	assert_false(ambient.get_node("Bell").playing)
