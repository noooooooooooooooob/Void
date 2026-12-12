class_name Cutscene
extends Node2D
## 컷신 재생기. 씬의 %AnimationPlayer 의 "play" 애니메이션을 재생하다가 타임라인의 Call Method 키 `say(키)` 에서 멈추고,
## 대사 표(CSV)에서 화자를 찾아 그 배우(CutsceneActor) 머리 위에 말풍선을 띄운다.
## 입력(ui_accept·마우스 왼쪽): 글을 찍는 중이면 한 번에 다 보이고, 다 찍혔으면 말풍선을 닫고 애니메이션을 이어 간다.
## 애니메이션이 끝나면 finished 를 내고, next_scene 이 있으면 그 씬으로 간다. 말풍선은 씬의 %BubbleLayer(CanvasLayer) 아래에 둔다.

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

@onready var _player: AnimationPlayer = %AnimationPlayer
@onready var _layer: CanvasLayer = %BubbleLayer

func _ready() -> void:
	_table = DialogueTable.load_csv(dialogue_csv)
	# Call Method 키가 끝 신호보다 늦게 도는 일이 없게, 씬 설정과 무관하게 즉시 호출로 고정
	_player.callback_mode_method = AnimationMixer.ANIMATION_CALLBACK_MODE_METHOD_IMMEDIATE
	_player.animation_finished.connect(_on_animation_finished)
	_player.play(ANIM)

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
	_bubble.show_line(speaker_name, line_text(key), portrait, last_anchor)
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

func _unhandled_input(event: InputEvent) -> void:
	if _bubble == null:
		return
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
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
	if next_scene != "":
		get_tree().change_scene_to_file.call_deferred(next_scene)

func _close_bubble() -> void:
	if _bubble:
		_bubble.queue_free()
		_bubble = null

# 화자 배우의 머리 위. 배우가 없으면 경고 + 화면 위 가운데
func _anchor_of(speaker_id: String) -> Vector2:
	for node in find_children("*", "CutsceneActor", true, false):
		if (node as CutsceneActor).speaker_id == speaker_id:
			return (node as CutsceneActor).head_screen_position()
	_warn("화자 %s 의 배우(CutsceneActor)가 없음" % speaker_id)
	return Vector2(get_viewport_rect().size.x * 0.5, 120.0)

func _warn(text: String) -> void:
	last_warning = text
	push_warning(text)
