extends GutTest
# 빗소리·천둥소리 (설계 2026-12-24-weather-sound-design.md)

var bg: Control
var rain: Rain
var bolt: Lightning
var _old_flash: bool
var _old_effects: float


func before_each():
	_old_flash = GameSettings.screen_flash
	_old_effects = StageRun.sound.effects
	GameSettings.screen_flash = true
	StageRun.sound.effects = 1.0
	bg = load("res://Scenes/backgrounds/mountain_shrine.tscn").instantiate()
	add_child_autofree(bg)
	rain = bg.get_node("Rain")
	bolt = bg.get_node("Lightning")
	rain.set_process(false)
	bolt.set_process(false)
	rain.amount = 0.3


func after_each():
	GameSettings.screen_flash = _old_flash
	StageRun.sound.effects = _old_effects


func _rain_volume() -> float:
	rain._process(10.0)
	var p: AudioStreamPlayer = rain.get_node("Sound")
	return p.volume_linear if p.playing else 0.0


func test_rain_loops_and_follows_amount():
	assert_true((rain.get_node("Sound").stream as AudioStreamOggVorbis).loop)
	var light := _rain_volume()
	rain.amount = 1.0
	var heavy := _rain_volume()
	assert_gt(light, 0.0)
	assert_gt(heavy, light)
	rain.amount = 0.0
	assert_eq(_rain_volume(), 0.0)


func test_rain_fades_in():
	rain._process(0.1)
	var first: float = rain.get_node("Sound").volume_linear
	assert_lt(first, _rain_volume() * 0.5)


func test_effects_volume_is_respected():
	StageRun.sound.effects = 0.5
	var half := _rain_volume()
	StageRun.sound.effects = 1.0
	assert_almost_eq(half, _rain_volume() * 0.5, 0.001)
	StageRun.sound.effects = 0.0
	assert_eq(_rain_volume(), 0.0)


func test_thunder_comes_after_the_flash():
	var p: AudioStreamPlayer = bolt.get_node("Thunder")
	bolt.strike()
	bolt._process(0.4)
	assert_false(p.playing, "번쩍인 바로 다음엔 아직")
	bolt._process(2.2)
	assert_true(p.playing)


# 빨리 울리면 가까운 천둥(크게), 늦으면 먼 천둥(작게)
func test_near_and_far_thunder():
	var p: AudioStreamPlayer = bolt.get_node("Thunder")
	bolt._thunder(Lightning.THUNDER_FROM)
	var near := [p.stream, p.volume_linear]
	bolt._thunder(Lightning.THUNDER_TO)
	assert_ne(p.stream, near[0])
	assert_lt(p.volume_linear, near[1])
	assert_false((p.stream as AudioStreamOggVorbis).loop)


func test_no_thunder_when_rain_stops_or_flash_is_off():
	var p: AudioStreamPlayer = bolt.get_node("Thunder")
	bolt.strike()
	bolt._process(0.1)
	rain.amount = 0.0
	bolt._process(0.1)
	rain.amount = 0.3
	bolt._process(3.0)
	assert_false(p.playing, "비가 그치면 취소")
	bolt.strike()
	GameSettings.screen_flash = false
	bolt._process(3.0)
	assert_false(p.playing)
