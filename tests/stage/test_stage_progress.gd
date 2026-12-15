extends GutTest
# 공허 지도 위 진행: 걷기·등불·잠식, 멈추는 칸, 물러나기, 정화, 성공.

const K := StageNode.Kind

func _progress(lamp := 7) -> StageProgress:
	return StageProgress.new(StageGenerator.new(3).generate(), lamp)

func _find(p: StageProgress, kind: StageNode.Kind, zone := "") -> int:
	for i in p.nodes.size():
		if p.nodes[i].kind == kind and (zone == "" or p.nodes[i].zone == zone):
			return i
	return -1

func _cell(p: StageProgress, cell: Vector2i) -> int:
	for i in p.nodes.size():
		if p.nodes[i].cell == cell:
			return i
	return -1

# 수호자를 이긴 결정 위에 세운다
func _beat_guardian(p: StageProgress, zone: String) -> void:
	p.at = _find(p, K.CRYSTAL, zone)
	p.enter()
	p.complete()

func test_starts_at_entrance():
	var p := _progress()
	assert_eq(p.current().kind, K.START)
	assert_true(p.current().cleared)
	assert_eq(p.lamp, 7)
	assert_null(p.enter(), "입구에서는 할 일이 없다")
	assert_false(p.is_finished())

func test_only_neighbors_reachable_at_first():
	var p := _progress()
	var expected := p.current().links.duplicate()
	expected.sort()
	assert_eq(p.reachable(), expected)

func test_fog_shows_neighbors_crystals_and_core():
	var p := _progress()
	for i in p.nodes.size():
		var near: bool = i == p.at or i in p.current().links
		assert_eq(p.is_known(i), near or p.nodes[i].kind in [K.CRYSTAL, K.BOSS], str(p.nodes[i].cell))

func test_uncleared_cell_stops_the_route():
	var p := _progress()
	var mid := _cell(p, Vector2i(-2, 2))
	var beyond := _cell(p, Vector2i(-2, 1))
	p.step(mid)
	assert_false(p.route_to(beyond).is_empty(), "바로 옆은 갈 수 있다")
	p.retreat()
	assert_true(p.route_to(beyond).is_empty(), "안 끝낸 칸을 지나갈 수 없다")
	p.nodes[mid].cleared = true
	assert_eq(p.route_to(beyond), [mid, beyond] as Array[int])

func test_step_uses_lamp_then_erosion():
	var p := _progress(1)
	var next := p.current().links[0]
	var start := p.at
	p.step(next)
	assert_eq([p.lamp, p.erosion], [0, 0])
	p.step(start)
	assert_eq([p.lamp, p.erosion], [0, 1])

func test_retreat_goes_back_without_refund():
	var p := _progress()
	var start := p.at
	p.step(p.current().links[0])
	p.retreat()
	assert_eq(p.at, start)
	assert_eq(p.lamp, 6)

func test_enter_then_complete_clears():
	var p := _progress()
	p.at = _find(p, K.BATTLE)
	var node := p.enter()
	assert_eq(node, p.current())
	assert_eq(p.entering, node)
	p.complete()
	assert_true(node.cleared)
	assert_null(p.entering)
	assert_null(p.enter(), "끝낸 칸은 다시 열지 않는다")

func test_complete_without_enter_does_nothing():
	var p := _progress()
	var at := p.at
	p.complete()
	assert_eq(p.at, at)

func test_crystal_needs_guardian_then_purify():
	var p := _progress()
	p.at = _find(p, K.CRYSTAL, "west")
	p.purify(3)
	assert_false(p.is_purified("west"), "수호자를 이기기 전엔 안 된다")
	_beat_guardian(p, "west")
	assert_true(p.can_purify())
	assert_false(p.current().cleared)
	assert_true(p.current().is_open(), "미뤄 두고 지나갈 수 있다")
	var left := p.battles_left("west")
	assert_gt(left, 0)
	p.purify(3)
	assert_true(p.is_purified("west"))
	assert_false(p.can_purify())
	assert_eq(p.lamp, 10)
	assert_eq(p.battles_left("west"), 0)
	assert_gt(p.battles_left("east") + p.battles_left("north"), 0, "다른 구역은 그대로")

func test_purified_zone_is_free_and_known():
	var p := _progress()
	_beat_guardian(p, "west")
	p.purify(0)
	for i in p.nodes.size():
		if p.nodes[i].zone == "west":
			assert_true(p.is_known(i))
			assert_eq(p.lamp_cost(i), 0)
	assert_false(p.route_to(_find(p, K.BOSS)).is_empty(), "정화하면 공허핵까지 길이 열린다")

func test_every_zone_opens_the_core():
	for zone in StageGenerator.CRYSTAL_CELLS.values():
		var p := _progress()
		_beat_guardian(p, zone)
		p.purify(0)
		var boss := _find(p, K.BOSS)
		assert_true(p.nodes[boss].links.any(func(i): return p.nodes[i].cleared), zone)

func test_boss_finishes():
	var p := _progress()
	p.at = _find(p, K.BOSS)
	p.enter()
	p.complete()
	assert_true(p.is_finished())
