extends GutTest
# 사무소 (v6 00-A): 레일 메뉴 7개 ↔ 패널 7개 열고 닫기, ESC, 숫자키, 자금 표시.

const SCENE := "res://Scenes/ui/office_screen/office_screen.tscn"

func _office() -> OfficeScreen:
	var o: OfficeScreen = load(SCENE).instantiate()
	add_child_autofree(o)
	return o

func _rail(o: OfficeScreen) -> Array:
	return o.get_node("%RailMenu").get_children()

func _panels(o: OfficeScreen) -> Array:
	return o.get_node("%Panels").get_children()

func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	return e

func test_format_funds():
	assert_eq(OfficeScreen.format_funds(0), "0")
	assert_eq(OfficeScreen.format_funds(950), "950")
	assert_eq(OfficeScreen.format_funds(1250), "1,250")
	assert_eq(OfficeScreen.format_funds(1234567), "1,234,567")
	assert_eq(OfficeScreen.format_funds(-1250), "-1,250")

func test_seven_rail_items_and_panels_in_order():
	var o := _office()
	var names := []
	for r in _rail(o):
		names.append(r.title_key)
	assert_eq(names, ["UI_OFFICE_MENU_REQUESTS", "UI_OFFICE_MENU_VOID_MAP", "UI_OFFICE_MENU_PERSONNEL", "UI_OFFICE_MENU_PROMOTION", "UI_OFFICE_MENU_SPA", "UI_OFFICE_MENU_STORAGE", "UI_OFFICE_MENU_JOURNAL"])
	assert_eq(_panels(o).size(), 7)
	for i in 7:
		assert_eq(_panels(o)[i].title_key, names[i], "패널 %d 제목" % i)
		assert_eq(_panels(o)[i].number, i + 1)

func test_starts_with_no_panel_and_hint():
	var o := _office()
	assert_eq(o.open_index, -1)
	for p in _panels(o):
		assert_false(p.visible)
	assert_true(o.get_node("%EmptyHint").visible)

func test_rail_press_opens_panel():
	var o := _office()
	_rail(o)[2].pressed.emit()
	assert_eq(o.open_index, 2)
	assert_true(_panels(o)[2].visible)
	assert_true(_rail(o)[2].selected)
	assert_false(o.get_node("%EmptyHint").visible)

func test_same_rail_again_closes():
	var o := _office()
	o.toggle(1)
	o.toggle(1)
	assert_eq(o.open_index, -1)
	assert_false(_rail(o)[1].selected)
	assert_true(o.get_node("%EmptyHint").visible)

func test_other_rail_switches_immediately():
	var o := _office()
	o.toggle(0)
	o.toggle(4)
	assert_eq(o.open_index, 4)
	assert_false(_panels(o)[0].visible, "앞 패널은 연출 없이 바로 숨김")
	assert_true(_panels(o)[4].visible)
	assert_false(_rail(o)[0].selected)

func test_esc_closes_panel():
	var o := _office()
	o.open_panel(3)
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	o._unhandled_input(esc)
	assert_eq(o.open_index, -1)

func test_close_button_closes_panel():
	var o := _office()
	o.open_panel(5)
	_panels(o)[5].close_requested.emit()
	assert_eq(o.open_index, -1)

func test_number_keys_open_panels():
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
	assert_eq(o.get_node("%FundsLabel").text, "1,250")

func test_requests_board_sits_in_first_panel():
	var o := _office()
	var board := o.get_node("%RequestsBoard")
	assert_true(board is RequestsBoard)
	assert_true(_panels(o)[0].is_ancestor_of(board), "의뢰 게시판 패널 안")
	assert_false(_panels(o)[0].show_placeholder, "의뢰 게시판은 '준비 중' 글을 끈다")
	assert_true(o.get_node("%VoidMapView") is VoidMap)
	assert_true(_panels(o)[1].is_ancestor_of(o.get_node("%VoidMapView")), "공허 지도 패널 안")
	assert_false(_panels(o)[1].show_placeholder)
	assert_true(_panels(o)[2].show_placeholder)

func test_map_button_opens_void_map_panel():
	var o := _office()
	o.open_panel(0)
	o.get_node("%RequestsBoard").map_requested.emit(RequestData.new())
	assert_eq(o.open_index, 1)
	assert_true(_panels(o)[1].visible)
	assert_false(_panels(o)[0].visible)

func test_settings_button_opens_panel():
	var o := _office()
	o.get_node("%SettingsButton").pressed.emit()
	assert_true(o.get_node("%SettingsPanel").visible)

func test_settings_panel_keeps_keyboard_focus_inside():
	var o := _office()
	o.open_panel(0)  # 뒤에 닫기 버튼이 있는 패널을 열어 둔 상태
	var p: Control = o.get_node("%SettingsPanel")
	p.open()
	for n in ["%ModeOption", "%SizeOption", "%CloseButton"]:
		var c: Control = p.get_node(n)
		assert_true(p.is_ancestor_of(c.find_next_valid_focus()), n + " Tab")
		assert_true(p.is_ancestor_of(c.find_prev_valid_focus()), n + " Shift+Tab")
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			var nb := c.find_valid_focus_neighbor(side)
			assert_true(nb == null or p.is_ancestor_of(nb), "%s side %d" % [n, side])

func test_rail_menu_scrolls_and_rail_fills_height():
	var o := _office()
	assert_true(o.get_node("%RailScroll") is ScrollContainer)
	assert_true(o.get_node("%RailScroll").is_ancestor_of(o.get_node("%RailMenu")))
	assert_eq(o.get_node("SideRail").anchor_bottom, 1.0, "레일은 화면 높이를 채운다")

func test_journal_lists_stories_and_plays_only_the_picked_one():
	var o := _office()
	var list: StoryList = o.get_node("%StoryList")
	assert_true(_panels(o)[6].is_ancestor_of(list), "일지 패널 안")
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
