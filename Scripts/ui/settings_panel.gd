class_name SettingsPanel
extends Control
## 설정 창. 씬: `Scenes/ui/settings_panel/settings_panel.tscn`. 타이틀·사무소·전투 화면에 하나씩 인스턴스로 들어가 있고
## 타이틀·사무소는 "설정" 버튼이, 전투는 취소할 게 없을 때의 ESC 가 open() 을 부른다 (전투에선 pause_game 켬).
## - 화면 모드(창 / 전체화면)와 창 크기를 고르면 GameSettings 가 바로 적용하고 바로 저장한다
## - 창 크기 목록은 지금 모니터에 들어가는 것만. 전체화면일 때는 창 크기를 못 고른다
## - 화면 번쩍임(번개)을 끌 수 있다. 고르면 GameSettings.set_screen_flash 로 바로 저장
## - 언어 줄(%LanguageRow)은 show_language 가 켜진 화면(타이틀)에서만 보인다. 고르면 GameSettings.set_locale 로 바로 적용·저장
## - 닫기 버튼·ESC 로 닫힘. 열려 있는 동안 뒤 화면은 키 입력을 받지 않는다
## 계획 docs/superpowers/plans/2026-11-28-display-settings.md

## 창이 닫힌 뒤
signal closed

## 켜면 창이 떠 있는 동안 게임을 일시정지한다 (전투 화면: 창 뒤에서 적 차례가 진행되지 않게).
## 창 자체는 씬 루트의 process_mode = ALWAYS 라 멈춘 동안에도 입력을 받는다
@export var pause_game := false

## 켜면 언어 고르는 줄을 보인다 (타이틀 화면만. 사무소·전투에서는 중간에 언어가 바뀌지 않게 숨김)
@export var show_language := false

## %ModeOption 의 줄 번역 키 순서 = DisplaySettings.Mode 값 (0 창, 1 전체화면). 항목은 키 그대로 넣어 언어가 바뀌면 같이 번역된다
const MODE_TEXTS := ["UI_SETTINGS_MODE_WINDOW", "UI_SETTINGS_MODE_FULLSCREEN"]

## %FlashOption 의 줄 번역 키 (0 켜기, 1 끄기)
const FLASH_TEXTS := ["UI_SETTINGS_ON", "UI_SETTINGS_OFF"]

@onready var _mode_option: OptionButton = %ModeOption
@onready var _size_option: OptionButton = %SizeOption
@onready var _flash_option: OptionButton = %FlashOption
@onready var _language_option: OptionButton = %LanguageOption


var _levels: Array[HSlider] = []
var _level_labels: Array[Label] = []


func _add_volume(key: String, which: String) -> void:
	var grid := $Dim/Box/Margin/Rows/Grid
	var caption := Label.new()
	caption.text = key
	grid.add_child(caption)
	_level_labels.append(caption)
	var slider := HSlider.new()
	slider.name = which.capitalize() + "Volume"
	_levels.append(slider)
	slider.custom_minimum_size = Vector2(220,32)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value = roundf(StageRun.sound.get(which)*100.)
	slider.tooltip_text = "%d%%" % slider.value
	grid.add_child(slider)
	slider.value_changed.connect(func(value):
		StageRun.sound.set_level(which,value/100.)
		slider.tooltip_text = "%d%%" % value)
	if which == "effects":
		slider.drag_ended.connect(func(_changed): StageRun.sound.play("glass"))


func _ready() -> void:
	_add_volume("UI_HB_MUSIC","music")
	_add_volume("UI_HB_EFFECTS","effects")
	var credits := Label.new()
	credits.text = "Music · Kevin MacLeod  /  incompetech.com  /  CC BY 4.0"
	credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credits.add_theme_font_size_override("font_size",15)
	credits.tooltip_text = "Lost Frontier   ·   The Pyre   ·   Clash Defiant\nhttps://creativecommons.org/licenses/by/4.0/"
	credits.mouse_filter = Control.MOUSE_FILTER_PASS
	$Dim/Box/Margin/Rows.add_child(credits)
	_mode_option.clear()
	for t in MODE_TEXTS:
		_mode_option.add_item(t)
	_mode_option.item_selected.connect(_on_mode_selected)
	_size_option.item_selected.connect(_on_size_selected)
	_flash_option.clear()
	for t in FLASH_TEXTS:
		_flash_option.add_item(t)
	_flash_option.item_selected.connect(_on_flash_selected)
	_language_option.item_selected.connect(_on_language_selected)
	%CloseButton.pressed.connect(close)
	# 언어가 바뀌어 라벨 폭이 달라지면 언어 줄을 다시 맞춘다 (번역된 뒤에 오는 신호라 새 폭으로 잰다)
	for l in _grid_labels():
		l.minimum_size_changed.connect(_align_language_label)
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	# ESC 는 창을 닫고, 그 밖의 입력도 뒤 화면(타이틀 메뉴·사무소 숫자키)으로 넘기지 않는다
	if event.is_action_pressed("ui_cancel"):
		close()
	get_viewport().set_input_as_handled()


## 저장된 값으로 옵션을 채우고 창을 보인다
func open() -> void:
	_refresh()
	show()
	_mode_option.grab_focus()
	if pause_game:
		get_tree().paused = true


## 창을 숨기고 (pause_game 이면 일시정지를 풀고) closed 를 보낸다
func close() -> void:
	hide()
	if pause_game:
		get_tree().paused = false
	closed.emit()


## 옵션들을 GameSettings 의 지금 값에 맞춘다
func _refresh() -> void:
	var d: DisplaySettings = GameSettings.display
	_mode_option.select(d.mode)
	# 창 크기 목록: 지금 모니터 해상도에 들어가는 것만 (작업 표시줄 포함 전체 기준), 고른 값은 메타데이터(Vector2i)로
	_size_option.clear()
	var screen := DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
	for s in DisplaySettings.sizes_fitting(screen):
		_size_option.add_item("%d × %d" % [s.x, s.y])
		_size_option.set_item_metadata(_size_option.item_count - 1, s)
		if s == d.window_size:
			_size_option.select(_size_option.item_count - 1)
	_size_option.disabled = d.mode == DisplaySettings.Mode.FULLSCREEN
	_flash_option.select(0 if GameSettings.screen_flash else 1)
	# 언어 줄: 타이틀에서만 보임. 이름은 각 언어 자기 이름 그대로, 지금 locale 앞 2글자와 같은 줄을 고른다
	%LanguageRow.visible = show_language
	_align_language_label()
	# 숨겨진 언어 줄을 제외하고 음량 슬라이더도 탭과 방향키로 순회한다.
	var chain: Array[Control] = [_flash_option, _levels[0], _levels[1]]
	if show_language:
		chain.append(_language_option)
	chain.append(%CloseButton)
	for i in range(1, chain.size()):
		var prev := chain[i - 1]
		var next := chain[i]
		prev.focus_next = prev.get_path_to(next)
		prev.focus_neighbor_bottom = prev.focus_next
		next.focus_previous = next.get_path_to(prev)
		next.focus_neighbor_top = next.focus_previous
	_language_option.clear()
	var current := (GameSettings.locale if GameSettings.locale != "" else GameSettings.DEFAULT_LOCALE).substr(0, 2)
	for lang in GameSettings.LANGUAGES:
		_language_option.add_item(lang[1])
		_language_option.set_item_metadata(_language_option.item_count - 1, lang[0])
		if lang[0] == current:
			_language_option.select(_language_option.item_count - 1)


## 줄 라벨 폭을 위 격자의 라벨 열 폭에 맞춰 드롭다운 시작 x 를 정렬한다 (폭은 테마 글꼴·언어에 따라 달라서 실행 때 잼)
func _align_language_label() -> void:
	var label_w := 0.0
	for l in _grid_labels():
		label_w = maxf(label_w, l.get_combined_minimum_size().x)
	%LanguageRow/LanguageLabel.custom_minimum_size.x = label_w


## 위 격자의 라벨들 (언어 줄을 뺀 줄 이름)
func _grid_labels() -> Array[Label]:
	return [$Dim/Box/Margin/Rows/Grid/ModeLabel, $Dim/Box/Margin/Rows/Grid/SizeLabel, $Dim/Box/Margin/Rows/Grid/FlashLabel, _level_labels[0], _level_labels[1]]


func _on_mode_selected(index: int) -> void:
	GameSettings.set_mode(index as DisplaySettings.Mode)
	_size_option.disabled = index == DisplaySettings.Mode.FULLSCREEN


func _on_size_selected(index: int) -> void:
	GameSettings.set_window_size(_size_option.get_item_metadata(index))


func _on_flash_selected(index: int) -> void:
	GameSettings.set_screen_flash(index == 0)


func _on_language_selected(index: int) -> void:
	GameSettings.set_locale(_language_option.get_item_metadata(index))
