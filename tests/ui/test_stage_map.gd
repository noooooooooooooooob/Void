extends GutTest
# 공허 지도 화면: 칸 그리기, 고르고 걷기, 전투·짐·결정에서 뜨는 안내.

const SCENE := "res://Scenes/ui/stage_map/stage_map.tscn"
const K := StageNode.Kind

func before_each():
	StageRun.end_run()
	StageRun.start_run(3)

func after_each():
	StageRun.end_run()

func _map(size := Vector2i(1920, 1080)) -> StageMap:
	var vp := SubViewport.new()
	vp.size = size
	add_child_autofree(vp)
	var m: StageMap = load(SCENE).instantiate()
	m.step_time = 0.01
	vp.add_child(m)
	return m

# 이웃 칸 하나를 kind 로 바꾸고 그 번호를 돌려준다 (지도를 열기 전에)
func _neighbor_as(kind: StageNode.Kind) -> int:
	var i: int = StageRun.progress.current().links[0]
	StageRun.progress.nodes[i].kind = kind
	return i

func _action(name: String) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = name
	e.pressed = true
	return e

func _choices(m: StageMap) -> Array:
	return m.get_node("%Choices").get_children().filter(func(b): return b.visible)

func test_view_per_cell_and_reachable_marked():
	var m := _map()
	assert_eq(m.views.size(), StageRun.progress.nodes.size())
	var reachable := StageRun.progress.reachable()
	for i in m.views.size():
		assert_eq(m.views[i].reachable, i in reachable)

func test_every_kind_has_name_and_icon():
	var m := _map()
	assert_eq(StageNodeView.KIND_KEYS.size(), K.size())
	for v in m.views:
		var shown := v.get_node("%Icons").get_children().filter(func(c): return c.visible)
		assert_eq(shown.size(), 1, K.keys()[v.node.kind])

func test_tiles_are_drawn_above_the_background():
	var m := _map()
	assert_lt(m.get_node("Background").z_index, m.views[0].get_node("%Tile").z_index)

func test_whole_map_fits_beside_the_side_panel():
	for size in [Vector2i(1920, 1080), Vector2i(2580, 1080), Vector2i(1920, 1200)]:
		var m := _map(size)
		await wait_process_frames(2)
		var area: Rect2 = m.get_node("%MapArea").get_global_rect()
		for v in m.views:
			var half := Vector2(m.cell_size * 0.866, m.cell_size)
			assert_true(area.encloses(Rect2(v.global_position - half, half * 2)), "%s %s" % [size, v.node.cell])

func test_cell_at_finds_cells():
	var m := _map()
	await wait_process_frames(2)
	for i in m.views.size():
		assert_eq(m.cell_at(m.views[i].global_position + Vector2(20, 10)), i)
	assert_eq(m.cell_at(Vector2(5, 5)), -1)

func test_keys_cycle_reachable_cells():
	var m := _map()
	var reachable := StageRun.progress.reachable()
	var seen := {}
	for i in reachable.size():
		m._unhandled_input(_action("map_right"))
		assert_true(m.hovered in reachable)
		assert_ne(m.get_node("%Hint").text, "")
		seen[m.hovered] = true
	assert_eq(seen.size(), reachable.size())

func _keys(action: String) -> Array:
	return InputMap.action_get_events(action).map(func(e): return e.physical_keycode)

func test_map_left_and_right_actions():
	assert_eq(_keys("map_left"), [KEY_A, KEY_LEFT])
	assert_eq(_keys("map_right"), [KEY_D, KEY_RIGHT])

func test_hint_warns_about_erosion():
	StageRun.progress.lamp = 0
	var m := _map()
	m.hover(StageRun.progress.reachable()[0])
	assert_string_contains(m.get_node("%Hint").text, tr("UI_STAGE_EROSION"))
	assert_false(m.get_node("%Hint").text.contains("{"))

func test_far_cell_is_ignored():
	var m := _map()
	var at := StageRun.progress.at
	for i in StageRun.progress.nodes.size():
		if StageRun.progress.nodes[i].kind == K.BOSS:
			await m.walk_to(i)
	assert_eq(StageRun.progress.at, at)

func test_battle_asks_first_and_can_retreat():
	var target := _neighbor_as(K.BATTLE)
	var m := _map()
	var start := StageRun.progress.at
	await m.walk_to(target)
	assert_eq(StageRun.progress.at, target)
	assert_null(StageRun.progress.entering, "묻기 전에는 싸우지 않는다")
	assert_eq(_choices(m).size(), 2)
	assert_false(m.can_walk(), "고르기 전에는 못 걷는다")
	m.choose(1)
	assert_eq(StageRun.progress.at, start)
	assert_true(m.can_walk())
	assert_eq(_choices(m).size(), 0)

func test_loot_is_picked_on_the_spot():
	var target := _neighbor_as(K.LOOT)
	StageRun.progress.nodes[target].gives_lamp = false
	var m := _map()
	await m.walk_to(target)
	assert_true(StageRun.progress.nodes[target].cleared)
	assert_eq(StageRun.wallet.shards, StageRun.EXPLORE.loot_shards)
	assert_eq(m.get_node("%ShardValue").text, str(StageRun.EXPLORE.loot_shards))
	assert_true(m.can_walk())

# 서쪽 결정의 수호자를 이기고 돌아온 상태
func _at_beaten_crystal() -> StageNode:
	var p := StageRun.progress
	for i in p.nodes.size():
		if p.nodes[i].kind == K.CRYSTAL and p.nodes[i].zone == "west":
			p.at = i
	p.enter()
	p.complete()
	return p.current()

func test_back_from_guardian_asks_to_purify():
	_at_beaten_crystal()
	var m := _map()
	assert_eq(_choices(m).size(), 2)
	m.choose(0)
	assert_true(StageRun.progress.is_purified("west"))
	assert_true(m.can_walk())
	assert_string_contains(m.get_node("%Effects").text, tr("UI_STAGE_CRYSTAL_PURE").get_slice("}", 1))

func test_purify_later_and_ask_again():
	_at_beaten_crystal()
	var m := _map()
	m.choose(1)
	assert_false(StageRun.progress.is_purified("west"))
	assert_true(m.can_walk())
	m.walk_to(StageRun.progress.at)
	assert_eq(_choices(m).size(), 2, "같은 칸을 누르면 다시 묻는다")

func test_back_button_is_above_the_map():
	var m := _map()
	assert_gt(m.get_node("%BackButton").get_index(), m.get_node("%MapArea").get_index())
