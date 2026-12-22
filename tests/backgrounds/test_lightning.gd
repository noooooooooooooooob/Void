extends GutTest
# 번개(Lightning): 비가 올 때만, 정한 간격으로. 설정에서 번쩍임을 끄면 안 친다 (설계 2026-12-23-lightning-design.md)

var bg: Control
var mood: BattleMood
var rain: Rain
var bolt: Lightning
var _old_flash: bool


func before_each():
	_old_flash = GameSettings.screen_flash
	GameSettings.screen_flash = true
	bg = load("res://Scenes/backgrounds/mountain_shrine.tscn").instantiate()
	add_child_autofree(bg)
	mood = bg.get_node("BattleMood")
	mood.time_flows = false
	mood.time_of_day = 22.0
	rain = bg.get_node("Rain")
	rain.amount = 0.3
	bolt = bg.get_node("Lightning")
	bolt.set_process(false)  # 시간은 테스트가 직접 흘린다


func after_each():
	GameSettings.screen_flash = _old_flash


func _dark() -> Color:
	return (mood.get_node("Darkness") as CanvasModulate).color


func _power() -> float:
	return ((bolt.get_node("Bolt") as CanvasItem).material as ShaderMaterial).get_shader_parameter(&"power")


func test_shrine_values():
	assert_almost_eq(bolt.flash, 0.3, 0.001, "사용자 결정")
	assert_eq(bolt.min_interval, 20.0)
	assert_eq(bolt.max_interval, 40.0)
	assert_lt(bolt.get_index(), bg.get_node("Peaks").get_index(), "줄기는 봉우리 뒤")


func test_strike_flashes_then_returns_to_normal():
	var before := _dark()
	bolt.strike()
	bolt._process(0.01)
	assert_gt(_dark().b, before.b)
	assert_gt(_power(), 0.9)
	assert_true(bolt.get_node("Bolt").visible)
	bolt._process(Lightning.DURATION)
	assert_eq(_dark(), before)
	assert_false(bolt.get_node("Bolt").visible)


func test_strikes_within_interval():
	for i in 20:
		bolt._schedule()
		assert_between(bolt._wait, 20.0, 40.0)
	bolt._process(19.9)
	assert_false(bolt.is_striking())
	bolt._process(20.2)
	assert_true(bolt.is_striking())


func test_no_strike_without_rain():
	rain.amount = 0.0
	bolt._process(100.0)
	assert_false(bolt.is_striking())


func test_setting_off_stops_even_mid_strike():
	var before := _dark()
	bolt.strike()
	bolt._process(0.01)
	GameSettings.screen_flash = false
	bolt._process(0.01)
	assert_eq(_dark(), before)
	assert_false(bolt.is_striking())
	bolt._process(100.0)
	assert_false(bolt.is_striking())


func test_flash_survives_time_change():
	bolt.strike()
	bolt._process(0.01)
	var lit := _dark()
	mood.time_of_day = 22.001
	assert_almost_eq(_dark().b, lit.b, 0.01)


# 광과민 배려: 1초 안에 밝아지는 횟수는 두 번뿐
func test_only_two_flashes_per_strike():
	var ups := 0
	var last := 0.0
	for i in 200:
		var v := Lightning.envelope(i * 0.01)
		if v > last + 0.2:
			ups += 1
		last = v
	assert_eq(ups, 2)
	assert_eq(Lightning.envelope(-0.1), 0.0)
	assert_eq(Lightning.envelope(Lightning.DURATION), 0.0)
