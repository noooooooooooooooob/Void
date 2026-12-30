class_name SettingsPanel
extends Control
## 설정 창. 씬: `Scenes/ui/settings_panel/settings_panel.tscn`. 타이틀·사무소·전투 화면에 하나씩 인스턴스로 들어가 있고
## 타이틀·사무소는 "설정" 버튼이, 전투는 취소할 게 없을 때의 ESC 가 open() 을 부른다 (전투에선 pause_game 켬).
## 왼쪽에서 먹이 밀려와 화면을 덮고 그 위에 줄들이 놓인다. 먹의 움직임은 AnimationPlayer 의 "open"·"close".
## - 고르면 GameSettings(음량은 StageRun.sound)가 바로 적용하고 바로 저장한다
## - 창 크기는 지금 모니터에 들어가는 것만. 전체화면일 때는 못 고른다
## - 언어 줄(%LanguageRow)은 show_language 가 켜진 화면(타이틀)에서만 보인다
## - 닫기 버튼·ESC 로 닫힌다. 떠 있는 동안 뒤 화면은 입력을 받지 않는다
## - 글쇠: ↑/↓ 줄, ←/→ 값 (줄의 순서는 씬에 놓인 순서)

## 창이 닫히고 먹이 다 걷힌 뒤
signal closed

## 켜면 창이 떠 있는 동안 게임을 일시정지한다 (전투 화면: 창 뒤에서 적 차례가 진행되지 않게).
## 창 자체는 씬 루트의 process_mode = ALWAYS 라 멈춘 동안에도 입력을 받는다
@export var pause_game := false
## 켜면 언어 고르는 줄을 보인다 (타이틀 화면만. 사무소·전투에서는 중간에 언어가 바뀌지 않게 숨김)
@export var show_language := false
## 켜면 먹이 닿지 않는 뒤 화면을 어둡게 한다 (타이틀은 그림이 그대로 보이게 끔)
@export var dim_behind := true

var _sizes: Array[Vector2i] = []  # %SizeOption 의 목록과 같은 순서
var _closing := false


func _ready() -> void:
	%ModeOption.picked.connect(_on_mode_picked)
	%SizeOption.picked.connect(func(i): GameSettings.set_window_size(_sizes[i]))
	%FlashOption.picked.connect(func(i): GameSettings.set_screen_flash(i == 0))
	%InkMotion.picked.connect(func(i): GameSettings.set_ink_motion(i == 0))
	%MusicVolume.value_changed.connect(func(v): StageRun.sound.set_level("music", v / 10.0))
	%EffectsVolume.value_changed.connect(_on_effects_changed)
	%LanguageOption.picked.connect(func(i): GameSettings.set_locale(GameSettings.LANGUAGES[i][0]))
	%CloseButton.pressed.connect(close)
	%Player.animation_finished.connect(_on_animation_finished)
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	# ESC 는 창을 닫고, 그 밖의 입력도 뒤 화면(타이틀 메뉴·사무소 숫자키)으로 넘기지 않는다
	if event.is_action_pressed("ui_cancel"):
		close()
	get_viewport().set_input_as_handled()


## 저장된 값으로 줄을 채우고 창을 연다
func open() -> void:
	_closing = false
	_refresh()
	show()
	%Dim.visible = dim_behind
	if pause_game:
		get_tree().paused = true
	_play(&"open")
	%ModeOption.grab_focus(true)


## 창을 닫는다. 먹이 다 걷히면 숨고 (pause_game 이면 일시정지도 풀고) closed 를 보낸다
func close() -> void:
	if not visible or _closing:
		return
	_closing = true
	_play(&"close")


## 창 크기 목록을 모니터 해상도(screen)에 들어가는 것만으로 채운다
func fill_sizes(screen: Vector2i) -> void:
	_sizes = DisplaySettings.sizes_fitting(screen)
	%SizeOption.items = PackedStringArray(_sizes.map(func(s): return "%d × %d" % [s.x, s.y]))
	%SizeOption.selected = maxi(_sizes.find(GameSettings.display.window_size), 0)


## 줄들을 지금 설정 값에 맞춘다
func _refresh() -> void:
	%ModeOption.selected = GameSettings.display.mode
	fill_sizes(DisplayServer.screen_get_size(DisplayServer.window_get_current_screen()))
	%SizeOption.disabled = GameSettings.display.mode == DisplaySettings.Mode.FULLSCREEN
	%FlashOption.selected = 0 if GameSettings.screen_flash else 1
	%InkMotion.selected = 0 if GameSettings.ink_motion else 1
	# 열기만 했는데 저장된 음량이 칸 단위로 반올림되지 않게 신호 없이 넣는다
	%MusicVolume.show_level(roundf(StageRun.sound.music * 10.0))
	%EffectsVolume.show_level(roundf(StageRun.sound.effects * 10.0))
	# 언어 이름은 각 언어 자기 이름 그대로. 지금 언어의 앞 2글자와 같은 것을 켠다
	%LanguageRow.visible = show_language
	var now := (GameSettings.locale if GameSettings.locale != "" else GameSettings.DEFAULT_LOCALE).substr(0, 2)
	for i in %LanguageOption.get_child_count():
		%LanguageOption.get_child(i).text = GameSettings.LANGUAGES[i][1]
		if GameSettings.LANGUAGES[i][0] == now:
			%LanguageOption.selected = i


func _on_mode_picked(index: int) -> void:
	GameSettings.set_mode(index as DisplaySettings.Mode)
	%SizeOption.disabled = index == DisplaySettings.Mode.FULLSCREEN


# 바꾼 크기를 바로 들려준다
func _on_effects_changed(level: float) -> void:
	StageRun.sound.set_level("effects", level / 10.0)
	StageRun.sound.play("glass")


# "먹 움직임"을 끄면 짧게만 움직인다. 테스트(화면 전환이 즉시인 때)에서는 바로 끝난다
func _play(anim: StringName) -> void:
	%Player.play(anim, -1, 1.0 if GameSettings.ink_motion else 3.0)
	if ScreenTransition.instant:
		%Player.advance(%Player.current_animation_length)


func _on_animation_finished(anim: StringName) -> void:
	if anim != &"close" or not _closing:
		return
	_closing = false
	hide()
	if pause_game:
		get_tree().paused = false
	closed.emit()
