extends GutTest
# 설정 창 (2026-12-30 먹과 양피지): 저장값 보여 주기, 고르면 GameSettings 로, ESC·닫기 버튼으로 닫힘.
# 줄과 버튼은 전부 씬의 노드다. 글쇠: 위아래 = 줄, 좌우 = 값

const PANEL := preload("res://Scenes/ui/settings_panel/settings_panel.tscn")
const LEVEL := preload("res://Scenes/ui/settings_panel/level_bar.tscn")
const PATH := "user://test_settings.cfg"

var _old_path: String
var _old_display: DisplaySettings
var _old_locale: String
var _old_flash: bool
var _old_music: float
var _old_effects: float

func before_each():
	_old_path = GameSettings.save_path
	# 저장 경로부터 바꾼다: 뒤 줄이 오류로 멈춰도 진짜 설정 파일을 덮어쓰지 않게
	GameSettings.save_path = PATH
	_old_display = GameSettings.display
	_old_locale = GameSettings.locale
	_old_flash = GameSettings.screen_flash
	_old_music = StageRun.sound.music
	_old_effects = StageRun.sound.effects
	GameSettings.screen_flash = true
	GameSettings.display = DisplaySettings.new()

func after_each():
	GameSettings.save_path = _old_path
	GameSettings.display = _old_display
	GameSettings.locale = _old_locale
	GameSettings.screen_flash = _old_flash
	StageRun.sound.music = _old_music
	StageRun.sound.effects = _old_effects
	GameSettings.ink_motion = true
	TranslationServer.set_locale("ko")
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)

func _panel(language := false) -> SettingsPanel:
	var p: SettingsPanel = PANEL.instantiate()
	p.show_language = language
	add_child_autofree(p)
	return p

func _open(language := false) -> SettingsPanel:
	var p := _panel(language)
	p.open()
	return p

func _esc() -> InputEventAction:
	return _action(&"ui_cancel")

func _action(name_: StringName) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = name_
	e.pressed = true
	return e

func _press(strip: ChoiceStrip, index: int) -> void:
	strip.get_child(index).pressed.emit()

# --- 열고 닫기 ---

func test_starts_hidden():
	assert_false(_panel().visible)

func test_esc_closes_and_emits():
	var p := _open()
	watch_signals(p)
	p._unhandled_input(_esc())
	assert_false(p.visible)
	assert_signal_emit_count(p, "closed", 1)

func test_close_button_closes():
	var p := _open()
	p.get_node("%CloseButton").pressed.emit()
	assert_false(p.visible)

func test_pause_game_pauses_tree_while_open():
	var p := _panel()
	p.pause_game = true
	p.open()
	assert_true(get_tree().paused)
	p.close()
	assert_false(get_tree().paused)

func test_no_pause_by_default():
	var p := _open()
	assert_false(get_tree().paused)
	p.close()

func test_panel_runs_while_paused():
	assert_eq(_panel().process_mode, Node.PROCESS_MODE_ALWAYS)

# 먹이 걷히는 동안에는 아직 멈춰 있고, 한 번만 닫힌다
func test_closing_twice_closes_once():
	var was := ScreenTransition.instant
	ScreenTransition.instant = false
	var p := _panel()
	p.pause_game = true
	p.open()
	watch_signals(p)
	p.close()
	p.close()
	assert_true(get_tree().paused, "먹이 걷히는 동안")
	assert_signal_emit_count(p, "closed", 0)
	await wait_seconds(0.5)
	ScreenTransition.instant = was
	assert_false(get_tree().paused)
	assert_false(p.visible)
	assert_signal_emit_count(p, "closed", 1)

# 먹이 다 걷히기 전에 다시 열어도 열린 채로 남는다
func test_opening_while_closing_stays_open():
	var was := ScreenTransition.instant
	ScreenTransition.instant = false
	var p := _open()
	p.close()
	p.open()
	await wait_seconds(0.5)
	ScreenTransition.instant = was
	assert_true(p.visible)
	assert_true(p.get_node("%Page").visible)
	p.close()

func test_background_is_dimmed_only_over_the_game():
	var p := _panel()
	p.dim_behind = false
	p.open()
	assert_false(p.get_node("%Dim").visible, "타이틀에서는 뒤를 어둡게 하지 않는다")
	assert_true(_open().get_node("%Dim").visible)

# --- 화면 모드와 창 크기 ---

func test_open_shows_saved_mode():
	GameSettings.display.mode = DisplaySettings.Mode.FULLSCREEN
	var p := _open()
	assert_eq(p.get_node("%ModeOption").selected, 1)
	assert_true(p.get_node("%SizeOption").disabled, "전체화면이면 창 크기는 못 고른다")

func test_open_window_mode_enables_size():
	var p := _open()
	assert_eq(p.get_node("%ModeOption").selected, 0)
	assert_false(p.get_node("%SizeOption").disabled)

func test_pick_fullscreen_calls_settings():
	var p := _open()
	_press(p.get_node("%ModeOption"), 1)
	assert_eq(GameSettings.display.mode, DisplaySettings.Mode.FULLSCREEN)
	assert_true(p.get_node("%SizeOption").disabled)
	_press(p.get_node("%ModeOption"), 0)
	assert_false(p.get_node("%SizeOption").disabled)

func test_size_arrows_change_window_size():
	var p := _panel()
	p.open()
	p.fill_sizes(Vector2i(1920, 1080))
	var size: StepPick = p.get_node("%SizeOption")
	assert_eq(size.text(), "1600 × 900")
	size.step(1)
	assert_eq(GameSettings.display.window_size, Vector2i(1920, 1080))
	assert_eq(size.text(), "1920 × 1080")
	assert_true(size.get_node("%Next").disabled, "가장 큰 크기에서는 더 못 간다")
	size.step(-1)
	size.step(-1)
	assert_eq(GameSettings.display.window_size, Vector2i(1536, 864))
	assert_false(size.get_node("%Next").disabled)

func test_only_sizes_that_fit_the_monitor_are_offered():
	GameSettings.display.window_size = Vector2i(1280, 720)
	var p := _open()
	p.fill_sizes(Vector2i(1366, 768))
	var size: StepPick = p.get_node("%SizeOption")
	size.step(1)
	assert_eq(size.text(), "1366 × 768")
	size.step(1)
	assert_eq(size.text(), "1366 × 768")

# --- 켜기·끄기 ---

func test_flash_option_shows_and_changes_setting():
	GameSettings.screen_flash = false
	var p := _open()
	var fo: ChoiceStrip = p.get_node("%FlashOption")
	assert_eq(fo.selected, 1, "0 켜기, 1 끄기")
	_press(fo, 0)
	assert_true(GameSettings.screen_flash)
	_press(fo, 1)
	assert_false(GameSettings.screen_flash)

func test_ink_motion_shows_and_changes_setting():
	GameSettings.ink_motion = false
	var p := _open()
	var ink: ChoiceStrip = p.get_node("%InkMotion")
	assert_eq(ink.selected, 1)
	_press(ink, 0)
	assert_true(GameSettings.ink_motion)
	_press(ink, 1)
	assert_false(GameSettings.ink_motion)
	GameSettings.ink_motion = true
	assert_true(GameSettings.load_settings())
	assert_false(GameSettings.ink_motion, "파일에도 저장된다")

# --- 음량 ---

func test_volume_rows_are_nodes_of_the_scene():
	var p: SettingsPanel = PANEL.instantiate()  # 트리에 넣지 않는다: 스크립트가 만든 것이 아님을 본다
	assert_true(p.get_node("%MusicVolume") is LevelBar)
	assert_true(p.get_node("%EffectsVolume") is LevelBar)
	p.free()

func test_volumes_show_and_change_sound():
	StageRun.sound.music = 0.6
	StageRun.sound.effects = 0.8
	var p := _open()
	assert_eq(p.get_node("%MusicVolume").value, 6.0)
	assert_eq(p.get_node("%EffectsVolume").value, 8.0)
	p.get_node("%MusicVolume").value = 3
	p.get_node("%EffectsVolume").value = 0
	assert_almost_eq(StageRun.sound.music, 0.3, 0.001)
	assert_almost_eq(StageRun.sound.effects, 0.0, 0.001)

# 예전 창에서 1% 단위로 고른 값은 열어 보기만 해서는 바뀌지 않는다
func test_opening_does_not_round_saved_volume():
	StageRun.sound.music = 0.72
	var p := _open()
	assert_eq(p.get_node("%MusicVolume").value, 7.0)
	assert_almost_eq(StageRun.sound.music, 0.72, 0.001)

func _bar() -> LevelBar:
	var b: LevelBar = LEVEL.instantiate()
	add_child_autofree(b)
	return b

func _mouse(b: LevelBar, x: float) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = Vector2(x, 20)
	b._gui_input(e)

func test_pressed_cell_lights_up():
	var b := _bar()
	b.value = 0
	_mouse(b, b.cell_width * 2.1)
	assert_eq(b.value, 3.0, "셋째 칸의 왼쪽 끝을 눌러도 셋째 칸까지")
	_mouse(b, b.cell_width * 9.9)
	assert_eq(b.value, 10.0)
	assert_eq(b.get_node("%Number").text, "10")

func test_pressing_the_only_lit_cell_turns_it_off():
	var b := _bar()
	b.value = 1
	_mouse(b, 5)
	assert_eq(b.value, 0.0)
	_mouse(b, 5)
	assert_eq(b.value, 1.0)

func test_dragging_follows_the_mouse():
	var b := _bar()
	_mouse(b, b.cell_width * 4.5)
	var e := InputEventMouseMotion.new()
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	e.position = Vector2(b.cell_width * 6.5, 20)
	b._gui_input(e)
	assert_eq(b.value, 7.0)
	e.position = Vector2(-10, 20)
	b._gui_input(e)
	assert_eq(b.value, 0.0)
	e.button_mask = 0
	e.position = Vector2(b.cell_width * 6.5, 20)
	b._gui_input(e)
	assert_eq(b.value, 0.0, "누르지 않고 지나가면 그대로")

# --- 언어 ---

func test_language_row_hidden_by_default():
	assert_false(_open().get_node("%LanguageRow").visible)

func test_language_row_lists_languages_when_enabled():
	var p := _open(true)
	assert_true(p.get_node("%LanguageRow").visible)
	var names := p.get_node("%LanguageOption").get_children().map(func(b): return b.text)
	assert_eq(names, GameSettings.LANGUAGES.map(func(l): return l[1]), "언어가 늘면 씬에 버튼을 더한다")

func test_pick_language_calls_settings():
	var p := _open(true)
	_press(p.get_node("%LanguageOption"), 1)
	assert_eq(GameSettings.locale, "en")

func test_language_row_selects_current_locale():
	GameSettings.locale = "en"
	TranslationServer.set_locale("en")
	assert_eq(_open(true).get_node("%LanguageOption").selected, 1)

# --- 글쇠 ---

func _order(language: bool) -> Array:
	var out := ["%ModeOption", "%SizeOption", "%FlashOption", "%InkMotion", "%MusicVolume", "%EffectsVolume"]
	return out + (["%LanguageOption"] if language else []) + ["%CloseButton"]

func test_arrows_walk_through_every_row():
	for language in [true, false]:
		var p := _open(language)
		await wait_physics_frames(2)
		var order := _order(language).map(func(n): return p.get_node(n))
		for i in range(1, order.size()):
			assert_eq(order[i - 1].find_valid_focus_neighbor(SIDE_BOTTOM), order[i], "아래로 %d" % i)
			assert_eq(order[i].find_valid_focus_neighbor(SIDE_TOP), order[i - 1], "위로 %d" % i)
			assert_eq(order[i - 1].find_next_valid_focus(), order[i], "Tab %d" % i)
		p.close()

# 뒤 화면의 버튼으로 새지 않는다
func test_focus_stays_inside():
	var screen := Control.new()  # 방향 글쇠는 같은 화면(맨 위 Control) 안에서 다음 자리를 찾는다
	add_child_autofree(screen)
	screen.size = Vector2(1920, 1080)
	for at in [Rect2(1500, 100, 100, 50), Rect2(1500, 900, 100, 50), Rect2(100, 5, 100, 30)]:
		var behind := Button.new()
		screen.add_child(behind)
		behind.position = at.position
		behind.size = at.size
	var p: SettingsPanel = PANEL.instantiate()
	screen.add_child(p)
	p.open()
	await wait_physics_frames(2)
	for n in _order(false):
		var c: Control = p.get_node(n)
		assert_true(p.is_ancestor_of(c.find_next_valid_focus()), n + " Tab")
		assert_true(p.is_ancestor_of(c.find_prev_valid_focus()), n + " Shift+Tab")
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			var at := c.find_valid_focus_neighbor(side)
			assert_true(at == null or p.is_ancestor_of(at), "%s 방향 %d" % [n, side])

func test_left_and_right_change_the_choice():
	var p := _open()
	var flash: ChoiceStrip = p.get_node("%FlashOption")
	flash._gui_input(_action(&"ui_right"))
	assert_eq(flash.selected, 1)
	assert_false(GameSettings.screen_flash)
	flash._gui_input(_action(&"ui_right"))
	assert_eq(flash.selected, 1, "끝에서 멈춘다")
	flash._gui_input(_action(&"ui_left"))
	assert_eq(flash.selected, 0)

func test_row_in_use_is_lit():
	var p := _open()
	var row: SettingsRow = p.get_node("%FlashOption").get_parent()
	assert_false(row.is_lit())
	p.get_node("%FlashOption").grab_focus()
	await wait_process_frames(2)
	assert_true(row.is_lit(), "글쇠로 고르는 줄")
	p.get_node("%InkMotion").grab_focus()
	await wait_process_frames(2)
	assert_false(row.is_lit())
	row.mouse_entered.emit()
	assert_true(row.is_lit(), "마우스가 올라간 줄")
	assert_eq(row.get_node("%Caption").get_theme_color("font_color"), UiInk.LAMP)

# --- 긴 글 ---

func test_long_captions_stay_left_of_the_choices():
	for row: SettingsRow in _open(true).find_children("*", "SettingsRow", true, false):
		var caption: Label = row.get_node("%Caption")
		var option: Control = row.get_children().back()
		caption.text = "아주 길어서 한 줄에 다 들어가지 않는 줄 이름"
		await wait_process_frames(2)
		assert_lt(caption.position.x + caption.size.x, option.position.x)
		assert_lte(caption.size.y, row.size.y, row.name)

# CC BY 4.0: 만든 사람과 라이선스를 게임 안에 적어 둔다
func test_music_credit_is_shown():
	var credit: Label = _open().get_node("%Credit")
	assert_string_contains(credit.text, "Kevin MacLeod")
	assert_string_contains(credit.text, "CC BY 4.0")
	assert_string_contains(credit.tooltip_text, "creativecommons.org/licenses/by/4.0")
