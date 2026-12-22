class_name Cutscene
extends Node2D
## 컷신 재생기. 씬의 %AnimationPlayer 의 "play" 애니메이션을 재생하다가 타임라인의 Call Method 키 `say(키)` 에서 멈추고,
## 대사 표(CSV)에서 화자를 찾아 그 배우(CutsceneActor) 머리 위에 말풍선을 띄운다.
## 입력(ui_accept·마우스 왼쪽): 글을 찍는 중이면 한 번에 다 보이고, 다 찍혔으면 말풍선을 닫고 애니메이션을 이어 간다.
## 애니메이션이 끝나면 finished 를 내고, next_scene 이 있으면 그 씬으로 간다. 말풍선은 씬의 %BubbleLayer(CanvasLayer) 아래에 둔다.
## 씬에 %Controls(CutsceneControls)가 있으면 숨기기·자동·기록·건너뛰기 버튼도 쓴다 (없어도 재생은 된다).

## 애니메이션이 끝나 컷신이 끝났을 때
signal finished

## 재생할 애니메이션 이름
const ANIM := &"play"
## 대사 글 안에서 주인공 이름으로 바뀌는 자리표시자
const PLAYER_NAME_TAG := "{player_name}"
## 주인공 이름 번역 키. 이름 입력 기능이 아직 없어서 모든 저장에서 이 이름을 쓴다
const PLAYER_NAME_KEY := "NAME_HERO"

## 대사 표 CSV 경로 (keys·_speaker·_expression·언어 열)
@export_file("*.csv") var dialogue_csv: String = ""
## 컷신이 끝나면 넘어갈 씬 (비면 그대로 둠)
@export_file("*.tscn") var next_scene: String = ""
## 대사 줄마다 띄울 말풍선 씬
@export var bubble_scene: PackedScene = preload("res://Scenes/ui/speech_bubble/speech_bubble.tscn")
## 화자 SpeakerData(.tres) 폴더
@export var speakers_dir: String = SpeakerData.DIR
## 자동 진행: 글이 다 찍힌 뒤 다음 줄로 넘어가기까지 기본 초
@export var auto_delay := 1.0
## 자동 진행: 글자 하나마다 더 기다리는 초 (긴 줄일수록 오래 보여 준다)
@export var auto_delay_per_char := 0.04

## 가장 최근 경고 글 (테스트가 확인할 수 있게 push_warning 과 같이 남김)
var last_warning := ""
## 가장 최근 말풍선이 가리킨 화면 좌표
var last_anchor := Vector2.ZERO

var _table: DialogueTable
var _bubble: SpeechBubble
var _waiting := false
# 말하는 동안 애니메이션이 끝에 닿았으면 재개할 때 바로 끝낸다
var _anim_done := false
# 말하는 중에(같은 프레임에 키가 겹쳐) 들어온 say 키는 줄 서서 차례로 말한다
var _queue: Array[String] = []
# finished 는 컷신당 한 번만 (끝 시각의 say 와 animation_finished 순서가 어긋나도)
var _finished_emitted := false
# 마지막으로 say 가 불린 애니메이션 시각과 그 시각에 말한 키들.
# 정확히 키 시각에서 멈췄다가 재개하면 엔진이 같은 키를 다시 부르므로, 같은 시각의 같은 키는 한 번만 말한다
var _said_at := -1.0
var _said_keys: Array[String] = []
# 자동 진행이 켜져 있는지, 다 찍힌 줄을 보여 준 지 몇 초인지
var _auto := false
var _auto_shown := 0.0
# 숨기기로 말풍선과 버튼을 감춘 상태인지
var _ui_hidden := false
# 지금까지 나온 대사 (기록 창용). {"name": 이름, "text": 대사}
var _history: Array[Dictionary] = []

@onready var _player: AnimationPlayer = %AnimationPlayer
@onready var _layer: CanvasLayer = %BubbleLayer
@onready var _controls: CutsceneControls = get_node_or_null("%Controls")

func _ready() -> void:
	_table = DialogueTable.load_csv(dialogue_csv)
	if StageRun.story_part == "intro":
		# 튜토리얼에서만 사무소와 동일한 64px 배우를 쓴다. 일지의 단독 재생은 유지한다.
		var skins := {"hero":"protagonist","brandt":"wes_brandt","holt":"kasper_holt","ines":"ines_halver"}
		for actor in find_children("*","CutsceneActor",true,false):
			var sprite := actor.get_node_or_null("Sprite") as AnimatedSprite2D
			if sprite and skins.has(actor.speaker_id):
				sprite.sprite_frames = CrewArt.frames(skins[actor.speaker_id])
				sprite.offset = Vector2(0,-32)
				sprite.scale *= 2.
				sprite.play(&"idle")
	# Call Method 키가 끝 신호보다 늦게 도는 일이 없게, 씬 설정과 무관하게 즉시 호출로 고정
	_player.callback_mode_method = AnimationMixer.ANIMATION_CALLBACK_MODE_METHOD_IMMEDIATE
	_player.animation_finished.connect(_on_animation_finished)
	if _controls:
		_controls.hide_pressed.connect(set_ui_hidden.bind(true))
		_controls.auto_toggled.connect(set_auto)
		_controls.log_pressed.connect(_on_log_pressed)
		_controls.skip_pressed.connect(skip)
	_player.play(ANIM)

# 자동 진행: 다 찍힌 줄을 글 길이만큼 보여 준 뒤 넘긴다. 숨긴 동안은 못 읽으므로 기다린다
# (기록 창이 열린 동안은 게임이 멈춰 이 함수도 돌지 않는다)
func _process(delta: float) -> void:
	if not _auto or _ui_hidden or _bubble == null or _bubble.is_typing():
		return
	_auto_shown += delta
	if _auto_shown >= auto_delay + auto_delay_per_char * _history[-1]["text"].length():
		advance()

## 말풍선이 떠 있으면 true (입력 대기 중)
func is_waiting() -> bool:
	return _waiting

## 타임라인 Call Method 키가 부르는 함수. 키의 대사를 띄우고 애니메이션을 멈춘다.
func say(key: String) -> void:
	var now := _player.current_animation_position
	if not is_equal_approx(now, _said_at):
		_said_at = now
		_said_keys.clear()
	elif _said_keys.has(key):
		return  # 재개하면서 다시 불린 키
	_said_keys.append(key)
	_speak(key)

# 대사 한 줄을 띄우고 멈춘다 (say 와 줄 선 대사가 함께 쓴다)
func _speak(key: String) -> void:
	# 이미 말하는 중이면 (지연 pause 전에 같은 프레임의 다음 키가 불린 경우) 순서를 기다린다
	if _waiting:
		_queue.append(key)
		return
	if not _table.has_line(key):
		_warn("대사 표에 없는 키: %s" % key)
		return
	_close_bubble()
	var speaker_id := _table.speaker_of(key)
	# 지금 언어 칸이 비었으면 경고만 — tr 이 fallback(한국어)로 보여 줌
	var locale := TranslationServer.get_locale()
	if _table.is_blank(key, locale):
		_warn("대사 %s 의 %s 칸이 비어 있음 (한국어로 대신 보임)" % [key, locale])
	var data := SpeakerData.find(speakers_dir, speaker_id)
	var speaker_name := tr(data.name_key) if data else speaker_id
	if data == null:
		_warn("화자 SpeakerData 없음: %s" % speaker_id)
	var portrait: Texture2D = null
	if data and data.has_portrait():
		portrait = data.portrait_for(_table.expression_of(key))
	last_anchor = _anchor_of(speaker_id)
	_bubble = bubble_scene.instantiate() as SpeechBubble
	_layer.add_child(_bubble)
	var text := line_text(key)
	_bubble.show_line(speaker_name, text, portrait, last_anchor)
	_history.append({"name": speaker_name, "text": text})
	_auto_shown = 0.0
	_waiting = true
	# 즉시 호출 콜백 안에서 pause 하면 트랙 캐시가 비워져 뒤 트랙 처리에서 엔진이 죽는다 → 콜백이 끝난 뒤에 멈춘다.
	# 그 사이 한 프레임 더 흘러도 _waiting 이라 새 say 는 줄을 서고, 끝 신호는 _anim_done 이 받는다.
	_pause_if_waiting.call_deferred()

## 키의 대사 글 (지금 언어). `{player_name}` 은 주인공 이름으로 바꾼다.
func line_text(key: String) -> String:
	return tr(key).replace(PLAYER_NAME_TAG, tr(PLAYER_NAME_KEY))

# 지연 호출: 그 사이 advance 로 이미 재개됐다면 멈추지 않는다
func _pause_if_waiting() -> void:
	if _waiting and is_instance_valid(_player):
		_player.pause()

## 입력 하나. 찍는 중이면 끝까지 보이고, 다 찍혔으면 말풍선을 닫고 이어 재생한다.
func advance() -> void:
	if _bubble == null:
		return
	if _bubble.is_typing():
		_bubble.finish_typing()
		return
	_close_bubble()
	_waiting = false
	# 줄 선 say 가 있으면 재개하지 않고 바로 다음 줄을 말한다
	while not _queue.is_empty():
		var next: String = _queue.pop_front()
		_speak(next)
		if _waiting:
			return
	var anim := _player.get_animation(ANIM)
	# 말하는 중에 끝에 닿았거나, 끝 시각에 말한 경우 — 다시 play 하면 처음부터 돌 수 있으니 바로 끝낸다
	if _anim_done or _player.current_animation_position >= anim.length - 0.0001:
		_finish()
	else:
		_player.play()

## 자동 진행을 켜거나 끈다. 켜면 지금 줄부터 시간을 새로 잰다.
func set_auto(on: bool) -> void:
	_auto = on
	_auto_shown = 0.0

## 자동 진행이 켜져 있으면 true.
func is_auto() -> bool:
	return _auto

## 말풍선과 버튼을 감추거나(그림만 보기) 다시 보인다.
func set_ui_hidden(on: bool) -> void:
	_ui_hidden = on
	_layer.visible = not on
	_auto_shown = 0.0
	if _controls:
		_controls.set_bar_visible(not on)

## 말풍선과 버튼을 감춘 상태면 true.
func is_ui_hidden() -> bool:
	return _ui_hidden

## 지금까지 나온 대사 (말한 순서, {"name": 이름, "text": 대사}).
func history() -> Array[Dictionary]:
	return _history

## 남은 대사와 움직임을 건너뛰고 컷신을 바로 끝낸다.
func skip() -> void:
	_queue.clear()
	_close_bubble()
	_waiting = false
	_player.pause()
	_finish()

func _on_log_pressed() -> void:
	_controls.open_log(_history)

func _unhandled_input(event: InputEvent) -> void:
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	# 숨긴 상태의 첫 입력은 화면을 되돌리기만 하고 대사는 넘기지 않는다
	if _ui_hidden:
		if click or (event is InputEventKey and event.pressed):
			set_ui_hidden(false)
			get_viewport().set_input_as_handled()
		return
	if _bubble == null:
		return
	if click or event.is_action_pressed("ui_accept"):
		advance()
		get_viewport().set_input_as_handled()

func _on_animation_finished(_anim_name: StringName) -> void:
	if _waiting:
		_anim_done = true
		return
	_finish()

func _finish() -> void:
	if _finished_emitted:
		return
	_finished_emitted = true
	_anim_done = false
	finished.emit()
	if StageRun.story_part == "intro":
		match dialogue_csv.get_file():
			"scene_01.csv":
				next_scene = "res://Scenes/cutscenes/scene_02_first_office.tscn"
			"scene_02.csv":
				next_scene = "res://Scenes/cutscenes/scene_03_train.tscn"
			"scene_03.csv":
				StageRun.story_part = "arrival"
				next_scene = FirstFloor.STORY
	if next_scene != "":
		get_tree().change_scene_to_file.call_deferred(next_scene)

func _close_bubble() -> void:
	if _bubble:
		_bubble.queue_free()
		_bubble = null

# 화자 배우의 머리 위. 같은 화자가 여럿이면 보이는 배우가 먼저 (배경 그림에 그려진 인물용 배우가 따로 있을 수 있음).
# 배우가 없으면 경고 + 화면 위 가운데
func _anchor_of(speaker_id: String) -> Vector2:
	var hidden: CutsceneActor = null
	for node in find_children("*", "CutsceneActor", true, false):
		var actor := node as CutsceneActor
		if actor.speaker_id != speaker_id:
			continue
		if actor.is_visible_in_tree():
			return actor.head_screen_position()
		if hidden == null:
			hidden = actor
	if hidden:
		return hidden.head_screen_position()
	_warn("화자 %s 의 배우(CutsceneActor)가 없음" % speaker_id)
	return Vector2(get_viewport_rect().size.x * 0.5, 120.0)

func _warn(text: String) -> void:
	last_warning = text
	push_warning(text)
