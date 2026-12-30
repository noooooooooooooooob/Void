extends Node
## 게임 설정 autoload (`GameSettings`). 화면 설정(DisplaySettings)·언어(locale)·화면 번쩍임(screen_flash)·먹 움직임(ink_motion)을 다룬다.
## - 시작할 때 `user://settings.cfg` 를 읽어 창에 적용한다. 파일이 없으면 아무것도 적용하지 않는다 (프로젝트 설정 그대로)
## - 설정 창(SettingsPanel)이 set_mode / set_window_size / set_locale / set_screen_flash / set_ink_motion 을 부르면 바로 적용하고 바로 저장한다
## 계획 docs/superpowers/plans/2026-11-28-display-settings.md

## 화면 설정이 바뀌고 적용된 뒤
signal display_changed
## 언어가 바뀌고 적용·저장된 뒤
signal locale_changed

## 고를 수 있는 언어 [코드, 표시 이름]. 설정 창 언어 줄이 쓴다
const LANGUAGES := [["ko", "한국어"], ["en", "English"]]

## 저장된 언어가 없을 때 쓰는 기본 언어 (프로젝트 기본 = 한국어)
const DEFAULT_LOCALE := "ko"

## 실행 인자(`--` 뒤)에 붙이면 영어 글이 길어 보이는 넘침 확인 모드가 켜진다
const PSEUDO_ARG := "--loc-pseudo"
## 넘침 확인 모드에서 화면 글자를 늘리는 비율 (0.4 = 40% 더 길게)
const PSEUDO_EXPANSION := 0.4

## 설정 파일 경로 (테스트가 다른 경로로 바꿔 쓴다)
var save_path := "user://settings.cfg"
## 지금 화면 설정 값
var display := DisplaySettings.new()
## 저장된 언어 코드. 빈 문자열 = 저장된 값 없음 (시작할 때 프로젝트 기본 언어 ko 를 적용하고 파일엔 쓰지 않음)
var locale := ""
## 화면 번쩍임(번개)을 보일지. 빛에 민감한 사람을 위해 끌 수 있다
var screen_flash := true
## 화면의 먹이 일렁일지. 끄면 가장자리가 멈추고 화면 전환도 짧게 어두워졌다 밝아진다
var ink_motion := true


func _ready() -> void:
	if has_pseudo_arg(OS.get_cmdline_user_args()):
		use_long_text()
	if load_settings():
		apply()
	# 언어는 창 적용(에디터·헤드리스 건너뜀)과 무관하게 항상 적용.
	# 저장된 값이 없으면 OS 언어 대신 프로젝트 기본(ko) — 대사 표·이름표가 한 언어로 맞게 (기획)
	TranslationServer.set_locale(locale if locale != "" else DEFAULT_LOCALE)
	_apply_ink_motion()


## 넘침 확인 모드: 데이터 글(Loc)은 긴 가짜 글로, 화면 글자(번역 키)는 엔진 의사 번역으로 늘린다.
## 글자를 악센트 붙은 글자로 바꾸는 것은 끈다. 자리표시자 {name} 과 BBCode 까지 바뀌어 화면이 깨지기 때문
static func use_long_text() -> void:
	Loc.pseudo = true
	ProjectSettings.set_setting("internationalization/pseudolocalization/expansion_ratio", PSEUDO_EXPANSION)
	ProjectSettings.set_setting("internationalization/pseudolocalization/replace_with_accents", false)
	TranslationServer.pseudolocalization_enabled = true
	TranslationServer.reload_pseudolocalization()


## 실행 인자 목록에 넘침 확인 모드 인자(`--loc-pseudo`)가 있으면 true
static func has_pseudo_arg(args: PackedStringArray) -> bool:
	return args.has(PSEUDO_ARG)


## save_path 에서 설정을 읽는다. 파일이 있어서 읽었으면 true (없거나 못 읽으면 기본값 그대로 false)
func load_settings() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return false
	display = DisplaySettings.load_from(cfg)
	locale = str(cfg.get_value("language", "locale", ""))
	# 참/거짓이 아닌 값(깨진 파일)은 기본값(켜짐)으로
	var f = cfg.get_value("effects", "screen_flash", true)
	screen_flash = f if f is bool else true
	var m = cfg.get_value("effects", "ink_motion", true)
	ink_motion = m if m is bool else true
	return true


## 지금 값을 save_path 에 쓴다 (같은 파일의 다른 섹션은 남긴다)
func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(save_path)  # 없으면 빈 파일로 시작
	display.save_to(cfg)
	if locale != "":
		cfg.set_value("language", "locale", locale)
	cfg.set_value("effects", "screen_flash", screen_flash)
	cfg.set_value("effects", "ink_motion", ink_motion)
	var err := cfg.save(save_path)
	if err != OK:
		push_warning("GameSettings: 설정을 저장하지 못했어요 (%s)" % error_string(err))


## 지금 값을 창에 적용한다. 에디터 안에 끼워진 게임·헤드리스에서는 창을 건드리지 않는다 (값만 유지)
func apply() -> void:
	if Engine.is_embedded_in_editor() or DisplayServer.get_name() == "headless":
		return
	# 1. 저장된 창 크기가 지금 모니터 해상도보다 크면 들어가는 가장 큰 크기로
	#    (사용자 결정: 작업 표시줄 뺀 영역이 아니라 모니터 전체 기준 — 1080p 모니터에서도 1920×1080 창)
	var screen := DisplayServer.window_get_current_screen()
	display.clamp_to(DisplayServer.screen_get_size(screen))
	# 2. 모드 적용. 창이면 크기를 바꾸고, 제목 표시줄까지 합쳐 사용 영역 가운데로 (넘치면 맨 위)
	DisplayServer.window_set_mode(display.window_mode())
	if display.mode == DisplaySettings.Mode.WINDOW:
		DisplayServer.window_set_size(display.window_size)
		var title_h := DisplayServer.window_get_size_with_decorations().y - DisplayServer.window_get_size().y
		var area := DisplayServer.screen_get_usable_rect(screen)
		DisplayServer.window_set_position(DisplaySettings.window_position(area, display.window_size, title_h))


## 화면 모드를 바꾼다 → 적용 → 저장 → display_changed
func set_mode(mode: DisplaySettings.Mode) -> void:
	display.mode = mode
	_commit()


## 창 크기를 바꾼다 (전체화면 중이면 기억만 했다가 창으로 돌아갈 때 쓴다) → 적용 → 저장 → display_changed
func set_window_size(size: Vector2i) -> void:
	display.window_size = size
	_commit()


## 언어를 바꾼다 → TranslationServer 적용 → 저장 → locale_changed
func set_locale(code: String) -> void:
	locale = code
	TranslationServer.set_locale(code)
	save_settings()
	locale_changed.emit()


## 화면 번쩍임을 켜거나 끈다 → 저장. 번개(Lightning)가 매 프레임 이 값을 보므로 바로 적용된다
func set_screen_flash(on: bool) -> void:
	screen_flash = on
	save_settings()


## 먹 움직임을 켜거나 끈다 → 바로 적용 → 저장
func set_ink_motion(on: bool) -> void:
	ink_motion = on
	_apply_ink_motion()
	save_settings()


# 먹 셰이더(ink.gdshader)가 읽는 전역 값을 넣는다
func _apply_ink_motion() -> void:
	RenderingServer.global_shader_parameter_set("ink_motion", 1.0 if ink_motion else 0.0)


func _commit() -> void:
	apply()
	save_settings()
	display_changed.emit()
