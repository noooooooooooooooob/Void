extends GutTest
# 탑다운 사무소 방: 한 칸씩 걷기, 막힌 칸, 물건 앞에서 쓰기, 모든 물건에 갈 수 있는지, 이름표와 사람이 씬 노드인지.

const SCENE := preload("res://Scenes/ui/office_screen/office_room.tscn")
const WAYS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
const BOARD := 0
const JOURNAL := 6

func _room() -> OfficeRoom:
	var r: OfficeRoom = SCENE.instantiate()
	r.step_time = 0.01
	add_child_autofree(r)
	return r

func _use_key() -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_E
	e.pressed = true
	return e

func _prop(r: OfficeRoom, panel: int) -> OfficeProp:
	return r.props().filter(func(p): return p.panel_index == panel)[0]

# 그 물건 옆의 걸을 수 있는 칸에 주인공을 세우고 물건 쪽을 보게 한다
func _face(r: OfficeRoom, panel: int) -> OfficeProp:
	for y in r.grid().y:
		for x in r.grid().x:
			for way in WAYS:
				var p := r.prop_at(Vector2i(x, y) + way)
				if p and p.panel_index == panel and not r.is_blocked(Vector2i(x, y)):
					r.cell = Vector2i(x, y)
					assert_false(r.walk(way), "물건 쪽으로는 못 걷는다")
					return p
	return null

func test_walks_one_cell_and_ignores_input_until_arrived():
	var r := _room()
	var from := r.cell
	watch_signals(r)
	assert_true(r.walk(Vector2i.LEFT))
	assert_signal_emit_count(r, "walked", 1)
	assert_eq(r.cell, from + Vector2i.LEFT)
	assert_false(r.walk(Vector2i.LEFT), "걷는 중에는 무시")
	await wait_seconds(0.1)
	assert_true(r.walk(Vector2i.LEFT))

func test_starts_in_front_of_the_request_board():
	var r := _room()
	assert_eq(r.near_prop().panel_index, BOARD)
	assert_eq(r.props().filter(func(p): return p.tag and p.tag.near), [_prop(r, BOARD)], "바라보는 물건의 이름표 하나만 켜진다")

func test_walls_and_props_block_but_turn():
	var r := _room()
	assert_true(r.is_blocked(Vector2i(-1, 3)))
	assert_true(r.is_blocked(Vector2i(0, 0)), "벽")
	var prop := _face(r, JOURNAL)
	assert_same(r.prop_at(r.cell + r.facing), prop)
	assert_same(r.near_prop(), prop)
	assert_true(prop.tag.near)

func test_use_key_opens_the_faced_prop_only():
	var r := _room()
	watch_signals(r)
	r.walk(Vector2i.LEFT)
	await wait_seconds(0.1)
	assert_null(r.near_prop(), "빈 바닥을 보고 있다")
	r._unhandled_input(_use_key())
	assert_signal_not_emitted(r, "prop_used")
	var prop := _face(r, JOURNAL)
	r.enabled = false
	r._unhandled_input(_use_key())
	assert_signal_not_emitted(r, "prop_used")
	assert_false(prop.tag.near, "보드가 열려 있으면 표시도 끈다")
	r.enabled = true
	r._unhandled_input(_use_key())
	assert_signal_emitted_with_parameters(r, "prop_used", [JOURNAL])

func test_every_usable_prop_can_be_reached():
	var r := _room()
	var seen := {r.cell: true}
	var queue := [r.cell]
	var found := {}
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in WAYS:
			var n: Vector2i = c + d
			var prop := r.prop_at(n)
			if prop and prop.panel_index >= 0:
				found[prop.panel_index] = true
			if not r.is_blocked(n) and not seen.has(n):
				seen[n] = true
				queue.append(n)
	assert_eq(found.size(), 7)

func test_everything_in_the_room_is_a_scene_node():
	var r: OfficeRoom = SCENE.instantiate()
	var before := r.find_children("*", "", true, false).map(func(n): return str(r.get_path_to(n)))
	add_child_autofree(r)
	assert_eq(r.find_children("*", "", true, false).map(func(n): return str(r.get_path_to(n))), before)

func test_people_stand_in_the_room_and_block_their_cells():
	var r := _room()
	var people := r.get_node("%People")
	assert_true(people.y_sort_enabled, "아래쪽에 선 사람이 앞에 그려진다")
	assert_eq(people.get_children().map(func(p): return str(p.name)), ["Holt", "Wes", "Ines", "Hero"])
	var cells := {}
	for p: AnimatedSprite2D in people.get_children():
		assert_true(p.is_playing(), p.name)
		assert_eq(p.position, r.foot_of(r.cell_of(p.position)), "%s 의 발이 칸 자리에 있다" % p.name)
		assert_eq(p.position, p.position.snapped(Vector2.ONE * UiInk.DOT), "%s 가 도트 격자에 맞는다" % p.name)
		cells[r.cell_of(p.position)] = true
		assert_eq(r.is_blocked(r.cell_of(p.position)), p.name != "Hero", p.name)
	assert_eq(cells.size(), 4)

func test_clicking_a_name_tag_uses_the_object():
	var r := _room()
	watch_signals(r)
	_prop(r, 2).tag.pressed.emit()
	assert_signal_emitted_with_parameters(r, "prop_used", [2])
	r.enabled = false
	_prop(r, 2).tag.pressed.emit()
	assert_signal_emit_count(r, "prop_used", 1)

# 이름표만이 아니라 물건 그림 어디를 눌러도 된다
func test_the_whole_object_can_be_clicked():
	var r := _room()
	for p in r.props():
		if p.tag == null:
			assert_eq(p.panel_index, -1, "%s: 여는 것이 있으면 이름표도 있다" % p.name)
			continue
		var to_tag: Transform2D = p.tag.get_global_transform().affine_inverse()
		assert_true(p.tag._has_point(to_tag * p.get_global_rect().get_center()), p.name)
		assert_true(p.tag._has_point(p.tag.size / 2), p.name)
		assert_false(p.tag._has_point(to_tag * (p.get_global_rect().position - Vector2(60, 60))), p.name)

func test_near_tag_keeps_its_middle_and_shows_the_key():
	var r := _room()
	var tag := _prop(r, 3).tag
	var middle := tag.get_global_rect().get_center().x
	assert_null(tag.icon)
	tag.near = true
	await wait_physics_frames(1)
	assert_not_null(tag.icon, "E 글쇠")
	assert_almost_eq(tag.get_global_rect().get_center().x, middle, 2.0)
	tag.near = false
	await wait_physics_frames(1)
	assert_null(tag.icon)
	assert_almost_eq(tag.get_global_rect().get_center().x, middle, 2.0)

func test_tag_count_badge():
	var r := _room()
	var tag := _prop(r, BOARD).tag
	tag.count = 3
	assert_true(tag.get_node("%Badge").visible)
	assert_eq(tag.get_node("%Count").text, "3")
	tag.count = 0
	assert_false(tag.get_node("%Badge").visible)

# --- 직원에게 말 걸기 ---

func _staff(r: OfficeRoom) -> Array:
	return r.get_node("%People").get_children().filter(func(p): return p.line_key != "")

func test_clicking_staff_makes_them_talk_for_a_while():
	var r := _room()
	var bubble: SpeechBubble = r.get_node("%Speech")
	assert_false(bubble.visible)
	assert_eq(_staff(r).size(), 3)
	for p in _staff(r):
		p.get_node("%Click").pressed.emit()
		assert_true(bubble.visible)
		assert_eq(bubble.get_node("%PlainName").text, tr(p.name_key))
		assert_eq(bubble.get_node("%PlainText").text, tr(p.line_key))
		assert_ne(tr(p.line_key), p.line_key, "번역이 있어야 함")
	r.get_node("%SpeechTimer").timeout.emit()
	assert_false(bubble.visible)

func test_staff_do_not_talk_behind_a_board():
	var r := _room()
	_staff(r)[0].get_node("%Click").pressed.emit()
	r.enabled = false
	assert_false(r.get_node("%Speech").visible)
	_staff(r)[0].get_node("%Click").pressed.emit()
	assert_false(r.get_node("%Speech").visible)

func test_staff_outline_only_while_pointed_at():
	var r := _room()
	var p: OfficePerson = _staff(r)[0]
	p.get_node("%Click").mouse_entered.emit()
	assert_true(p.get_node("%Outline").visible)
	p.get_node("%Click").mouse_exited.emit()
	assert_false(p.get_node("%Outline").visible)
	assert_false(r.get_node("%Hero").get_node("%Click").visible, "주인공은 누를 수 없다")

func test_real_mouse_reaches_staff():
	var view := SubViewport.new()
	view.size = Vector2i(1920, 1080)
	add_child_autofree(view)
	var s: OfficeScreen = load("res://Scenes/ui/office_screen/office_screen.tscn").instantiate()
	view.add_child(s)
	await wait_physics_frames(2)
	var r: OfficeRoom = s.get_node("%Room")
	for p in _staff(r):
		var at: Vector2 = p.get_global_transform_with_canvas() * Vector2(0, -25)
		for down in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = down
			e.position = at
			e.global_position = at
			view.push_input(e, true)
		assert_eq(r.get_node("%Speech/%PlainName").text, tr(p.name_key))
