extends GutTest
# 전투 화면의 날씨 (2026-12-27): 아이콘, 산 신사의 비, 전투 중 바뀜, 다시 하기.

const SCREEN := "res://Scenes/ui/battle_screen/battle_screen.tscn"
const SHRINE := "res://Scenes/backgrounds/mountain_shrine.tscn"
const PerfBuild := preload("res://tests/performances/test_card_performance.gd")

func after_each():
	StageRun.end_run()

func _w(id: String) -> WeatherData:
	return load("res://weather/%s.tres" % id) if id != "" else null

# 의뢰의 전투 칸으로 들어온 화면. id 가 비면 날씨가 없는 의뢰
func _stage_screen(id: String) -> BattleScreen:
	var req := RequestData.new()
	req.background = load(SHRINE)
	if id != "":
		req.weathers = [_w(id)]
	StageRun.start_request(req, 3)
	for n in StageRun.progress.nodes:
		if n.kind == StageNode.Kind.BATTLE:
			StageRun.progress.entering = n
	return _open(null, null)

# F6 시험 전투 화면. 배경은 산 신사 (비 0.3 이 저장돼 있음)
func _test_screen(weather: WeatherData) -> BattleScreen:
	var data: BattleData = load("res://battles/test_battle.tres").duplicate()
	data.background = load(SHRINE)
	return _open(data, weather)

func _open(data: BattleData, weather: WeatherData) -> BattleScreen:
	var s: BattleScreen = load(SCREEN).instantiate()
	s.enemy_delay = 0.0
	s.shield_effect = null  # 쉴드 막이 끝나길 기다리지 않고 바로 결과를 본다 (쉴드는 test_battle_screen_shield.gd)
	if data:
		s.battle_data = data
	s.test_weather = weather
	add_child_autofree(s)
	return s

func _icon(s: BattleScreen) -> WeatherIcon:
	return s.get_node("%WeatherIcon")

func _rain(s: BattleScreen) -> float:
	return (s.get_node("%BackgroundLayer").find_children("*", "Rain", true, false)[0] as Rain).amount

func test_icon_shows_stage_weather():
	var s := _stage_screen("rain")
	assert_true(_icon(s).visible)
	assert_eq(_icon(s).weather, _w("rain"))
	assert_almost_eq(_rain(s), 0.3, 0.0001)

func test_no_weather_hides_icon():
	var s := _stage_screen("")
	assert_false(_icon(s).visible)
	assert_almost_eq(_rain(s), 0.0, 0.0001)

func test_test_battle_uses_test_weather():
	var s := _test_screen(_w("fog"))
	assert_eq(_icon(s).weather, _w("fog"))
	assert_almost_eq(_rain(s), 0.0, 0.0001)
	assert_not_null(s.session.battle.units[0].get_status("weather_fog"))

func test_test_battle_without_weather_keeps_background_rain():
	var s := _test_screen(null)
	assert_false(_icon(s).visible)
	assert_almost_eq(_rain(s), 0.3, 0.0001)

func test_change_updates_icon_rain_and_log():
	var s := _stage_screen("rain")
	s.session.battle.set_weather(_w("clear"))
	s.session.changed.emit()
	assert_eq(_icon(s).weather, _w("clear"))
	assert_almost_eq(_rain(s), 0.0, 0.0001)
	assert_string_contains(s.get_node("%Log").text, "날씨가 바뀌었다: 맑음")

func test_status_row_does_not_show_weather():
	var s := _stage_screen("rain")
	for u in s._rows:
		for icon in s._rows[u].find_children("*", "StatusIcon", true, false):
			assert_false(icon.data.id.begins_with("weather_"))

func test_restart_returns_to_first_weather():
	for id in ["rain", ""]:
		var s := _test_screen(_w(id))
		s.session.battle.set_weather(_w("clear"))
		s.session.changed.emit()
		assert_almost_eq(_rain(s), 0.0, 0.0001)
		s.restart()
		assert_eq(_icon(s).weather, _w(id))
		assert_almost_eq(_rain(s), 0.3, 0.0001)

# 카드 연출 도중에 바뀌면 그 연출의 결과가 보일 때 같이 바뀐다
func test_change_inside_a_card_waits_for_results():
	var perf: CardPerformance = PerfBuild.build([[0.1, "hit", []], [0.2, "show_results", []]], 0.3)
	var ps := PackedScene.new()
	ps.pack(perf)
	perf.free()
	var d := DamageEffect.new()
	d.percent = 100
	var card := CardData.new()
	card.attack_type = "melee"
	card.effects.assign([d])
	card.performance = ps
	var hero := UnitData.new()
	hero.speed_min = 10
	hero.speed_max = 10
	hero.deck.assign([card, card, card, card, card])
	var foe := UnitData.new()
	foe.speed_min = 1
	foe.speed_max = 1
	var data := BattleData.new()
	data.background = load(SHRINE)
	for pair in [[data.allies, hero], [data.enemies, foe]]:
		var slot := BattleSlot.new()
		slot.unit = pair[1]
		slot.cell = Vector2i(3, 1)
		pair[0].append(slot)
	var s := _open(data, _w("rain"))
	var battle := s.session.battle
	battle.events.subscribe(BattleTypes.Event.DAMAGE_TAKEN, func(_e): battle.set_weather(_w("fog")))
	s.select_card(0)
	s.select_card(0)
	assert_eq(battle.weather, _w("fog"))
	assert_eq(_icon(s).weather, _w("rain"), "연출이 끝나기 전")
	assert_almost_eq(_rain(s), 0.3, 0.0001)
	await wait_for_signal(s.get_node("%PerformanceQueue").drained, 2.0)
	assert_eq(_icon(s).weather, _w("fog"))
	assert_almost_eq(_rain(s), 0.0, 0.0001)

func test_change_to_none_leaves_a_log_line():
	var s := _stage_screen("rain")
	s.session.battle.set_weather(null)
	s.session.changed.emit()
	assert_false(_icon(s).visible)
	assert_string_contains(s.get_node("%Log").text, "날씨가 걷혔다")

# 아이콘 위에서 오른쪽 클릭해도 고른 것이 취소된다 (화면의 우클릭 규칙)
func test_right_click_over_icon_still_cancels():
	var s := _stage_screen("rain")
	await wait_process_frames(2)
	s.toggle_bag()
	assert_true(s.get_node("%BagPanel").visible)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_RIGHT
	e.pressed = true
	e.position = _icon(s).get_global_transform_with_canvas() * (_icon(s).size / 2.0)
	e.global_position = e.position
	get_viewport().push_input(e, true)
	assert_false(s.get_node("%BagPanel").visible)
	assert_ne(_icon(s).mouse_filter, Control.MOUSE_FILTER_IGNORE, "툴팁은 그대로 떠야 한다")

# 날씨를 바꾸는 궁극기: 연출의 clear_weather 키에 지금 날씨의 비와 아이콘이 걷힌다
func test_performance_clears_weather():
	var s := _test_screen(_w("rain"))
	s.get_node("%PerformanceQueue").weather_clear.emit(0.1)
	assert_almost_eq(_rain(s), 0.3, 0.05, "서서히")
	await wait_seconds(0.25)
	assert_eq(_rain(s), 0.0)
	assert_false(_icon(s).visible)

func test_restart_brings_weather_back_after_clear():
	var s := _test_screen(_w("rain"))
	for wait in [0.02, 0.25]:  # 걷히는 도중, 다 걷힌 뒤
		s.get_node("%PerformanceQueue").weather_clear.emit(0.1)
		await wait_seconds(wait)
		s.restart()
		await wait_seconds(0.2)
		assert_almost_eq(_rain(s), 0.3, 0.0001)
		assert_true(_icon(s).visible)
		assert_eq(_icon(s).modulate.a, 1.0)
