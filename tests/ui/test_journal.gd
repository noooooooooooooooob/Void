extends GutTest
# 일지: 지나온 장면이 사진으로 남아 붉은 실로 이어진다. 옆으로 밀어서 더 보고, 고른 장면을 다시 본다.

const SCENE := preload("res://Scenes/ui/office_screen/journal.tscn")
const PATHS := ["res://Scenes/cutscenes/scene_01_orphanage.tscn", "res://Scenes/cutscenes/scene_02_first_office.tscn", "res://Scenes/cutscenes/scene_03_train.tscn"]


func before_each():
	Journal.last_watched = -1


func after_each():
	Journal.last_watched = -1


func _journal() -> Journal:
	var j: Journal = SCENE.instantiate()
	add_child_autofree(j)
	j.open()
	return j


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	return e


func test_known_scenes_come_first_and_the_rest_are_in_the_ink():
	var j := _journal()
	var photos := j.photos()
	assert_eq(photos.size(), 9)
	assert_eq(photos.slice(0, 3).map(func(p): return p.cutscene), PATHS)
	assert_eq(photos.slice(0, 3).map(func(p): return p.title_key), ["UI_STORY_01", "UI_STORY_02", "UI_STORY_03"])
	for p in photos.slice(0, 3):
		assert_not_null(p.picture)
		assert_true(p.get_node("%Known").visible)
		assert_false(p.get_node("%Locked").visible)
	for p in photos.slice(3):
		assert_eq(p.cutscene, "")
		assert_false(p.get_node("%Known").visible)
		assert_true(p.get_node("%Locked").visible)
	assert_eq(photos.map(func(p): return p.number), [1, 2, 3, 4, 5, 6, 7, 8, 9])


func test_newest_scene_is_picked_when_opened():
	var j := _journal()
	assert_eq(j.selected, 2)
	assert_true(j.photos()[2].selected)
	assert_true(j.photos()[2].get_node("%Again").visible)
	assert_false(j.photos()[1].get_node("%Again").visible)


func test_pointing_picks_and_clicking_plays():
	var j := _journal()
	watch_signals(j)
	j.photos()[0].mouse_entered.emit()
	assert_eq(j.selected, 0)
	j.photos()[0].pressed.emit()
	assert_signal_emitted_with_parameters(j, "story_picked", [PATHS[0]])


func test_unknown_scene_only_says_so():
	var j := _journal()
	watch_signals(j)
	j.photos()[3].mouse_entered.emit()
	assert_false(j.photos()[3].get_node("%Again").visible)
	j.photos()[3].pressed.emit()
	assert_signal_not_emitted(j, "story_picked")
	assert_true(j.get_node("%Toast").visible)
	assert_eq(j.get_node("%Toast/%Text").text, tr("UI_JOURNAL_NOT_YET"))


func test_letting_go_after_a_drag_is_not_a_click():
	var j := _journal()
	watch_signals(j)
	var row: SwipeRow = j.get_node("%Row")
	for q in [[MOUSE_BUTTON_LEFT, 900], [0, 700]]:
		var e: InputEventMouse = InputEventMouseButton.new() if q[0] else InputEventMouseMotion.new()
		if q[0]:
			e.button_index = q[0]
			e.pressed = true
		e.position = Vector2(q[1], 300)
		row._gui_input(e)
	j.photos()[0].mouse_entered.emit()
	assert_eq(j.selected, 2, "끄는 동안에는 고르지 않는다")
	j.photos()[1].pressed.emit()
	assert_signal_not_emitted(j, "story_picked")


func test_keys_walk_the_scenes_and_the_row_follows():
	var j := _journal()
	var row: SwipeRow = j.get_node("%Row")
	assert_eq(row.first, 0.0)
	j._unhandled_input(_key(KEY_RIGHT))
	assert_eq(j.selected, 3)
	assert_gt(row.target, 1.0)
	for i in 9:
		j._unhandled_input(_key(KEY_D))
	assert_eq(j.selected, 8, "끝에서 멈춘다")
	for i in 12:
		j._unhandled_input(_key(KEY_LEFT))
	assert_eq(j.selected, 0)
	assert_eq(row.target, 0.0)
	watch_signals(j)
	j._unhandled_input(_key(KEY_E))
	assert_signal_emitted_with_parameters(j, "story_picked", [PATHS[0]])


func test_closed_journal_ignores_keys():
	var j := _journal()
	j.close()
	j._unhandled_input(_key(KEY_LEFT))
	assert_eq(j.selected, 2)


func test_side_buttons_show_only_when_there_is_more():
	var j := _journal()
	var row: SwipeRow = j.get_node("%Row")
	assert_false(j.get_node("%Left").visible)
	assert_true(j.get_node("%Right").visible)
	j.get_node("%Right").pressed.emit()
	assert_eq(row.target, 2.0, "두 장씩")
	row._process(2.0)
	assert_true(j.get_node("%Left").visible)
	row.jump(row.last())
	assert_false(j.get_node("%Right").visible)
	j.get_node("%Left").pressed.emit()
	assert_eq(row.target, 4.0)


func test_strip_shows_where_we_are_and_moves_the_row():
	var j := _journal()
	var row: SwipeRow = j.get_node("%Row")
	var strip: PageStrip = j.get_node("%Strip")
	var dots := strip.dots()
	assert_eq(dots.size(), 9)
	var window: Control = strip.get_node("%Window")
	var at := window.position.x
	dots[6].pressed.emit()
	assert_eq(row.target, 5.0, "누른 장면이 가운데로")
	row._process(2.0)
	assert_almost_eq(window.position.x - at, 5.0 * (dots[1].position.x - dots[0].position.x), 1.5)


func test_watched_scene_is_picked_when_we_come_back():
	var j := _journal()
	j.photos()[0].mouse_entered.emit()
	j.photos()[0].pressed.emit()
	assert_eq(_journal().selected, 0)


func test_thread_runs_from_pin_to_pin():
	var j := _journal()
	var photos := j.photos()
	var threads: Array[Node] = j.get_node("%Threads").get_children()
	assert_eq(threads.size(), photos.size() + 1, "양 끝은 보드 밖으로")
	for i in photos.size():
		var pin: Control = photos[i].get_node("%Pin")
		var middle := pin.get_global_rect().get_center()
		var left: RedThread = threads[i]
		var right: RedThread = threads[i + 1]
		assert_almost_eq((left.get_global_transform() * left.to).distance_to(middle), 0.0, 6.0, "%d 왼쪽 실" % i)
		assert_almost_eq((right.get_global_transform() * right.from).distance_to(middle), 0.0, 6.0, "%d 오른쪽 실" % i)


# 사진 줄이 보드 전체를 덮고 있어서, 점과 버튼이 그 위에 있어야 눌린다. 진짜 마우스 입력으로 확인한다
func test_strip_and_side_buttons_are_above_the_row():
	var view := SubViewport.new()
	view.size = Vector2i(1920, 1080)
	add_child_autofree(view)
	var j: Journal = SCENE.instantiate()
	view.add_child(j)
	j.open()
	await wait_physics_frames(2)
	var row: SwipeRow = j.get_node("%Row")
	_click(view, j.get_node("%Strip").dots()[6])
	assert_eq(row.target, 5.0)
	row.jump(3)
	_click(view, j.get_node("%Left"))
	assert_eq(row.target, 1.0)
	_click(view, j.get_node("%Right"))
	assert_eq(row.target, 3.0)
	watch_signals(j)
	_click(view, j.get_node("%CloseButton"))
	assert_signal_emitted(j, "close_requested")


func _click(view: SubViewport, control: Control) -> void:
	var at := control.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	view.push_input(move, true)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		view.push_input(e, true)


# 줄이 창을 완전히 벗어나면 Godot 이 실을 그리지 않는다: 줄은 사진 전체만큼 넓어야 한다
func test_track_is_as_wide_as_all_photos():
	var j := _journal()
	var track: Control = j.get_node("%Row").track
	var last := j.photos()[-1]
	assert_gte(track.size.x, last.position.x + last.size.x)
