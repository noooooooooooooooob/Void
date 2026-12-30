extends GutTest
# 옆으로 미는 줄 (일지의 사진 줄): 끌면 따라오고, 놓으면 한 칸에 맞춰 서고, 처음과 끝에서 멈춘다.

const STEP := 591.0

var _now := 0.0  # 시험용 시계 (밀리초)


func _row(count := 9) -> SwipeRow:
	var row := SwipeRow.new()
	row.size = Vector2(1854, 900)
	row.track = Control.new()
	row.add_child(row.track)
	row.step = STEP
	row.count = count
	row.clock = func(): return _now
	add_child_autofree(row)
	return row


func _button(row: SwipeRow, x: float, down: bool, index := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = index
	e.pressed = down
	e.position = Vector2(x, 300)
	row._gui_input(e)


func _move(row: SwipeRow, x: float, after := 100.0) -> void:
	_now += after
	var e := InputEventMouseMotion.new()
	e.position = Vector2(x, 300)
	row._gui_input(e)


# 누른 채 from 에서 to 로 끌고 놓는다. rest = 놓기 전에 멈춰 있던 시간
func _drag(row: SwipeRow, from: float, to: float, rest := 500.0) -> void:
	_button(row, from, true)
	_move(row, (from + to) / 2.0)
	_move(row, to, 40.0)
	if rest > 0.0:
		_move(row, to, rest)
	_button(row, to, false)


func test_row_follows_the_mouse_while_dragged():
	var row := _row()
	_button(row, 900, true)
	_move(row, 600)
	assert_almost_eq(row.first, 300.0 / STEP, .001)
	assert_eq(row.track.offset_left, -300.0)


func test_released_row_stops_at_the_nearest_item():
	var row := _row()
	_drag(row, 900, 600)
	assert_eq(row.target, 1.0, "반 넘게 끌었으면 다음 칸")
	row._process(2.0)
	assert_eq(row.first, 1.0)
	assert_eq(row.track.offset_left, -STEP)
	_drag(row, 900, 700)
	row._process(2.0)
	assert_eq(row.first, 1.0, "조금만 끌었으면 제자리")


func test_quick_flick_glides_further():
	var row := _row()
	_drag(row, 900, 500, 0.0)  # 멈추지 않고 놓음: 40ms 에 200px
	assert_gt(row.target, 1.0)
	assert_lte(row.target, 4.0, "한 번에 너무 멀리 가지 않는다")


func test_row_does_not_pass_the_first_and_last_item():
	var row := _row()
	_button(row, 300, true)
	_move(row, 900)
	assert_lt(row.first, 0.0, "끝에서는 조금만 딸려 온다")
	assert_gt(row.first, -600.0 / STEP * .5)
	_button(row, 900, false)
	row._process(2.0)
	assert_eq(row.first, 0.0)
	row.jump(99)
	assert_almost_eq(row.first, row.last(), .001)
	assert_almost_eq(row.last(), 6.1, .001, "아홉 칸 중 셋이 보이고 끝을 조금 더 보여 준다")
	_drag(row, 900, 200)
	row._process(2.0)
	assert_almost_eq(row.first, 6.1, .001)


func test_small_shake_is_a_click():
	var row := _row()
	_button(row, 900, true)
	_move(row, 908)
	_button(row, 908, false)
	assert_false(row.is_dragged())
	assert_eq(row.first, 0.0)


func test_drag_is_remembered_until_the_next_press():
	var row := _row()
	_drag(row, 900, 600)
	assert_true(row.is_dragged(), "놓는 순간의 눌림은 클릭이 아니다")
	_button(row, 500, true)
	assert_false(row.is_dragged())


func test_wheel_moves_one_item():
	var row := _row()
	_button(row, 500, true, MOUSE_BUTTON_WHEEL_DOWN)
	_button(row, 500, true, MOUSE_BUTTON_WHEEL_DOWN)
	assert_eq(row.target, 2.0)
	_button(row, 500, true, MOUSE_BUTTON_WHEEL_UP)
	assert_eq(row.target, 1.0)
	row.jump(row.last())
	_button(row, 500, true, MOUSE_BUTTON_WHEEL_DOWN)
	assert_almost_eq(row.target, row.last(), .001)
	_button(row, 500, true, MOUSE_BUTTON_WHEEL_UP)
	assert_eq(row.target, 5.0, "끝에서 돌아올 때는 칸에 맞는다")


func test_show_item_moves_only_as_far_as_needed():
	var row := _row()
	row.show_item(2)
	assert_eq(row.target, 0.0, "이미 보인다")
	row.show_item(3)
	assert_almost_eq(row.target, 1.1, .001)
	row.show_item(8)
	assert_almost_eq(row.target, row.last(), .001)
	row.show_item(4)
	assert_eq(row.target, 4.0)


func test_few_items_stay_still():
	var row := _row(3)
	assert_eq(row.last(), 0.0)
	_drag(row, 900, 300)
	row._process(2.0)
	assert_eq(row.first, 0.0)


func test_signal_tells_where_the_row_is():
	var row := _row()
	watch_signals(row)
	row.go(2)
	row._process(.05)
	assert_signal_emitted(row, "page_changed")
	assert_between(row.first, 0.01, 1.99)
	row._process(2.0)
	assert_signal_emitted_with_parameters(row, "page_changed", [2.0])


func test_hiding_drops_the_row():
	var row := _row()
	_button(row, 900, true)
	_move(row, 600)
	row.hide()
	row.show()
	_move(row, 0)
	assert_almost_eq(row.first, 300.0 / STEP, .001, "놓은 것으로 친다")
	assert_eq(row.target, 1.0)
