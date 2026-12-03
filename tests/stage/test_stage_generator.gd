extends GutTest
# 슬더스식 지도 생성 규칙 (2026-12-03). 규칙은 seed 1 ~ 200 의 지도 모두에서 확인한다.

const K := StageNode.Kind
const RANDOM_FLOORS := [2, 3, 4, 6, 7]

func _gen(seed_value: int) -> Array[StageNode]:
	return StageGenerator.new(seed_value).generate()

func _floor(nodes: Array[StageNode], row: int) -> Array:
	return nodes.filter(func(n): return n.row == row)

func test_shape():
	for s in range(1, 201):
		var nodes := _gen(s)
		assert_eq(nodes[0].kind, K.START)
		assert_eq(nodes[0].row, 0)
		assert_eq(nodes[-1].kind, K.BOSS)
		assert_eq(nodes[-1].row, 9)
		for row in range(1, 9):
			var rooms := _floor(nodes, row)
			assert_between(rooms.size(), 2, 4, "seed %d floor %d" % [s, row])
			# 왼쪽부터, 겹치지 않게
			for i in rooms.size():
				assert_between(rooms[i].column, 0, 3)
				if i > 0:
					assert_gt(rooms[i].column, rooms[i - 1].column, "seed %d floor %d" % [s, row])

func test_links():
	for s in range(1, 201):
		var nodes := _gen(s)
		assert_eq(nodes[0].next.size(), _floor(nodes, 1).size(), "seed %d" % s)
		for n in nodes.slice(1, -1):
			assert_true(nodes.any(func(p): return n in p.next), "seed %d incoming" % s)
			if n.row == 8:
				assert_eq(n.next.size(), 1)
				assert_eq(n.next[0], nodes[-1])
				continue
			assert_gt(n.next.size(), 0, "seed %d dead end" % s)
			for m in n.next:
				assert_eq(m.row, n.row + 1)
				assert_lte(absi(m.column - n.column), 1, "seed %d" % s)

func test_no_crossing():
	for s in range(1, 201):
		var nodes := _gen(s)
		for row in range(1, 8):
			for a in _floor(nodes, row):
				for b in _floor(nodes, row):
					if a.column >= b.column:
						continue
					for x in a.next:
						for y in b.next:
							assert_false(x.column > y.column, "seed %d floor %d crossing" % [s, row])

func test_fixed_floors():
	for s in range(1, 201):
		for n in _gen(s).slice(1, -1):
			match n.row:
				1: assert_eq(n.kind, K.BATTLE, "seed %d" % s)
				5: assert_eq(n.kind, K.SHOP, "seed %d" % s)
				8: assert_eq(n.kind, K.REST, "seed %d" % s)
				_: assert_ne(n.kind, K.SHOP, "seed %d floor %d" % [s, n.row])

func test_special_floors():
	for s in range(1, 201):
		var nodes := _gen(s)
		for n in nodes:
			if n.kind == K.ELITE or n.kind == K.REST:
				assert_gte(n.row, 4, "seed %d" % s)
			if n.row == 7:
				assert_ne(n.kind, K.REST, "seed %d" % s)
		assert_true(nodes.any(func(n): return n.kind == K.ELITE), "seed %d has no elite" % s)

func test_no_repeat_and_siblings():
	for s in range(1, 201):
		for n in _gen(s):
			for m in n.next:
				if n.kind == K.ELITE or n.kind == K.REST:
					assert_ne(m.kind, n.kind, "seed %d floor %d repeats" % [s, n.row])
			if n.next.is_empty() or n.next[0].row not in RANDOM_FLOORS:
				continue
			for kind in [K.EVENT, K.ELITE, K.REST]:
				var same := n.next.filter(func(m): return m.kind == kind)
				assert_lte(same.size(), 1, "seed %d floor %d siblings" % [s, n.row])

func test_all_random_kinds_appear():
	# 비율이 0 이 되는 실수를 잡는다: 200 장을 합치면 이벤트·엘리트·휴식·전투가 무작위 층에 모두 나온다
	var seen := {}
	for s in range(1, 201):
		for n in _gen(s):
			if n.row in RANDOM_FLOORS:
				seen[n.kind] = seen.get(n.kind, 0) + 1
	for kind in [K.BATTLE, K.EVENT, K.ELITE, K.REST]:
		assert_gt(seen.get(kind, 0), 0, "kind %d" % kind)
	assert_gt(seen.get(K.BATTLE, 0), seen.get(K.EVENT, 0))

func _signature(nodes: Array[StageNode]) -> Array:
	return nodes.map(func(n): return [n.kind, n.cell(), n.next.map(func(m): return m.cell())])

func test_same_seed_same_map():
	assert_eq(_signature(_gen(7)), _signature(_gen(7)))
	assert_ne(_signature(_gen(7)), _signature(_gen(8)))

func test_is_battle():
	assert_true(StageNode.new(K.ELITE, 0, 4).is_battle())
	assert_false(StageNode.new(K.REST, 0, 4).is_battle())

func test_x_offset_is_measured_from_center():
	assert_eq(StageNode.new(K.START, 0, 0).x_offset(), 0.0)
	assert_eq(StageNode.new(K.BOSS, 0, 9).x_offset(), 0.0)
	assert_eq(StageNode.new(K.BATTLE, 0, 1).x_offset(), -1.5)
	assert_eq(StageNode.new(K.BATTLE, 3, 1).x_offset(), 1.5)
