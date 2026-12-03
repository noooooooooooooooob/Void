extends GutTest

const K := StageNode.Kind

func _progress(seed_value := 3) -> StageProgress:
	return StageProgress.new(StageGenerator.new(seed_value).generate())

func test_starts_at_start_node():
	var p := _progress()
	assert_eq(p.current.kind, K.START)
	assert_true(p.current.cleared)
	assert_null(p.entering)
	assert_false(p.is_finished())

func test_choices_are_sorted_by_column():
	for s in range(1, 51):
		var p := _progress(s)
		while not p.is_finished():
			var c := p.choices()
			assert_eq(c.size(), p.current.next.size())
			for i in range(1, c.size()):
				assert_gt(c[i].column, c[i - 1].column, "seed %d" % s)
			p.enter()
			p.complete()

func test_first_selection_is_nearest_center():
	for s in range(1, 51):
		var p := _progress(s)
		var nearest := 99.0
		for n in p.choices():
			nearest = minf(nearest, absf(n.x_offset()))
		assert_eq(absf(p.selected().x_offset()), nearest, "seed %d" % s)

func test_move_cursor_clamps():
	var p := _progress()
	var c := p.choices()
	p.move_cursor(-99)
	assert_eq(p.selected(), c[0])
	p.move_cursor(-1)
	assert_eq(p.selected(), c[0])
	p.move_cursor(99)
	assert_eq(p.selected(), c[-1])
	p.move_cursor(1)
	assert_eq(p.selected(), c[-1])

func test_select_only_reachable_nodes():
	var p := _progress()
	var boss: StageNode = p.nodes[-1]
	assert_false(p.select(boss))
	var left: StageNode = p.choices()[0]
	assert_true(p.select(left))
	assert_eq(p.selected(), left)

func test_enter_then_complete_moves_forward():
	var p := _progress()
	var target := p.selected()
	assert_eq(p.enter(), target)
	assert_eq(p.entering, target)
	p.complete()
	assert_eq(p.current, target)
	assert_true(target.cleared)
	assert_null(p.entering)
	assert_eq(p.choices(), StageProgress.sorted_by_column(target.next))

func test_cursor_after_complete_prefers_nearest_column():
	for s in range(1, 51):
		var p := _progress(s)
		while not p.is_finished():
			p.enter()
			p.complete()
			if p.choices().is_empty():
				break
			var nearest := 99.0
			for n in p.choices():
				nearest = minf(nearest, absf(n.x_offset() - p.current.x_offset()))
			assert_eq(absf(p.selected().x_offset() - p.current.x_offset()), nearest, "seed %d" % s)

func test_walk_to_boss_finishes():
	var p := _progress()
	var kinds := []
	while not p.is_finished():
		kinds.append(p.enter().kind)
		p.complete()
	assert_eq(kinds.size(), 9)
	assert_eq(kinds[0], K.BATTLE)
	assert_eq(kinds[4], K.SHOP)
	assert_eq(kinds[7], K.REST)
	assert_eq(kinds[8], K.BOSS)
	assert_true(p.choices().is_empty())
	assert_null(p.selected())
	assert_null(p.enter())

func test_complete_without_enter_does_nothing():
	var p := _progress()
	var start := p.current
	p.complete()
	assert_eq(p.current, start)
