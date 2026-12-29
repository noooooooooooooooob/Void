extends GutTest
# 큰 칸 공허 지도 만들기: 칸 수·종류·이웃·구역·핵 둘레.

const K := StageNode.Kind
const SEEDS := 50

func _count(nodes: Array[StageNode], kind: StageNode.Kind) -> int:
	return nodes.filter(func(n): return n.kind == kind).size()

func test_always_same_cells_and_kind_counts():
	for s in range(1, SEEDS + 1):
		var nodes := StageGenerator.new(s).generate()
		assert_eq(nodes.size(), 25)
		var counts := {K.START: 1, K.BATTLE: 6, K.EVENT: 3, K.SHOP: 2, K.BOSS: 1, K.REST: 3, K.ELITE: 2, K.CRYSTAL: 3, K.LOOT: 4}
		for kind in counts:
			assert_eq(_count(nodes, kind), counts[kind], "seed %d %s" % [s, K.keys()[kind]])

func test_fixed_cells_never_move():
	for s in range(1, SEEDS + 1):
		for n in StageGenerator.new(s).generate():
			if StageGenerator.LAYOUT[n.cell] in StageGenerator.FIXED_KINDS:
				assert_eq(n.kind, StageGenerator.LAYOUT[n.cell], "seed %d %s" % [s, n.cell])

func test_core_is_ringed_by_battles():
	for s in range(1, SEEDS + 1):
		var nodes := StageGenerator.new(s).generate()
		for n in nodes:
			if n.kind == K.BOSS:
				assert_eq(n.links.size(), 6)
				for i in n.links:
					assert_true(nodes[i].kind in [K.BATTLE, K.ELITE], "seed %d" % s)

func test_links_go_both_ways_and_reach_everything():
	var nodes := StageGenerator.new(3).generate()
	var seen := {0: true}
	var queue := [0]
	while not queue.is_empty():
		var i: int = queue.pop_front()
		for j in nodes[i].links:
			assert_true(i in nodes[j].links)
			if not seen.has(j):
				seen[j] = true
				queue.append(j)
	assert_eq(seen.size(), 25)

func test_zones():
	var nodes := StageGenerator.new(3).generate()
	var zones := {}
	for n in nodes:
		zones[n.zone] = zones.get(n.zone, 0) + 1
		if n.kind == K.CRYSTAL:
			assert_eq(n.zone, StageGenerator.CRYSTAL_CELLS[n.cell])
	assert_eq(zones[""], 1, "공허핵만 구역이 없다")
	for zone in StageGenerator.CRYSTAL_CELLS.values():
		assert_gte(zones[zone], 6, zone)

func test_loot_is_half_lamp_half_shards():
	for s in range(1, SEEDS + 1):
		var lamps := StageGenerator.new(s).generate().filter(func(n): return n.kind == K.LOOT and n.gives_lamp)
		assert_eq(lamps.size(), 2)

func _kinds(s: int) -> Array:
	return StageGenerator.new(s).generate().map(func(n): return n.kind)

func test_seed_repeats_and_seeds_differ():
	assert_eq(_kinds(7), _kinds(7))
	var different := false
	for s in range(8, 20):
		different = different or _kinds(s) != _kinds(7)
	assert_true(different)

# --- 날씨 (2026-12-27): 전투 칸마다 의뢰의 날씨 목록에서 하나 ---

func _weathers() -> Array[WeatherData]:
	return [load("res://weather/clear.tres"), load("res://weather/rain.tres"), load("res://weather/fog.tres")]

func test_battle_cells_get_a_listed_weather():
	var seen := {}
	for s in range(1, 21):
		for n in StageGenerator.new(s).generate(_weathers()):
			if n.is_battle():
				assert_true(n.weather in _weathers(), "seed %d %s" % [s, n.cell])
				seen[n.weather] = true
			else:
				assert_null(n.weather)
	assert_eq(seen.size(), 3, "목록의 날씨가 모두 나온다")

func test_weather_repeats_with_seed():
	var pick := func(): return StageGenerator.new(7).generate(_weathers()).map(func(n): return n.weather)
	assert_eq(pick.call(), pick.call())

func test_weather_does_not_change_the_map():
	for s in range(1, 21):
		var shape := func(nodes): return nodes.map(func(n): return [n.kind, n.gives_lamp])
		assert_eq(shape.call(StageGenerator.new(s).generate(_weathers())), shape.call(StageGenerator.new(s).generate()))

func test_no_list_means_no_weather():
	for n in StageGenerator.new(3).generate():
		assert_null(n.weather)
