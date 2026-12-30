extends GutTest
# 시작화면 (2026-12-30 먹과 양피지): 열리자마자 메뉴, 비활성 줄 건너뛰기, 설정은 먹이 덮는다.

const TITLE := preload("res://Scenes/ui/title_screen/title_screen.tscn")
const Item := TitleScreen.Item

func after_each() -> void:
	TranslationServer.set_locale("ko")
	GameSettings.ink_motion = true

func _title() -> TitleScreen:
	var t: TitleScreen = TITLE.instantiate()
	add_child_autofree(t)
	return t

func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	return e

func _items(t: TitleScreen) -> Array:
	return t.get_node("%Menu").get_children()

func test_menu_has_six_items_in_order():
	var names := _items(_title()).map(func(c): return c.title_key)
	assert_eq(names, ["UI_TITLE_MENU_CONTINUE", "UI_TITLE_MENU_NEW_GAME", "UI_TITLE_MENU_LOAD", "UI_COMMON_SETTINGS", "UI_TITLE_MENU_CREDITS", "UI_TITLE_MENU_QUIT"])

func test_without_save_continue_and_load_disabled_and_cursor_on_new_game():
	var t := _title()
	var items := _items(t)
	assert_true(items[Item.CONTINUE].disabled)
	assert_true(items[Item.LOAD].disabled)
	assert_eq(t.cursor, Item.NEW_GAME)
	assert_true(items[Item.NEW_GAME].selected)

func test_lamp_marks_only_the_selected_row():
	var t := _title()
	t.move_cursor(1)
	var lit := _items(t).filter(func(i): return i.get_node("%Lamp").visible)
	assert_eq(lit, [_items(t)[Item.SETTINGS]])
	assert_eq(lit[0].get_node("%Title").get_theme_color("font_color"), UiInk.LAMP)

func test_cursor_skips_disabled_and_wraps():
	var t := _title()
	t.move_cursor(1)
	assert_eq(t.cursor, Item.SETTINGS, "불러오기는 건너뜀")
	t.move_cursor(-1)
	t.move_cursor(-1)
	assert_eq(t.cursor, Item.QUIT, "새 게임 위로는 이어하기(비활성)를 건너뛰고 맨 아래로")

func test_w_and_s_move_cursor():
	var t := _title()
	t._unhandled_input(_key(KEY_S))
	assert_eq(t.cursor, Item.SETTINGS)
	t._unhandled_input(_key(KEY_W))
	assert_eq(t.cursor, Item.NEW_GAME)

func test_mouse_over_moves_cursor_except_to_disabled():
	var t := _title()
	_items(t)[Item.QUIT].hovered.emit()
	assert_eq(t.cursor, Item.QUIT)
	_items(t)[Item.LOAD].hovered.emit()
	assert_eq(t.cursor, Item.QUIT)

func test_new_game_points_to_office():
	var t := _title()
	assert_not_null(t.office_scene)
	assert_eq(t.office_scene.resource_path, "res://Scenes/ui/office_screen/office_screen.tscn")

func test_keys_activate_cursor_item():
	for code in [KEY_E, KEY_ENTER, KEY_SPACE]:
		var t := _title()
		t.move_cursor(1)  # 새 게임 → 불러오기(비활성) 건너뛰고 설정
		t.move_cursor(1)  # → 제작진 (아직 "준비 중")
		assert_eq(t.cursor, Item.CREDITS)
		t._unhandled_input(_key(code))
		assert_true(t.get_node("%Toast").visible)
		assert_eq(t.get_node("%Toast/%Text").text, "준비 중입니다")

func test_settings_opens_panel_with_language_and_no_dimming():
	var t := _title()
	t.activate(Item.SETTINGS)
	assert_true(t.get_node("%SettingsPanel").visible)
	assert_true(t.get_node("%SettingsPanel/%LanguageRow").visible)
	assert_false(t.get_node("%SettingsPanel/%Dim").visible)

func test_esc_closes_panel_only():
	var t := _title()
	t.activate(Item.SETTINGS)
	# 직접 호출 말고 실제 입력 전달 순서로 (패널이 먼저 받아 막아야 한다)
	get_viewport().push_input(_key(KEY_ESCAPE))
	assert_false(t.get_node("%SettingsPanel").visible)
	assert_eq(t.cursor, Item.SETTINGS)

func test_logo_follows_the_language():
	var t := _title()
	var korean: Texture2D = t.get_node("%Logo").texture
	TranslationServer.set_locale("en")
	await wait_process_frames(2)
	assert_not_null(t.get_node("%Logo").texture)
	assert_ne(t.get_node("%Logo").texture, korean)
	TranslationServer.set_locale("ko")
	await wait_process_frames(2)
	assert_eq(t.get_node("%Logo").texture, korean)

# 먹이 걷히는 것은 "먹 움직임"을 끄면 없다
func test_opening_ink_is_skipped_when_motion_is_off():
	GameSettings.ink_motion = false
	assert_false(_title().get_node("%Player").is_playing())
	GameSettings.ink_motion = true
	assert_true(_title().get_node("%Player").is_playing())

# 넓은 창에서도 그림과 먹은 화면 오른쪽 끝에 붙고, 왼쪽은 먹 색으로 이어진다
func test_picture_sticks_to_the_right_edge():
	var t := _title()
	t.set_anchors_preset(Control.PRESET_TOP_LEFT)
	t.size = Vector2(2560, 1080)
	await wait_physics_frames(2)
	for n in ["%Picture", "%Ink"]:
		var r: Rect2 = t.get_node(n).get_rect()
		assert_eq(r.end.x, 2560.0, n)
		assert_eq(r.size, Vector2(1920, 1080), n)
