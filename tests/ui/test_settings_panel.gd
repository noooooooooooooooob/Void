extends GutTest
# 설정 창: 저장값 보여 주기, 고르면 GameSettings 로, ESC·닫기 버튼으로 닫힘

const SCENE := "res://Scenes/ui/settings_panel/settings_panel.tscn"
const PATH := "user://test_settings.cfg"

var _old_path: String
var _old_display: DisplaySettings
var _old_locale: String
var _old_flash: bool

func before_each():
	_old_path = GameSettings.save_path
	# 저장 경로부터 바꾼다: 뒤 줄이 오류로 멈춰도 진짜 설정 파일을 덮어쓰지 않게
	GameSettings.save_path = PATH
	_old_display = GameSettings.display
	_old_locale = GameSettings.locale
	_old_flash = GameSettings.screen_flash
	GameSettings.screen_flash = true
	GameSettings.display = DisplaySettings.new()

func after_each():
	GameSettings.save_path = _old_path
	GameSettings.display = _old_display
	GameSettings.locale = _old_locale
	GameSettings.screen_flash = _old_flash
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

func test_flash_option_shows_and_changes_setting():
	GameSettings.screen_flash = false
	var p := _panel()
	p.open()
	var fo: OptionButton = p.get_node("%FlashOption")
	assert_eq(fo.selected, 1, "0 켜기, 1 끄기")
	fo.item_selected.emit(0)
	assert_true(GameSettings.screen_flash)
	fo.item_selected.emit(1)
	assert_false(GameSettings.screen_flash)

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
	var fo: Control = p.get_node("%FlashOption")
	var music: Control = p.find_child("MusicVolume", true, false)
	var fx: Control = p.find_child("EffectsVolume", true, false)
	assert_eq(fo.get_node(fo.focus_next), music)
	assert_eq(music.get_node(music.focus_neighbor_top), fo)
	assert_eq(music.get_node(music.focus_next), fx)
	assert_eq(fx.get_node(fx.focus_previous), music)
	assert_eq(so.get_node(so.focus_next), fo)
	assert_eq(so.get_node(so.focus_neighbor_bottom), fo)
	assert_eq(fo.get_node(fo.focus_previous), so)
	assert_eq(fo.get_node(fo.focus_neighbor_top), so)
	assert_eq(fx.get_node(fx.focus_next), lo)
	assert_eq(fx.get_node(fx.focus_neighbor_bottom), lo)
	assert_eq(lo.get_node(lo.focus_next), cb)
	assert_eq(lo.get_node(lo.focus_previous), fx)
	assert_eq(lo.get_node(lo.focus_neighbor_top), fx)
	assert_eq(lo.get_node(lo.focus_neighbor_bottom), cb)
	assert_eq(cb.get_node(cb.focus_neighbor_top), lo)
	assert_eq(cb.get_node(cb.focus_previous), lo)

func test_focus_chain_skips_hidden_language_row():
	var p := _panel()
	p.open()
	var fo: Control = p.get_node("%FlashOption")
	var music: Control = p.find_child("MusicVolume", true, false)
	var fx: Control = p.find_child("EffectsVolume", true, false)
	assert_eq(fo.get_node(fo.focus_next), music)
	assert_eq(music.get_node(music.focus_neighbor_top), fo)
	assert_eq(music.get_node(music.focus_next), fx)
	assert_eq(fx.get_node(fx.focus_previous), music)
	var cb: Control = p.get_node("%CloseButton")
	assert_eq(fx.get_node(fx.focus_next), cb)
	assert_eq(fx.get_node(fx.focus_neighbor_bottom), cb)
	assert_eq(cb.get_node(cb.focus_previous), fx)
	assert_eq(cb.get_node(cb.focus_neighbor_top), fx)

func test_language_option_aligns_with_mode_option():
	var p := _panel()
	p.show_language = true
	p.open()
	await wait_frames(3)
	var lo: Control = p.get_node("%LanguageOption")
	var mo: Control = p.get_node("%ModeOption")
	assert_almost_eq(lo.global_position.x, mo.global_position.x, 1.0)

# 창을 연 채 언어를 바꿔도 언어 줄이 위 줄들과 나란해야 한다 (가장 긴 라벨이 언어마다 다름)
func test_rows_stay_aligned_after_language_change():
	var p := _panel()
	p.show_language = true
	p.open()
	await wait_frames(3)
	for code in ["en", "ko"]:
		GameSettings.set_locale(code)
		await wait_frames(4)
		var x: float = p.get_node("%ModeOption").global_position.x
		assert_almost_eq(p.get_node("%LanguageOption").global_position.x, x, 1.0, code)
		assert_almost_eq(p.get_node("%FlashOption").global_position.x, x, 1.0, code)
