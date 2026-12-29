extends GutTest
# 전투 화면의 ★ 궁극기 버튼: 궁극기가 있는 아군만, 쓸 수 있을 때만 눌리고 한 번 쓰면 꺼진다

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

func _button(u: BattleUnit) -> Button:
	return s._rows[u].get_node("%UltimateButton")

func test_shown_only_for_units_with_ultimate():
	assert_true(_button(hong).visible)
	assert_true(_button(hong).disabled, "아직 혈안이 아님")
	assert_string_contains(_button(hong).tooltip_text, "핏빛 비")
	assert_false(_button(s.session.battle.units[1]).visible)
	for u in s.session.battle.units:
		if u.side == BattleTypes.Side.ENEMY:
			assert_false(_button(u).visible)

func test_press_plays_and_changes_weather_once():
	s.session.battle.apply_status(hong, load("res://statuses/data/hyeoran.tres"), 0, hong)
	s.session.changed.emit()
	assert_false(_button(hong).disabled)
	_button(hong).pressed.emit()
	var q: PerformanceQueue = s.get_node("%PerformanceQueue")
	assert_not_null(q.current_performance())
	assert_true(_button(hong).disabled)
	assert_eq((s.get_node("%WeatherIcon") as WeatherIcon).weather.id, "rain", "결과 전")
	await wait_for_signal(q.drained, 8.0)
	assert_eq((s.get_node("%WeatherIcon") as WeatherIcon).weather.id, "blood_rain")
	assert_true(s.get_node("%WeatherIcon").visible)
	assert_true(_button(hong).disabled, "전투에 한 번")
	assert_true(q.layer.get_children().any(func(n): return n is BloodRain), "비가 남는다")
	# 다른 날씨로 바뀌면 남은 핏빛 비도 걷힌다
	s.session.battle.set_weather(load("res://weather/clear.tres"))
	s.session.changed.emit()
	await wait_process_frames(2)
	assert_false(q.layer.get_children().any(func(n): return n is BloodRain))
