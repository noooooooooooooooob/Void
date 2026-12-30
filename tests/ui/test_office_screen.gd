extends GutTest
# 사무소: 방의 물건 7개 ↔ 보드 7개 열고 닫기, ESC, 숫자키, 자금·새 의뢰 수, 첫 원정과 이야기 버튼, 보드가 화면을 꽉 채우는지.

const SCENE := preload("res://Scenes/ui/office_screen/office_screen.tscn")

func before_each():
	OfficeScreen.hint_seen = false
	StageRun.accepted_codes = PackedStringArray()

func after_each():
	StageRun.accepted_codes = PackedStringArray()
	StageRun.story_part = ""
	StageRun.report = ""

func _office() -> OfficeScreen:
	var o: OfficeScreen = SCENE.instantiate()
	add_child_autofree(o)
	return o

func _room(o: OfficeScreen) -> OfficeRoom:
	return o.get_node("%Room")

func _panels(o: OfficeScreen) -> Array:
	return o.get_node("%Panels").get_children()

func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	return e

func _esc() -> InputEventAction:
	var e := InputEventAction.new()
	e.action = "ui_cancel"
	e.pressed = true
	return e

func test_format_funds():
	assert_eq(OfficeScreen.format_funds(0), "0")
	assert_eq(OfficeScreen.format_funds(950), "950")
	assert_eq(OfficeScreen.format_funds(1250), "1,250")
	assert_eq(OfficeScreen.format_funds(1234567), "1,234,567")
	assert_eq(OfficeScreen.format_funds(-1250), "-1,250")

func test_seven_boards_each_have_a_named_object_in_the_room():
	var o := _office()
	var names := ["UI_OFFICE_MENU_REQUESTS", "UI_OFFICE_MENU_VOID_MAP", "UI_OFFICE_MENU_PERSONNEL", "UI_OFFICE_MENU_PROMOTION", "UI_OFFICE_MENU_SPA", "UI_OFFICE_MENU_STORAGE", "UI_OFFICE_MENU_JOURNAL"]
	assert_eq(_panels(o).size(), 7)
	for i in 7:
		assert_eq(_panels(o)[i].title_key, names[i], "보드 %d 제목" % i)
		assert_eq(_panels(o)[i].get_node("%Title").text, names[i])
		var props := _room(o).props().filter(func(p): return p.panel_index == i)
		assert_eq(props.size(), 1, names[i])
		if props.size() == 1:
			assert_eq(props[0].tag.text, names[i])

func test_starts_with_no_board():
	var o := _office()
	assert_eq(o.open_index, -1)
	for p in _panels(o):
		assert_false(p.visible)
	assert_true(o.get_node("%Hud").visible)
	assert_true(_room(o).enabled)

# 조작 안내는 처음 한 번만, 걷기 시작하면 사라진다
func test_walking_hint_shows_once():
	var o := _office()
	assert_true(o.get_node("%Hint").visible)
	_room(o).walk(Vector2i.LEFT)
	assert_false(o.get_node("%Hint").visible)
	assert_false(_office().get_node("%Hint").visible, "다시 돌아왔을 때는 안 나온다")

func test_walking_hint_goes_away_by_itself():
	var o := _office()
	var player: AnimationPlayer = o.get_node("%HintPlayer")
	assert_true(player.is_playing())
	player.advance(player.current_animation_length)
	assert_false(o.get_node("%Hint").visible)

func test_using_a_prop_opens_board_and_stops_walking():
	var o := _office()
	_room(o).prop_used.emit(2)
	assert_eq(o.open_index, 2)
	assert_true(_panels(o)[2].visible)
	assert_false(o.get_node("%Hud").visible)
	assert_false(_room(o).enabled)
	o.close_panel()
	assert_true(_room(o).enabled)
	assert_true(o.get_node("%Hud").visible)

func test_toggle_same_closes():
	var o := _office()
	o.toggle(1)
	o.toggle(1)
	assert_eq(o.open_index, -1)
	assert_false(_panels(o)[1].visible)

func test_other_board_replaces_the_first():
	var o := _office()
	o.toggle(0)
	o.toggle(4)
	assert_eq(o.open_index, 4)
	assert_false(_panels(o)[0].visible)
	assert_true(_panels(o)[4].visible)

func test_boards_open_and_close_under_the_ink():
	var o := _office()
	watch_signals(ScreenTransition)
	o.open_panel(3)
	assert_signal_emit_count(ScreenTransition, "closed", 1)
	o.close_panel()
	assert_signal_emit_count(ScreenTransition, "closed", 2)

func test_settings_stops_walking():
	var o := _office()
	o.get_node("%SettingsPanel").open()
	assert_false(_room(o).enabled)
	o.get_node("%SettingsPanel").close()
	assert_true(_room(o).enabled)

func test_room_draws_below_boards():
	var o := _office()
	assert_eq(_room(o).get_index(), 0)
	for n: Node in [_room(o)] + _room(o).find_children("*", "CanvasItem", true, false):
		assert_eq(n.z_index, 0, "%s: z_index 로 보드 위에 올라오지 않는다" % n.name)

func test_esc_closes_board_then_opens_settings():
	var o := _office()
	o.open_panel(3)
	o._unhandled_input(_esc())
	assert_eq(o.open_index, -1)
	assert_false(o.get_node("%SettingsPanel").visible)
	o._unhandled_input(_esc())
	assert_true(o.get_node("%SettingsPanel").visible, "열린 보드가 없으면 설정 창")

func test_close_tag_closes_board():
	var o := _office()
	o.open_panel(5)
	_panels(o)[5].get_node("%CloseButton").pressed.emit()
	assert_eq(o.open_index, -1)

func test_number_keys_open_boards():
	var o := _office()
	o._unhandled_input(_key(KEY_1))
	assert_eq(o.open_index, 0)
	o._unhandled_input(_key(KEY_7))
	assert_eq(o.open_index, 6)
	o._unhandled_input(_key(KEY_7))
	assert_eq(o.open_index, -1)

func test_funds_label_follows_value():
	var o := _office()
	o.funds = 1250
	assert_eq(o.get_node("%FundsLabel").text, "자금 1,250")

# 창 모양이 달라도 보드는 화면 끝까지, 꽂힌 것들은 가운데 1920×1080 안에
func test_boards_reach_the_edges_of_any_window():
	var o := _office()
	o.set_anchors_preset(Control.PRESET_TOP_LEFT)
	for s: Vector2 in [Vector2(1920, 1080), Vector2(2560, 1080), Vector2(1920, 1200)]:
		o.size = s
		for i in 7:
			o.open_panel(i)
			var board: Control = _panels(o)[i].get_node("%Board")
			assert_eq(board.get_global_rect(), Rect2(Vector2.ZERO, s), "보드 %d %s" % [i, s])
			var content: Control = _panels(o)[i].get_node("%Content")
			assert_eq(content.get_global_rect(), Rect2((s - Vector2(1920, 1080)) / 2, Vector2(1920, 1080)), "내용 %d %s" % [i, s])

func test_requests_board_sits_in_first_board():
	var o := _office()
	var board := o.get_node("%RequestsBoard")
	assert_true(board is RequestsBoard)
	assert_same(_panels(o)[0], board, "첫째 보드가 의뢰 게시판")
	assert_false(_panels(o)[0].show_placeholder, "의뢰 게시판은 '준비 중' 쪽지를 뗀다")
	assert_true(o.get_node("%VoidMapView") is VoidMap)
	assert_same(_panels(o)[1], o.get_node("%VoidMapView"), "둘째 보드가 공허 지도")
	assert_false(_panels(o)[1].show_placeholder)
	assert_true(_panels(o)[3].show_placeholder)
	assert_true(_panels(o)[3].get_node("%Note").visible)
	assert_false(_panels(o)[0].get_node("%Note").visible)

# 방향 글쇠: 화살표와 WASD 는 같은 뜻. 누르고 있으면 되풀이된다
func test_direction_keys_are_shared_by_the_boards():
	for q in [[KEY_A, Vector2i.LEFT], [KEY_LEFT, Vector2i.LEFT], [KEY_D, Vector2i.RIGHT], [KEY_W, Vector2i.UP], [KEY_DOWN, Vector2i.DOWN], [KEY_X, Vector2i.ZERO]]:
		var e := InputEventKey.new()
		e.keycode = q[0]
		e.physical_keycode = q[0]
		e.pressed = true
		assert_eq(OfficePanel.direction_of(e), q[1], OS.get_keycode_string(q[0]))
		e.echo = true
		assert_eq(OfficePanel.direction_of(e), q[1], "누르고 있는 동안에도")
		e.pressed = false
		assert_eq(OfficePanel.direction_of(e), Vector2i.ZERO, "뗄 때는 아님")

func test_map_leads_back_to_the_board():
	var o := _office()
	o.open_panel(OfficeScreen.VOID_MAP_INDEX)
	o.get_node("%VoidMapView").board_requested.emit()
	assert_eq(o.open_index, OfficeScreen.REQUESTS_INDEX)

func test_map_button_opens_void_map_board():
	var o := _office()
	o.open_panel(0)
	o.get_node("%RequestsBoard").map_requested.emit(RequestData.new())
	assert_eq(o.open_index, 1)
	assert_true(_panels(o)[1].visible)
	assert_false(_panels(o)[0].visible)

func test_settings_button_opens_settings():
	var o := _office()
	o.get_node("%SettingsButton").pressed.emit()
	assert_true(o.get_node("%SettingsPanel").visible)

func test_settings_panel_keeps_keyboard_focus_inside():
	var o := _office()
	o.open_panel(0)  # 뒤에 닫기 버튼이 있는 보드를 열어 둔 상태
	var p: Control = o.get_node("%SettingsPanel")
	p.open()
	for n in ["%ModeOption", "%SizeOption", "%CloseButton"]:
		var c: Control = p.get_node(n)
		assert_true(p.is_ancestor_of(c.find_next_valid_focus()), n + " Tab")
		assert_true(p.is_ancestor_of(c.find_prev_valid_focus()), n + " Shift+Tab")
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			var nb := c.find_valid_focus_neighbor(side)
			assert_true(nb == null or p.is_ancestor_of(nb), "%s side %d" % [n, side])

# 걷는 글쇠(방향키·스페이스)가 버튼으로 새면 안 된다
func test_nothing_in_the_room_takes_the_keyboard():
	var o := _office()
	for b: BaseButton in o.get_node("%Hud").find_children("*", "BaseButton", true, false) + _room(o).find_children("*", "BaseButton", true, false):
		assert_eq(b.focus_mode, Control.FOCUS_NONE, b.name)

func test_journal_lists_stories_and_plays_only_the_picked_one():
	var o := _office()
	var list: StoryList = o.get_node("%StoryList")
	assert_true(_panels(o)[6].is_ancestor_of(list), "일지 보드 안")
	assert_false(_panels(o)[6].show_placeholder)
	var paths := list.rows().map(func(r): return r.cutscene)
	assert_eq(paths, ["res://Scenes/cutscenes/scene_01_orphanage.tscn",
		"res://Scenes/cutscenes/scene_02_first_office.tscn", "res://Scenes/cutscenes/scene_03_train.tscn"])
	assert_eq(list.rows().map(func(r): return r.title_key), ["UI_STORY_01", "UI_STORY_02", "UI_STORY_03"])
	var went := []
	o.change_scene = func(p): went.append(p)
	o.open_panel(6)
	list.rows()[1].pressed.emit()
	assert_eq(went, [paths[1]])
	# 다 보고 돌아오면 일지가 열려 있고, 그다음부터는 평소처럼 닫혀 있다
	assert_eq(_office().open_index, 6)
	assert_eq(_office().open_index, -1)

# 받을 수 있는 의뢰 수가 게시판 이름표에 붙는다
func test_board_tag_counts_open_requests():
	var o := _office()
	var tag: OfficeTag = _room(o).props().filter(func(p): return p.panel_index == 0)[0].tag
	var board: RequestsBoard = o.get_node("%RequestsBoard")
	var open := board.requests.filter(func(r): return not r.locked).size()
	assert_gt(open, 0)
	assert_eq(tag.count, open)
	StageRun.set_accepted(board.selected, true)
	assert_eq(tag.count, open - 1)

func test_first_expedition_button_accepts_and_shows_it_on_the_map():
	var o := _office()
	o.get_node("%FirstButton").pressed.emit()
	assert_true(StageRun.is_accepted(StageRun.first_request()))
	assert_eq(o.open_index, OfficeScreen.VOID_MAP_INDEX)
	assert_same(o.get_node("%VoidMapView").selected, StageRun.first_request())

func test_story_button_starts_the_prologue():
	var o := _office()
	var went := []
	o.change_scene = func(p): went.append(p)
	o.get_node("%StoryButton").pressed.emit()
	assert_eq(went, ["res://Scenes/cutscenes/scene_01_orphanage.tscn"])
	assert_eq(StageRun.story_part, "intro")

func test_report_of_the_last_expedition_is_told_once():
	StageRun.report = "의뢰 완료"
	var o := _office()
	assert_true(o.get_node("%Toast").visible)
	assert_eq(o.get_node("%Toast").get_node("%Text").text, "의뢰 완료")
	assert_eq(StageRun.report, "")
	assert_false(_office().get_node("%Toast").visible)

func test_nothing_is_built_in_code():
	var o: OfficeScreen = SCENE.instantiate()
	var count := func(n: Node): return n.find_children("*", "", true, false).size()
	var before := [o.get_child_count(), count.call(o.get_node("%Hud"))]
	add_child_autofree(o)
	assert_eq([o.get_child_count(), count.call(o.get_node("%Hud"))], before)
