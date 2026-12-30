extends GutTest
# GameSettings autoload: 값 바꾸면 저장, 불러오기, 전체화면 거쳐도 창 크기 기억, 신호

const SCRIPT := "res://Scripts/settings/game_settings.gd"
const PATH := "user://test_settings.cfg"

func _settings() -> Node:
	var g: Node = load(SCRIPT).new()
	g.save_path = PATH
	autofree(g)
	return g

var _old_locale := ""

func before_each():
	_old_locale = TranslationServer.get_locale()

func after_each():
	TranslationServer.set_locale(_old_locale)
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)

func test_set_window_size_saves_file():
	var g := _settings()
	g.set_window_size(Vector2i(1280, 720))
	var cfg := ConfigFile.new()
	assert_eq(cfg.load(PATH), OK)
	assert_eq(cfg.get_value("display", "width"), 1280)
	assert_eq(cfg.get_value("display", "height"), 720)

func test_load_settings_false_without_file():
	var g := _settings()
	assert_false(g.load_settings())
	assert_eq(g.display.mode, DisplaySettings.Mode.WINDOW)
	assert_eq(g.display.window_size, DisplaySettings.DEFAULT_SIZE)

func test_load_settings_reads_saved_file():
	_settings().set_mode(DisplaySettings.Mode.FULLSCREEN)
	var g := _settings()
	assert_true(g.load_settings())
	assert_eq(g.display.mode, DisplaySettings.Mode.FULLSCREEN)

func test_window_size_kept_through_fullscreen():
	var g := _settings()
	g.set_window_size(Vector2i(1280, 720))
	g.set_mode(DisplaySettings.Mode.FULLSCREEN)
	g.set_mode(DisplaySettings.Mode.WINDOW)
	assert_eq(g.display.window_size, Vector2i(1280, 720))

func test_display_changed_emitted():
	var g := _settings()
	watch_signals(g)
	g.set_mode(DisplaySettings.Mode.FULLSCREEN)
	assert_signal_emitted(g, "display_changed")

func test_set_locale_saves_and_applies():
	var g := _settings()
	g.set_locale("en")
	var cfg := ConfigFile.new()
	assert_eq(cfg.load(PATH), OK)
	assert_eq(cfg.get_value("language", "locale"), "en")
	assert_eq(TranslationServer.get_locale().substr(0, 2), "en")

func test_load_settings_reads_locale():
	_settings().set_locale("en")
	var g := _settings()
	assert_true(g.load_settings())
	assert_eq(g.locale, "en")

func test_locale_kept_when_display_saved():
	var g := _settings()
	g.set_locale("en")
	g.set_mode(DisplaySettings.Mode.FULLSCREEN)
	var cfg := ConfigFile.new(); cfg.load(PATH)
	assert_eq(cfg.get_value("language", "locale"), "en")

func test_locale_changed_emitted():
	var g := _settings()
	watch_signals(g)
	g.set_locale("en")
	assert_signal_emitted(g, "locale_changed")

# 저장된 언어가 없으면 OS 언어(en_US 등)가 아니라 프로젝트 기본 ko
func test_ready_without_saved_locale_applies_ko():
	TranslationServer.set_locale("en_US")
	var g := _settings()
	g._ready()
	assert_eq(TranslationServer.get_locale().substr(0, 2), "ko")
	assert_eq(g.locale, "", "파일엔 쓰지 않음")
	assert_false(FileAccess.file_exists(PATH))

func test_ready_with_saved_locale_applies_it():
	_settings().set_locale("en")
	TranslationServer.set_locale("ko")
	var g := _settings()
	g._ready()
	assert_eq(TranslationServer.get_locale().substr(0, 2), "en")


func test_screen_flash_saved_and_loaded():
	var g := _settings()
	assert_true(g.screen_flash, "기본 = 켜짐")
	g.set_screen_flash(false)
	var h := _settings()
	assert_true(h.load_settings())
	assert_false(h.screen_flash)

func test_screen_flash_bad_value_falls_back_to_on():
	var cfg := ConfigFile.new()
	cfg.set_value("effects", "screen_flash", "abc")
	cfg.save(PATH)
	var g := _settings()
	g.load_settings()
	assert_true(g.screen_flash)

func test_has_pseudo_arg():
	var g: Node = _settings()
	assert_true(g.has_pseudo_arg(PackedStringArray(["en", "--loc-pseudo"])))
	assert_false(g.has_pseudo_arg(PackedStringArray(["en"])))
	assert_false(g.has_pseudo_arg(PackedStringArray()))


# 긴 글 시험: 글을 늘리되 자리표시자와 BBCode 는 그대로 두어야 화면이 제대로 채워진다
func test_long_text_mode_keeps_placeholders():
	var g: Node = _settings()
	g.use_long_text()
	var text := str(TranslationServer.pseudolocalize("{name} %d [b]글[/b]"))
	Loc.pseudo = false
	TranslationServer.pseudolocalization_enabled = false
	assert_string_contains(text, "{name} %d [b]글[/b]")
	assert_gt(text.length(), "{name} %d [b]글[/b]".length())


func test_ink_motion_saved_and_loaded():
	var g := _settings()
	assert_true(g.ink_motion, "기본 = 켜짐")
	g.set_ink_motion(false)
	var h := _settings()
	assert_true(h.load_settings())
	assert_false(h.ink_motion)
	assert_true(h.screen_flash, "다른 값은 그대로")


func test_ink_motion_bad_value_falls_back_to_on():
	var cfg := ConfigFile.new()
	cfg.set_value("effects", "ink_motion", 3)
	cfg.save(PATH)
	var g := _settings()
	g.load_settings()
	assert_true(g.ink_motion)
