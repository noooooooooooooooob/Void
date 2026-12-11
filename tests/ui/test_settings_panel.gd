extends GutTest
# 설정 창: 저장값 보여 주기, 고르면 GameSettings 로, ESC·닫기 버튼으로 닫힘

const SCENE := "res://Scenes/ui/settings_panel/settings_panel.tscn"
const PATH := "user://test_settings.cfg"

var _old_path: String
var _old_display: DisplaySettings
var _old_locale: String

func before_each():
	_old_path = GameSettings.save_path
	_old_display = GameSettings.display
	_old_locale = GameSettings.locale
	GameSettings.save_path = PATH
	GameSettings.display = DisplaySettings.new()

func after_each():
	GameSettings.save_path = _old_path
	GameSettings.display = _old_display
	GameSettings.locale = _old_locale
	TranslationServer.set_locale("ko")
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)

func _panel() -> SettingsPanel:
	var p: SettingsPanel = load(SCENE).instantiate()
	add_child_autofree(p)
	return p

func _esc() -> InputEventAction:
	var e := InputEventAction.new()
	e.action = "ui_cancel"
	e.pressed = true
	return e

func test_starts_hidden():
	assert_false(_panel().visible)

func test_open_shows_saved_mode():
	GameSettings.display.mode = DisplaySettings.Mode.FULLSCREEN
	var p := _panel()
	p.open()
	assert_true(p.visible)
	assert_eq(p.get_node("%ModeOption").selected, 1)
	assert_true(p.get_node("%SizeOption").disabled, "전체화면이면 창 크기는 못 고른다")

func test_open_window_mode_enables_size():
	var p := _panel()
	p.open()
	assert_eq(p.get_node("%ModeOption").selected, 0)
	assert_false(p.get_node("%SizeOption").disabled)

func test_pick_fullscreen_calls_settings():
	var p := _panel()
	p.open()
	p.get_node("%ModeOption").item_selected.emit(1)
	assert_eq(GameSettings.display.mode, DisplaySettings.Mode.FULLSCREEN)
	assert_true(p.get_node("%SizeOption").disabled)

func test_pick_size_calls_settings():
	var p := _panel()
	p.open()
	p.get_node("%SizeOption").item_selected.emit(0)
	assert_eq(GameSettings.display.window_size, Vector2i(1280, 720))

func test_size_option_text():
	var p := _panel()
	p.open()
	assert_eq(p.get_node("%SizeOption").get_item_text(0), "1280 × 720")

func test_esc_closes_and_emits():
	var p := _panel()
	p.open()
	watch_signals(p)
	p._unhandled_input(_esc())
	assert_false(p.visible)
	assert_signal_emitted(p, "closed")

func test_close_button_closes():
	var p := _panel()
	p.open()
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
	var p := _panel()
	p.open()
	assert_false(get_tree().paused)
	p.close()

func test_panel_runs_while_paused():
	assert_eq(_panel().process_mode, Node.PROCESS_MODE_ALWAYS)

func test_language_row_hidden_by_default():
	var p := _panel()
	p.open()
	assert_false(p.get_node("%LanguageRow").visible)

func test_language_row_lists_languages_when_enabled():
	var p := _panel()
	p.show_language = true
	p.open()
	var opt: OptionButton = p.get_node("%LanguageOption")
	assert_true(p.get_node("%LanguageRow").visible)
	assert_eq(opt.item_count, 2)
	assert_eq(opt.get_item_text(1), "English")

func test_pick_language_calls_settings():
	var p := _panel()
	p.show_language = true
	p.open()
	p.get_node("%LanguageOption").item_selected.emit(1)
	assert_eq(GameSettings.locale, "en")

func test_language_row_selects_current_locale():
	GameSettings.locale = "en"
	TranslationServer.set_locale("en")
	var p := _panel()
	p.show_language = true
	p.open()
	assert_eq(p.get_node("%LanguageOption").selected, 1)

func test_focus_chain_includes_language_when_shown():
	var p := _panel()
	p.show_language = true
	p.open()
	var so: Control = p.get_node("%SizeOption")
	var lo: Control = p.get_node("%LanguageOption")
	var cb: Control = p.get_node("%CloseButton")
	assert_eq(so.get_node(so.focus_next), lo)
	assert_eq(so.get_node(so.focus_neighbor_bottom), lo)
	assert_eq(lo.get_node(lo.focus_next), cb)
	assert_eq(lo.get_node(lo.focus_previous), so)
	assert_eq(lo.get_node(lo.focus_neighbor_top), so)
	assert_eq(lo.get_node(lo.focus_neighbor_bottom), cb)
	assert_eq(cb.get_node(cb.focus_neighbor_top), lo)
	assert_eq(cb.get_node(cb.focus_previous), lo)

func test_focus_chain_skips_hidden_language_row():
	var p := _panel()
	p.open()
	var so: Control = p.get_node("%SizeOption")
	var cb: Control = p.get_node("%CloseButton")
	assert_eq(so.get_node(so.focus_next), cb)
	assert_eq(so.get_node(so.focus_neighbor_bottom), cb)
	assert_eq(cb.get_node(cb.focus_previous), so)
	assert_eq(cb.get_node(cb.focus_neighbor_top), so)

func test_language_option_aligns_with_mode_option():
	var p := _panel()
	p.show_language = true
	p.open()
	await wait_frames(3)
	var lo: Control = p.get_node("%LanguageOption")
	var mo: Control = p.get_node("%ModeOption")
	assert_almost_eq(lo.global_position.x, mo.global_position.x, 1.0)
