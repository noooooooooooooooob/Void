extends GutTest
# 스테이지 지도 화면: 연결선, 현재 위치·커서 표시, 키보드·클릭으로 다음 노드 고르기.

const SCENE := "res://Scenes/ui/stage_map/stage_map.tscn"

func before_each():
	StageRun.end_run()
	StageRun.start_run(3)

func after_each():
	StageRun.end_run()

func _map() -> StageMap:
	var m: StageMap = load(SCENE).instantiate()
	add_child_autofree(m)
	return m

func _view_of(m: StageMap, node: StageNode) -> StageNodeView:
	for v in m.views:
		if v.node == node:
			return v
	return null

func _action(name: String) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = name
	e.pressed = true
	return e

func test_makes_a_view_per_node():
	var m := _map()
	assert_eq(m.views.size(), StageRun.progress.nodes.size())

func test_draws_a_visible_line_per_link():
	var m := _map()
	var links := 0
	for n in StageRun.progress.nodes:
		links += n.next.size()
	var lines := m.get_node("%Links").get_children().filter(func(c): return c is Line2D and c.visible)
	assert_gt(links, 0)
	assert_eq(lines.size(), links)

func test_start_node_shows_here_mark():
	var m := _map()
	var v := _view_of(m, StageRun.progress.current)
	assert_eq(v.state, StageNodeView.State.CURRENT)
	assert_true(v.get_node("%HereMark").visible)

func test_only_selected_node_shows_ring():
	var m := _map()
	var selected := StageRun.progress.selected()
	for v in m.views:
		assert_eq(v.get_node("%Ring").visible, v.node == selected)

func test_map_right_moves_the_ring():
	var m := _map()
	StageRun.progress.cursor = 0
	m.refresh()
	var before := StageRun.progress.selected()
	m._unhandled_input(_action("map_right"))
	var after := StageRun.progress.selected()
	assert_eq(after, StageRun.progress.choices()[1])
	assert_false(_view_of(m, before).get_node("%Ring").visible)
	assert_true(_view_of(m, after).get_node("%Ring").visible)
	m._unhandled_input(_action("map_left"))
	assert_eq(StageRun.progress.selected(), before)

func _keys(action: String) -> Array:
	return InputMap.action_get_events(action).map(func(e): return e.physical_keycode)

func test_map_left_and_right_actions():
	assert_true(InputMap.has_action("map_left"))
	assert_true(InputMap.has_action("map_right"))
	if InputMap.has_action("map_left") and InputMap.has_action("map_right"):
		assert_eq(_keys("map_left"), [KEY_A, KEY_LEFT])
		assert_eq(_keys("map_right"), [KEY_D, KEY_RIGHT])
	assert_false(InputMap.has_action("map_up"))
	assert_false(InputMap.has_action("map_down"))

func test_clicking_another_choice_only_moves_the_cursor():
	var m := _map()
	StageRun.progress.cursor = 0
	m.refresh()
	var other: StageNode = StageRun.progress.choices()[1]
	m._on_view_clicked(_view_of(m, other))
	assert_eq(StageRun.progress.selected(), other)
	assert_null(StageRun.progress.entering)

func test_clicking_a_locked_node_does_nothing():
	var m := _map()
	var before := StageRun.progress.selected()
	m._on_view_clicked(_view_of(m, StageRun.progress.nodes[-1]))
	assert_eq(StageRun.progress.selected(), before)
	assert_null(StageRun.progress.entering)

func test_coming_back_shows_progress():
	StageRun.progress.enter()
	StageRun.progress.complete()
	var m := _map()
	assert_eq(_view_of(m, StageRun.progress.nodes[0]).state, StageNodeView.State.CLEARED)
	assert_eq(_view_of(m, StageRun.progress.current).state, StageNodeView.State.CURRENT)

# --- 세로 배치·스크롤 ---

# 화면 크기를 정하고 마우스 입력을 넣을 수 있게 SubViewport 안에 지도를 연다
func _map_in(size: Vector2i) -> StageMap:
	var vp := SubViewport.new()
	vp.size = size
	add_child_autofree(vp)
	var m: StageMap = load(SCENE).instantiate()
	vp.add_child(m)
	return m

func _mouse_button(index: MouseButton, pos: Vector2, pressed: bool) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = index
	e.position = pos
	e.global_position = pos
	e.pressed = pressed
	return e

func test_later_floors_are_lower():
	var m := _map()
	for n in StageRun.progress.nodes:
		for next in n.next:
			assert_gt(m.cell_position(next).y, m.cell_position(n).y)
	assert_eq(m.cell_position(m.nodes[0]).x, 0.0)
	assert_eq(m.cell_position(m.nodes[-1]).x, 0.0)

func test_map_is_taller_than_screen():
	var m := _map()
	assert_eq(m.get_node("%Content").custom_minimum_size.y, 2300.0)

func test_opens_at_current():
	for n in StageRun.progress.nodes:
		if n.row == 6:
			StageRun.progress.current = n
			break
	var m := _map_in(Vector2i(1920, 1080))
	await wait_process_frames(3)
	var y := _view_of(m, StageRun.progress.current).get_global_rect().get_center().y
	assert_between(y, 0.0, 1080.0)
	assert_gt(m.get_node("%Scroll").scroll_vertical, 0)

func test_boss_is_visible_at_the_bottom():
	var m := _map_in(Vector2i(1920, 1080))
	await wait_process_frames(3)
	m.get_node("%Scroll").scroll_vertical = 99999
	await wait_process_frames(2)
	var rect := _view_of(m, m.nodes[-1]).get_global_rect()
	assert_between(rect.end.y, 0.0, 1080.0)

func test_map_centered_on_other_ratios():
	for size in [Vector2i(2580, 1080), Vector2i(1920, 1200)]:
		var m := _map_in(size)
		await wait_process_frames(3)
		var x := _view_of(m, m.nodes[0]).get_global_rect().get_center().x
		assert_almost_eq(x, size.x / 2.0, 10.0, str(size))

func test_wheel_over_node_scrolls():
	var m := _map_in(Vector2i(1920, 1080))
	await wait_process_frames(3)
	var pos := _view_of(m, m.nodes[0]).get_global_rect().get_center()
	m.get_viewport().push_input(_mouse_button(MOUSE_BUTTON_WHEEL_DOWN, pos, true), true)
	await wait_process_frames(2)
	assert_gt(m.get_node("%Scroll").scroll_vertical, 0)

func test_drag_scrolls_without_selecting():
	var m := _map_in(Vector2i(1920, 1080))
	await wait_process_frames(3)
	var before := StageRun.progress.selected()
	var from := Vector2(200, 600)
	m.get_viewport().push_input(_mouse_button(MOUSE_BUTTON_LEFT, from, true), true)
	# 조금씩 끌어도(소수 px) 잃어버리는 거리가 없어야 한다
	for i in 200:
		var move := InputEventMouseMotion.new()
		move.position = from + Vector2(0, -0.5 * (i + 1))
		move.global_position = move.position
		move.relative = Vector2(0, -0.5)
		move.button_mask = MOUSE_BUTTON_MASK_LEFT
		m.get_viewport().push_input(move, true)
	m.get_viewport().push_input(_mouse_button(MOUSE_BUTTON_LEFT, from + Vector2(0, -100), false), true)
	assert_almost_eq(float(m.get_node("%Scroll").scroll_vertical), 100.0, 1.0)
	assert_eq(StageRun.progress.selected(), before)
	assert_null(StageRun.progress.entering)

func _is_on_screen(m: StageMap, node: StageNode) -> bool:
	return Rect2(0, 0, 1920, 1080).encloses(_view_of(m, node).get_global_rect())

func test_choosing_by_key_scrolls_back_to_the_choice():
	for action in ["map_left", "map_right"]:
		var m := _map_in(Vector2i(1920, 1080))
		await wait_process_frames(3)
		m.get_node("%Scroll").scroll_vertical = 99999
		await wait_process_frames(2)
		assert_false(_is_on_screen(m, StageRun.progress.selected()), "미리 화면 밖이어야 한다")
		m._unhandled_input(_action(action))
		await wait_process_frames(2)
		assert_true(_is_on_screen(m, StageRun.progress.selected()), action)

func test_enter_on_an_unseen_room_only_scrolls_back():
	var m := _map_in(Vector2i(1920, 1080))
	await wait_process_frames(3)
	m.get_node("%Scroll").scroll_vertical = 99999
	await wait_process_frames(2)
	assert_true(m.scroll_back_if_hidden())
	await wait_process_frames(2)
	assert_true(_is_on_screen(m, StageRun.progress.selected()))
	assert_false(m.scroll_back_if_hidden(), "보이면 스크롤하지 않고 바로 실행한다")

func test_back_button_stays():
	var m := _map()
	assert_false(m.get_node("%Scroll").is_ancestor_of(m.get_node("%BackButton")))

func test_back_button_is_clickable_over_the_scroll():
	var m := _map()
	assert_gt(m.get_node("%BackButton").get_index(), m.get_node("%Scroll").get_index())

func test_new_kinds_have_names_and_colors():
	var m := _map()
	assert_eq(StageNodeView.KIND_KEYS.size(), StageNode.Kind.size())
	assert_eq(m.views[0].kind_colors.size(), StageNode.Kind.size())
	var names: Array = StageNodeView.KIND_KEYS.duplicate()
	assert_eq(names.find("UI_STAGE_KIND_REST"), StageNode.Kind.REST)
	assert_eq(names.find("UI_STAGE_KIND_ELITE"), StageNode.Kind.ELITE)

func test_locked_rooms_hide_the_lines_behind_them():
	var m := _map()
	var v := m.views[-1]
	assert_eq(v.state, StageNodeView.State.LOCKED)
	assert_eq(v.modulate.a, 1.0, "반투명이면 밑의 선이 글자 위로 비친다")
	# 앞으로 갈 방이 지나온 방보다 잘 보인다
	assert_gt(v.locked_modulate.get_luminance(), v.cleared_modulate.get_luminance())
