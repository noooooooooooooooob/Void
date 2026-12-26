extends GutTest
# 전투 날씨 (설계 2026-12-27): 날씨가 양쪽 모두에게 걸리고, 바꾸면 앞 날씨가 남지 않는다.

const S := BattleTypes.Stat

func _battle(weather: WeatherData) -> Battle:
	var b := BattleSession.new(load("res://battles/test_battle.tres"), [], 1).battle
	b.base_weather = weather
	return b

func _weather(id: String) -> WeatherData:
	return load("res://weather/%s.tres" % id)

func _weather_ids(u: BattleUnit) -> Array:
	return u.statuses.map(func(i): return i.data.id).filter(func(id): return id.begins_with("weather_"))

# 날씨 없이 시작한 같은 전투와 유닛마다 비교한다: check.call(날씨 유닛, 맑은 유닛)
func _each_pair(id: String, check: Callable) -> void:
	var plain := _battle(null)
	var b := _battle(_weather(id))
	plain.start_battle()
	b.start_battle()
	var sides := {}
	for i in b.units.size():
		sides[b.units[i].side] = true
		check.call(b.units[i], plain.units[i])
	assert_eq(sides.size(), 2, "양쪽 편을 다 봤다")

func test_rain_lowers_attack():
	_each_pair("rain", func(u, p):
		# 기본 공격만 10% 줄고 장비의 고정 보너스는 그대로
		var gear: int = p.get_stat(S.ATTACK) - u.data.attack
		assert_eq(u.get_stat(S.ATTACK), floori(u.data.attack * 0.9) + gear))

func test_fog_lowers_gained_block():
	var b := _battle(_weather("fog"))
	b.start_battle()
	for u in b.units:
		var before := u.block
		b.add_block(u, 10)
		assert_eq(u.block, before + 8)

func test_wind_lowers_move():
	_each_pair("wind", func(u, p): assert_eq(u.get_stat(S.MOVE), p.get_stat(S.MOVE) - 1))

func test_heat_lowers_healing():
	_each_pair("heat", func(u, _p): assert_eq(u.status_sum(&"heal_received_percent"), -20.0))
	var b := _battle(_weather("heat"))
	b.start_battle()
	var u := b.units[0]
	u.hp = 10
	b.heal(u, 10)
	assert_eq(u.hp, 18)

func test_clear_and_none_change_nothing():
	for w in [null, _weather("clear")]:
		var b := _battle(w)
		b.start_battle()
		for u in b.units:
			assert_eq(_weather_ids(u), [])

func test_set_weather_replaces_previous():
	var b := _battle(_weather("rain"))
	b.start_battle()
	var seen := []
	b.events.subscribe(BattleTypes.Event.WEATHER_CHANGED, func(e): seen.append(e.source))
	b.set_weather(_weather("fog"))
	b.set_weather(_weather("fog"))
	assert_eq(seen, [_weather("fog")], "같은 날씨는 바뀐 것이 아니다")
	assert_eq(b.weather, _weather("fog"))
	assert_eq(b.base_weather, _weather("rain"), "처음 날씨는 기억해 둔다")
	for u in b.units:
		assert_eq(_weather_ids(u), ["weather_fog"])

# 날씨를 바꾸는 도중의 반응이 또 날씨를 바꾸면, 앞 날씨가 다 바뀐 뒤 차례로 바뀐다 (상태가 섞이지 않는다)
func test_change_during_change_waits_its_turn():
	for event in [BattleTypes.Event.STATUS_REMOVED, BattleTypes.Event.STATUS_APPLIED]:
		var b := _battle(_weather("rain"))
		b.start_battle()
		var asked := [false]
		var seen := []
		b.events.subscribe(event, func(_e):
			if not asked[0]:
				asked[0] = true
				b.set_weather(_weather("heat")))
		b.events.subscribe(BattleTypes.Event.WEATHER_CHANGED, func(e): seen.append(e.source))
		b.set_weather(_weather("fog"))
		assert_eq(b.weather, _weather("heat"))
		assert_eq(seen, [_weather("fog"), _weather("heat")])
		for u in b.units:
			assert_eq(_weather_ids(u), ["weather_heat"])

# 전투를 시작하며 처음 날씨를 거는 도중에도 같다
func test_change_while_starting_waits_its_turn():
	var b := _battle(_weather("rain"))
	var asked := [false]
	b.events.subscribe(BattleTypes.Event.STATUS_APPLIED, func(e):
		if not asked[0] and e.source and e.source.id == "weather_rain":
			asked[0] = true
			b.set_weather(_weather("heat")))
	b.start_battle()
	assert_true(asked[0])
	assert_eq(b.weather, _weather("heat"))
	for u in b.units:
		assert_eq(_weather_ids(u), ["weather_heat"])

func test_dead_unit_is_skipped():
	var b := _battle(_weather("rain"))
	b.start_battle()
	var dead := b.living(BattleTypes.Side.ENEMY)[0]
	b.lose_hp(dead, 99999)
	assert_false(dead.alive)
	b.set_weather(_weather("fog"))
	assert_null(dead.get_status("weather_fog"))

func test_immunity_does_not_block_or_spend():
	var b := _battle(_weather("rain"))
	b.start_battle()
	var u := b.units[0]
	b.apply_status(u, load("res://statuses/data/immune.tres"), 2, u)
	b.set_weather(_weather("fog"))
	assert_not_null(u.get_status("weather_fog"))
	assert_eq(u.stacks_of("immune"), 2)

func test_next_battle_starts_from_base():
	var b := _battle(_weather("rain"))
	b.start_battle()
	b.set_weather(_weather("fog"))
	b.start_battle()
	assert_eq(b.weather, _weather("rain"))
	for u in b.units:
		assert_eq(_weather_ids(u), ["weather_rain"])

# 이름·설명이 두 언어 모두 있고 상태는 화면 칸에 숨는다
func test_weather_data_is_complete():
	for id in ["clear", "rain", "fog", "wind", "heat"]:
		var w := _weather(id)
		assert_eq(w.id, id)
		for lang in ["ko", "en"]:
			assert_ne(w.name_loc.get(lang, ""), "", id)
			assert_ne(w.description_loc.get(lang, ""), "", id)
		assert_almost_eq(w.rain, 0.3 if id == "rain" else 0.0, 0.0001)
		for st in w.ally_statuses + w.enemy_statuses:
			assert_true(st.hidden, id)
			assert_eq(st.tag, BattleTypes.StatusTag.PASSIVE)
