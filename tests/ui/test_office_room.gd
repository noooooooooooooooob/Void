extends GutTest
# 탑다운 사무소 방: 한 칸씩 걷기, 막힌 칸, 물건 앞에서 쓰기, 모든 물건에 갈 수 있는지.

const SCENE := "res://Scenes/ui/office_screen/office_room.tscn"

func _room() -> OfficeRoom:
	var r: OfficeRoom = load(SCENE).instantiate()
	r.step_time = 0.01
	add_child_autofree(r)
	return r

func _use_key() -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_E
	e.pressed = true
	return e

func test_walks_one_cell_and_ignores_input_until_arrived():
	var r := _room()
	var from := r.cell
	assert_true(r.walk(Vector2i.LEFT))
	assert_eq(r.cell, from + Vector2i.LEFT)
	assert_false(r.walk(Vector2i.LEFT), "걷는 중에는 무시")
	await wait_seconds(0.1)
	assert_true(r.walk(Vector2i.LEFT))

func test_walls_and_props_block_but_turn():
	var r := _room()
	assert_true(r.is_blocked(Vector2i(-1, 3)))
	assert_true(r.is_blocked(Vector2i(0, 0)), "벽")
	var prop := r.props().filter(func(p): return p.panel_index == 6)[0] as OfficeProp
	r.cell = Vector2i(prop.position / 128.0) + Vector2i(0, 1)
	assert_false(r.walk(Vector2i.UP))
	assert_eq(r.facing, Vector2i.UP)
	assert_true(prop.active)
	assert_true(r.get_node("%Prompt").visible)

func test_use_key_opens_the_faced_prop_only():
	var r := _room()
	watch_signals(r)
	r._unhandled_input(_use_key())
	assert_signal_not_emitted(r, "prop_used")
	var prop := r.props().filter(func(p): return p.panel_index == 6)[0] as OfficeProp
	r.cell = Vector2i(prop.position / 128.0) + Vector2i(0, 1)
	r.walk(Vector2i.UP)
	r.enabled = false
	r._unhandled_input(_use_key())
	assert_signal_not_emitted(r, "prop_used")
	assert_false(prop.active, "패널이 열려 있으면 표시도 끈다")
	r.enabled = true
	r._unhandled_input(_use_key())
	assert_signal_emitted_with_parameters(r, "prop_used", [6])

func test_every_usable_prop_can_be_reached():
	var r := _room()
	var seen := {r.cell: true}
	var queue := [r.cell]
	var found := {}
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = c + d
			var prop := r.prop_at(n)
			if prop and prop.panel_index >= 0:
				found[prop.panel_index] = true
			if not r.is_blocked(n) and not seen.has(n):
				seen[n] = true
				queue.append(n)
	assert_eq(found.size(), 7)
