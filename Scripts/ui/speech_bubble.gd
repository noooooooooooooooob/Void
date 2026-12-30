class_name SpeechBubble
extends Control
## 말풍선 (`Scenes/ui/speech_bubble/speech_bubble.tscn`): 흰 상자 안에 이름과 대사.
## 보통 말풍선(말하는 사람 머리 위 + 꼬리)과 일러스트 말풍선(넓은 상자 + 한쪽 끝에 반신 그림)이 한 씬에 있고,
## show_line 이 portrait 유무로 하나를 고른다. 컷신(Cutscene)이 대사 줄마다, 사무소(OfficeRoom)가 직원이 말할 때 쓴다.
## 입력은 받지 않는다 — 다음 입력은 부른 쪽이 처리한다. 순서: 일러스트 → (portrait_lead 초 뒤) 상자 → 글자가 한 자씩 → 다음 표시.
## 글꼴·색·상자 모양·안쪽 여백은 씬(테마 SpeechBox)에서 고친다.

## 줄 끝까지 글자가 다 찍혔을 때(한 줄에 한 번). 재생기가 이 신호 뒤부터 "다음" 입력을 받는다.
signal typing_finished

## 글자 찍는 속도 (초당 글자 수, 0 초과)
@export var chars_per_second := 30.0
## 일러스트가 뜬 뒤 상자가 나오고 글자가 찍히기 시작하기까지 초 (일러스트 말풍선만)
@export var portrait_lead := 0.15
## 다 찍히면 깜빡이는 "다음" 표시를 보일지 (저절로 사라지는 말풍선은 끔)
@export var show_mark := true
## 화면 가장자리에서 띄울 거리 (px)
@export var screen_margin := 24.0
## 대사 한 줄의 폭 (px): 보통 / 일러스트
@export var plain_text_width := 612.0
@export var portrait_text_width := 760.0
## 다음 표시의 자리: 대사 오른쪽 끝에서 / 상자 아래 끝에서 (px)
@export var mark_offset := Vector2(6, -30)
## 일러스트 그림 크기 (px, 상자보다 위로 솟음)
@export var portrait_art_size := Vector2(240, 320)
## 일러스트가 상자 안으로 들어오는 비율
@export_range(0.0, 1.0, 0.05) var portrait_inside := 0.65

## 꼬리 끝과 가리키는 곳 사이 (px)
const _TAIL_GAP := 3.0
## 꼬리가 상자 모서리에서 떨어지는 거리 (px)
const _TAIL_EDGE := 12.0

var _typing := false
var _lead_left := 0.0
var _shown := 0.0
var _total := 0
var _text_label: Label
var _portrait_mode := false

@onready var _plain: Control = %Plain
@onready var _plain_box: PanelContainer = %PlainBox
@onready var _tail: TextureRect = %Tail
@onready var _portrait: Control = %Portrait
@onready var _portrait_box: PanelContainer = %PortraitBox
@onready var _portrait_art: TextureRect = %PortraitArt
@onready var _next_mark: Control = %NextMark


func _ready() -> void:
	_plain.hide()
	_portrait.hide()
	_next_mark.hide()


## 한 줄을 띄운다. anchor = 말하는 사람 머리 위 화면 좌표(꼬리가 가리킬 곳). portrait 가 null 이면 보통 말풍선.
func show_line(speaker_name: String, text: String, portrait: Texture2D, anchor: Vector2) -> void:
	show()
	var screen := get_viewport_rect()
	position = Vector2.ZERO
	size = screen.size
	_next_mark.hide()
	_portrait_mode = portrait != null
	_plain.visible = not _portrait_mode
	_portrait.visible = _portrait_mode
	_text_label = %PortraitText if _portrait_mode else %PlainText
	_text_label.text = text
	_total = text.length()
	_shown = 0.0
	_text_label.visible_characters = 0
	if _portrait_mode:
		%PortraitName.text = speaker_name
		_layout_portrait(portrait, anchor, screen)
	else:
		%PlainName.text = speaker_name
		_layout_plain(anchor, screen)
	# 일러스트 말풍선은 일러스트가 먼저 — 상자와 글자는 lead 뒤에
	_lead_left = portrait_lead if _portrait_mode else 0.0
	_portrait_box.visible = _portrait_mode and _lead_left <= 0.0
	_typing = true
	# 빈 줄은 바로 끝내되, 재생기가 show_line 뒤에 신호를 연결하므로 emit 은 미룬다
	if _total == 0 and _lead_left <= 0.0:
		finish_typing.call_deferred()


## 글자를 줄 끝까지 바로 보여 주고 다음 표시를 띄운다. 이미 끝났으면 아무 일 없음 (신호는 줄마다 한 번).
func finish_typing() -> void:
	if not _typing:
		return
	_typing = false
	_lead_left = 0.0
	_portrait_box.visible = _portrait_mode
	_text_label.visible_characters = -1
	if show_mark:
		_next_mark.show()
		%Blink.stop()
		%Blink.play(&"blink")
	typing_finished.emit()


## 아직 글자를 찍는 중이면 true (lead 대기 포함).
func is_typing() -> bool:
	return _typing


## rect 를 screen 안(margin 만큼 띄움)으로 민다. 너무 커서 안 들어가면 왼쪽·위 여백에 붙인다.
static func clamp_into(rect: Rect2, screen: Rect2, margin: float) -> Rect2:
	var out := rect
	var min_pos := screen.position + Vector2(margin, margin)
	var max_pos := screen.end - Vector2(margin, margin) - rect.size
	out.position.x = maxf(min_pos.x, minf(rect.position.x, max_pos.x))
	out.position.y = maxf(min_pos.y, minf(rect.position.y, max_pos.y))
	return out


func _process(delta: float) -> void:
	if not _typing:
		return
	if _lead_left > 0.0:
		_lead_left -= delta
		if _lead_left > 0.0:
			return
		# lead 가 끝나면 상자를 띄우고 글자 찍기 시작
		_portrait_box.show()
		delta = -_lead_left
		_lead_left = 0.0
	_shown += delta * chars_per_second
	_text_label.visible_characters = int(_shown)
	if int(_shown) >= _total:
		finish_typing()


# 대사가 다 찍혔을 때의 크기로 상자를 미리 맞춘다 (찍는 동안 상자가 커지지 않게)
func _fit(box: PanelContainer, width: float) -> void:
	var label := _text_label
	label.custom_minimum_size = Vector2(width, 0.0)
	label.size = Vector2(width, 0.0)
	label.custom_minimum_size.y = label.get_line_count() * (label.get_line_height() + label.get_theme_constant("line_spacing"))
	box.size = box.get_combined_minimum_size()


func _layout_plain(anchor: Vector2, screen: Rect2) -> void:
	_fit(_plain_box, plain_text_width)
	var box_size := _plain_box.size
	var tail_size := _tail.size
	# 상자 + 꼬리를 한 덩어리로 보고, 꼬리 끝이 anchor 에 오도록 놓은 뒤 화면 안으로 민다
	var group := Vector2(box_size.x, box_size.y + tail_size.y)
	# 위에 자리가 없으면(말하는 사람이 화면 위쪽) 아래로 내리고 꼬리를 뒤집는다
	var below := anchor.y - group.y - _TAIL_GAP < screen.position.y + screen_margin
	_tail.flip_v = below
	var y := anchor.y + _TAIL_GAP if below else anchor.y - group.y - _TAIL_GAP
	var rect := clamp_into(Rect2(Vector2(anchor.x - box_size.x * 0.5, y), group), screen, screen_margin)
	_plain_box.position = rect.position + Vector2(0.0, tail_size.y if below else 0.0)
	_tail.position.y = rect.position.y if below else rect.position.y + box_size.y
	# 꼬리는 상자 폭 안에서 anchor 쪽으로
	_tail.position.x = clampf(anchor.x - tail_size.x * 0.5, rect.position.x + _TAIL_EDGE, rect.end.x - tail_size.x - _TAIL_EDGE)
	_snap([_plain_box, _tail])
	_place_mark(_plain_box, 0.0)


func _layout_portrait(portrait: Texture2D, anchor: Vector2, screen: Rect2) -> void:
	_portrait_art.texture = portrait
	_portrait_art.size = portrait_art_size
	# 1. 일러스트가 있는 쪽 = 말하는 사람이 화면 왼쪽 절반이면 왼쪽. 그쪽 상자 여백을 일러스트만큼 넓힌다
	var art_left := anchor.x < screen.size.x * 0.5
	var inside := roundi(portrait_art_size.x * portrait_inside)
	%PortraitPad.add_theme_constant_override("margin_left", inside if art_left else 0)
	%PortraitPad.add_theme_constant_override("margin_right", 0 if art_left else inside)
	_fit(_portrait_box, portrait_text_width)
	# 2. 일러스트는 상자 위로 솟는다. 덩어리째 화면 안으로
	var box_size := _portrait_box.size
	var outside := portrait_art_size.x - inside
	var group := Vector2(box_size.x + outside, maxf(portrait_art_size.y, box_size.y))
	var rect := clamp_into(Rect2(Vector2(anchor.x - group.x * 0.5, anchor.y - group.y - _TAIL_GAP), group), screen, screen_margin)
	_portrait_box.position = Vector2(rect.position.x + (outside if art_left else 0.0), rect.end.y - box_size.y)
	_portrait_art.position = Vector2(rect.position.x if art_left else rect.end.x - portrait_art_size.x, rect.end.y - portrait_art_size.y)
	_portrait_art.flip_h = not art_left
	_snap([_portrait_box, _portrait_art])
	_place_mark(_portrait_box, inside if art_left else 0.0)


# 다음 표시: 대사 오른쪽, 상자의 아래쪽
func _place_mark(box: Control, pad: float) -> void:
	var left := box.get_theme_stylebox("panel").get_content_margin(SIDE_LEFT)
	_next_mark.position = (box.position + Vector2(left + pad + _text_label.custom_minimum_size.x, box.size.y) + mark_offset).round()


# 도트 격자가 흐려지지 않게 정수 자리로
func _snap(nodes: Array) -> void:
	for node: Control in nodes:
		node.position = node.position.round()
