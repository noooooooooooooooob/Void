class_name CutsceneControls
extends CanvasLayer
## 컷신 오른쪽 위 버튼 줄(숨기기·자동·기록·건너뛰기)과 지난 대사 기록 창.
## 컷신 씬에 `%Controls` 로 놓으면 재생기(Cutscene)가 신호를 받아 처리한다. 이 노드는 버튼과 기록 창만 맡는다.
## 기록 창이 열린 동안은 게임을 멈춘다 — 씬 루트의 process_mode 가 Always 라 이 노드만 계속 움직인다.

## 숨기기 버튼을 눌렀을 때
signal hide_pressed
## 자동 버튼을 켜거나 껐을 때
signal auto_toggled(on: bool)
## 기록 버튼을 눌렀을 때 (재생기가 지난 대사를 담아 open_log 를 부른다)
signal log_pressed
## 건너뛰기 버튼을 눌렀을 때
signal skip_pressed

## 기록 한 줄 씬 (루트 CutsceneLogRow)
@export var row_scene: PackedScene

@onready var _bar: Control = %Bar
@onready var _hide_button: Button = %HideButton
@onready var _auto_button: Button = %AutoButton
@onready var _log_button: Button = %LogButton
@onready var _skip_button: Button = %SkipButton
@onready var _log_panel: Control = %LogPanel
@onready var _log_scroll: ScrollContainer = %LogScroll
@onready var _log_list: VBoxContainer = %LogList
@onready var _close_button: Button = %LogCloseButton

func _ready() -> void:
	_log_panel.hide()
	_hide_button.pressed.connect(hide_pressed.emit)
	_auto_button.toggled.connect(auto_toggled.emit)
	_log_button.pressed.connect(log_pressed.emit)
	_skip_button.pressed.connect(skip_pressed.emit)
	_close_button.pressed.connect(close_log)

# 기록 창을 연 채 씬이 사라져도 게임이 멈춘 채로 남지 않게
func _exit_tree() -> void:
	if is_log_open():
		get_tree().paused = false

## 버튼 줄을 보이거나 숨긴다.
func set_bar_visible(on: bool) -> void:
	_bar.visible = on

## 기록 창이 열려 있으면 true.
func is_log_open() -> bool:
	return _log_panel.visible

## 지난 대사를 담아 기록 창을 열고 게임을 멈춘다. lines 는 {"name": 이름, "text": 대사} 를 말한 순서대로.
func open_log(lines: Array[Dictionary]) -> void:
	for old in _log_list.get_children():
		_log_list.remove_child(old)
		old.queue_free()
	for line in lines:
		var row := row_scene.instantiate() as CutsceneLogRow
		_log_list.add_child(row)
		row.set_line(line["name"], line["text"])
	_bar.hide()  # 기록 창 닫기 버튼과 겹쳐 보이지 않게
	_log_panel.show()
	%Player.play(&"open")
	%Player.advance(0.0 if GameSettings.ink_motion else %Player.current_animation_length)
	get_tree().paused = true
	# 줄바꿈 높이가 정해지려면 배치가 두 번 돌아야 한다 → 그 뒤 가장 최근 대사(맨 아래)로 내린다
	await get_tree().process_frame
	await get_tree().process_frame
	_log_scroll.scroll_vertical = int(_log_scroll.get_v_scroll_bar().max_value)

## 기록 창을 닫고 게임을 다시 움직인다.
func close_log() -> void:
	if not is_log_open():
		return
	_log_panel.hide()
	_bar.show()
	get_tree().paused = false

func _unhandled_input(event: InputEvent) -> void:
	if is_log_open() and event.is_action_pressed("ui_cancel"):
		close_log()
		get_viewport().set_input_as_handled()
