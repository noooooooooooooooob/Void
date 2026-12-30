extends GutTest
# 전투 화면 왼쪽 아래의 궁극기 버튼: 궁극기가 있는 아군의 차례에만 보이고, 쓸 수 있으면 등불색. 못 쓸 때 누르면 까닭을 알린다

const HY := "res://entities/units/hongyeon/hongyeon.tres"
var s: BattleScreen
var hong: BattleUnit

func before_each():
	var data: BattleData = load("res://battles/test_battle.tres").duplicate()
	var slots: Array[BattleSlot] = []
	for i in 2:
		var u: UnitData = load(HY).duplicate() if i == 0 else UnitData.new()
		u.speed_min = 900 - i
		u.speed_max = 900 - i
		var slot := BattleSlot.new()
		slot.unit = u
		slot.cell = Vector2i(3, i)
		slots.append(slot)
	data.allies = slots
	s = load("res://Scenes/ui/battle_screen/battle_screen.tscn").instantiate()
	s.enemy_delay = 0.0
	s.shield_effect = null
	s.battle_data = data
	s.test_weather = load("res://weather/rain.tres")
	add_child_autofree(s)
	hong = s.session.battle.units[0]

func _button() -> Button:
	return s.get_node("%UltimateButton")

func _usable() -> bool:
	return _button().theme_type_variation == &"LampSmallButton"

func _toast() -> String:
	var toast: Control = s.get_node("%Toast")
	return toast.get_node("%Text").text if toast.visible else ""

func test_shown_only_for_units_with_ultimate():
	assert_eq(s.session.active, hong)
	assert_true(_button().visible)
	assert_false(_usable(), "아직 혈안이 아님")
	assert_string_contains(_button().tooltip_text, "핏빛 비")
	s.press_end_turn()
	assert_eq(s.session.active, s.session.battle.units[1])
	assert_false(_button().visible, "궁극기가 없는 아군")

func test_press_before_it_is_ready_tells_when():
	_button().pressed.emit()
	assert_false(hong.ultimate_used)
	assert_string_contains(_toast(), "혈안(레벨 4)이 되면")
	assert_false(_toast().contains("\n"), "설명의 첫 줄만")

func test_press_after_use_tells_it_is_used():
	hong.ultimate_used = true
	s.session.changed.emit()
	assert_false(_usable())
	_button().pressed.emit()
	assert_eq(_toast(), tr("UI_BATTLE_ULTIMATE_USED"))

func test_press_plays_and_changes_weather_once():
	s.session.battle.apply_status(hong, load("res://statuses/data/hyeoran.tres"), 0, hong)
	s.session.changed.emit()
	assert_true(_usable())
	_button().pressed.emit()
	var q: PerformanceQueue = s.get_node("%PerformanceQueue")
	assert_not_null(q.current_performance())
	assert_false(_usable())
	assert_eq(s.get_node("%WeatherIcon").weather.id, "rain", "결과 전")
	await wait_for_signal(q.drained, 8.0)
	assert_eq(s.get_node("%WeatherIcon").weather.id, "blood_rain")
	assert_true(s.get_node("%WeatherIcon").visible)
	assert_false(_usable(), "전투에 한 번")
	assert_true(q.layer.get_children().any(func(n): return n is BloodRain), "비가 남는다")
	# 다른 날씨로 바뀌면 남은 핏빛 비도 걷힌다
	s.session.battle.set_weather(load("res://weather/clear.tres"))
	s.session.changed.emit()
	await wait_process_frames(2)
	assert_false(q.layer.get_children().any(func(n): return n is BloodRain))
