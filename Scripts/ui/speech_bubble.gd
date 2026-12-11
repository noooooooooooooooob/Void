class_name SpeechBubble
extends Control
## 컷신 말풍선 (INARI 식). 조연형(이름표 + 작은 검은 상자 + 꼬리)과 일러스트형(넓은 반투명 띠 + 한쪽 끝 반신 일러스트)이 한 씬에 있고
## show_line 이 portrait 유무로 하나를 고른다. 컷신 재생기(Cutscene)가 대사 줄마다 쓰며, 입력은 받지 않는다 — 다음 입력은 재생기가 처리.
## 순서: 일러스트 → (portrait_lead 초 뒤) 상자·이름표 → 글자가 한 자씩 → 다 찍히면 노란 ▼.

## 줄 끝까지 글자가 다 찍혔을 때(한 줄에 한 번). 재생기가 이 신호 뒤부터 "다음" 입력을 받는다.
signal typing_finished

## 글자 찍는 속도 (초당 글자 수, 0 초과)
@export var chars_per_second := 30.0
## 일러스트가 뜬 뒤 상자가 나오고 글자가 찍히기 시작하기까지 초 (일러스트형만)
@export var portrait_lead := 0.15
## 화면 가장자리에서 띄울 거리 (px)
@export var screen_margin := 16.0
## 조연형 상자 글 최대 폭 (px)
@export var plain_max_width := 520.0
## 일러스트형 띠 글 폭 (px)
@export var portrait_text_width := 760.0
## 일러스트 그림 크기 (px, 띠 높이보다 위로 솟음)
@export var portrait_art_size := Vector2(240, 320)
## 상자 안쪽 여백 (px)
@export var box_padding := Vector2(20, 14)

const _TAIL_GAP := 2.0

var _typing := false
var _lead_left := 0.0
var _shown := 0.0
var _total := 0
var _text_label: Label
var _portrait_mode := false

@onready var _plain: Control = %Plain
@onready var _plain_name: Label = %PlainName
@onready var _plain_box: PanelContainer = %PlainBox
@onready var _plain_text: Label = %PlainText
@onready var _tail: TextureRect = %Tail
@onready var _portrait: Control = %Portrait
@onready var _portrait_box: PanelContainer = %PortraitBox
@onready var _portrait_text: Label = %PortraitText
@onready var _portrait_art: TextureRect = %PortraitArt
@onready var _portrait_name: Label = %PortraitName
@onready var _next_mark: Label = %NextMark

func _ready() -> void:
	_plain.hide()
	_portrait.hide()
	_next_mark.hide()

## 한 줄을 띄운다. anchor = 화자 머리 위 화면 좌표(말풍선 꼬리가 가리킬 곳). portrait 가 null 이면 조연형.
func show_line(speaker_name: String, text: String, portrait: Texture2D, anchor: Vector2) -> void:
	show()
	var screen := get_viewport_rect()
	position = Vector2.ZERO
	size = screen.size
	_next_mark.hide()
	_portrait_mode = portrait != null
	_plain.visible = not _portrait_mode
	_portrait.visible = _portrait_mode
	_text_label = _portrait_text if _portrait_mode else _plain_text
	_text_label.text = text
	_total = text.length()
	_shown = 0.0
	_text_label.visible_characters = 0
	if _portrait_mode:
		_layout_portrait(speaker_name, text, portrait, anchor, screen)
	else:
		_layout_plain(speaker_name, text, anchor, screen)
	# 일러스트형은 일러스트가 먼저 — 상자·이름표·글자는 lead 뒤에
	_lead_left = portrait_lead if _portrait_mode else 0.0
	_portrait_box.visible = _portrait_mode and _lead_left <= 0.0
	_portrait_name.visible = _portrait_box.visible
	_typing = true
	# 빈 줄은 바로 끝내되, 재생기가 show_line 뒤에 신호를 연결하므로 emit 은 미룬다
	if _total == 0 and _lead_left <= 0.0:
		finish_typing.call_deferred()

## 글자를 줄 끝까지 바로 보여 주고 ▼ 를 띄운다. 이미 끝났으면 아무 일 없음 (신호는 줄마다 한 번).
func finish_typing() -> void:
	if not _typing:
		return
	_typing = false
	_lead_left = 0.0
	if _portrait_mode:
		_portrait_box.show()
		_portrait_name.show()
	_text_label.visible_characters = -1
	_next_mark.show()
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
		_portrait_name.show()
		delta = -_lead_left
		_lead_left = 0.0
	_shown += delta * chars_per_second
	_text_label.visible_characters = int(_shown)
	if int(_shown) >= _total:
		finish_typing()

# 글 크기를 미리 재서 상자 크기를 정한다 (찍는 동안 상자가 커지지 않게, 줄 바꿈 높이도 프레임 없이 계산)
func _measure(label: Label, text: String, max_width: float) -> Vector2:
	var font := label.get_theme_font("font")
	var fsize := label.get_theme_font_size("font_size")
	var one := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
	var w := minf(one.x, max_width)
	var multi := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, w, fsize)
	return Vector2(maxf(w, 1.0), maxf(multi.y, font.get_height(fsize)))

func _layout_plain(speaker_name: String, text: String, anchor: Vector2, screen: Rect2) -> void:
	_plain_name.text = speaker_name
	var tsize := _measure(_plain_text, text, plain_max_width)
	_plain_text.custom_minimum_size = tsize
	_plain_text.size = tsize
	# 안쪽 여백은 상자 스타일의 content margin 으로 (글이 상자 안에서 여백을 두고 놓임). 오른쪽엔 ▼ 자리를 더 둔다
	var mark_w := _next_mark.get_minimum_size().x
	var sb := _plain_box.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	sb.content_margin_left = box_padding.x
	sb.content_margin_right = box_padding.x + mark_w
	sb.content_margin_top = box_padding.y
	sb.content_margin_bottom = box_padding.y
	_plain_box.add_theme_stylebox_override("panel", sb)
	var box_size := Vector2(tsize.x + box_padding.x * 2.0 + mark_w, tsize.y + box_padding.y * 2.0)
	_plain_box.size = box_size
	_plain_name.size = _plain_name.get_minimum_size()
	var name_h := _plain_name.size.y
	var tail_size := _tail.texture.get_size() if _tail.texture else Vector2(16, 10)
	_tail.size = tail_size
	# 이름표 + 상자 + 꼬리를 한 덩어리로 보고, 꼬리 끝이 anchor 에 오도록 놓은 뒤 화면 안으로 민다
	var group := Vector2(maxf(box_size.x, _plain_name.size.x), name_h + box_size.y + tail_size.y)
	var x := anchor.x - box_size.x * 0.5
	# 위에 자리가 없으면(화자가 화면 위쪽) 화자 아래로 내리고 꼬리를 뒤집어 위(화자)를 가리키게 한다
	var below := anchor.y - group.y - _TAIL_GAP < screen.position.y + screen_margin
	_tail.flip_v = below
	var rect := Rect2(Vector2(x, anchor.y + _TAIL_GAP if below else anchor.y - group.y - _TAIL_GAP), group)
	rect = clamp_into(rect, screen, screen_margin)
	if below:
		# 위에서부터: 꼬리 → 상자 → 이름표(상자 밖 아래 왼쪽)
		_tail.position.y = rect.position.y
		_plain_box.position = Vector2(rect.position.x, rect.position.y + tail_size.y)
		_plain_name.position = Vector2(rect.position.x, _plain_box.position.y + box_size.y)
	else:
		_plain_name.position = rect.position
		_plain_box.position = rect.position + Vector2(0, name_h)
		_tail.position.y = _plain_box.position.y + box_size.y
	# 꼬리는 상자 폭 안에서 anchor 쪽으로
	_tail.position.x = clampf(anchor.x - tail_size.x * 0.5, _plain_box.position.x + 6.0, _plain_box.position.x + box_size.x - tail_size.x - 6.0)
	_place_mark(_plain_box, _plain_text, sb)

func _layout_portrait(speaker_name: String, text: String, portrait: Texture2D, anchor: Vector2, screen: Rect2) -> void:
	_portrait_name.text = speaker_name
	_portrait_art.texture = portrait
	var art := portrait_art_size
	_portrait_art.size = art
	var tsize := _measure(_portrait_text, text, portrait_text_width)
	_portrait_text.custom_minimum_size = tsize
	_portrait_text.size = tsize
	# 일러스트가 있는 쪽 = 화자가 화면 왼쪽 절반이면 왼쪽. 그쪽 띠 여백을 일러스트 폭만큼 넓힘
	var art_left := anchor.x < screen.size.x * 0.5
	var overlap := art.x * 0.35
	var pad_art := art.x - overlap + box_padding.x
	var mark_w := _next_mark.get_minimum_size().x
	var pad_far := box_padding.x + mark_w if art_left else box_padding.x
	var box_h := maxf(tsize.y + box_padding.y * 2.0, 96.0)
	var box_size := Vector2(tsize.x + pad_art + pad_far, box_h)
	var sb := _portrait_box.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	sb.content_margin_left = pad_art if art_left else pad_far
	sb.content_margin_right = pad_far if art_left else pad_art
	sb.content_margin_top = box_padding.y
	sb.content_margin_bottom = box_padding.y
	_portrait_box.add_theme_stylebox_override("panel", sb)
	_portrait_box.size = box_size
	_portrait_name.size = _portrait_name.get_minimum_size()
	var name_h := _portrait_name.size.y
	# 일러스트는 띠 위로 솟으므로 덩어리 높이 = max(일러스트, 이름표 + 띠)
	var group_h := maxf(art.y, name_h + box_h)
	var group := Vector2(box_size.x + overlap, group_h)
	var rect := Rect2(Vector2(anchor.x - group.x * 0.5, anchor.y - group.y - _TAIL_GAP), group)
	rect = clamp_into(rect, screen, screen_margin)
	var box_pos := Vector2(0.0, rect.end.y - box_h)
	# 일러스트가 한쪽 끝에서 띠 밖으로 overlap 만큼 걸침
	if art_left:
		_portrait_art.position = Vector2(rect.position.x, rect.end.y - art.y)
		box_pos.x = rect.position.x + overlap
		_portrait_art.flip_h = false
		_portrait_name.position = Vector2(box_pos.x + box_size.x - _portrait_name.size.x, box_pos.y - name_h)
	else:
		box_pos.x = rect.position.x
		_portrait_art.position = Vector2(rect.end.x - art.x, rect.end.y - art.y)
		_portrait_name.position = Vector2(box_pos.x, box_pos.y - name_h)
	_portrait_box.position = box_pos
	_place_mark(_portrait_box, _portrait_text, sb)

# ▼ 는 글 영역 오른쪽 아래 끝 바로 옆 (여백 안이라 글과 안 겹침)
func _place_mark(box: Control, label: Label, sb: StyleBoxFlat) -> void:
	_next_mark.size = _next_mark.get_minimum_size()
	var text_pos := box.position + Vector2(sb.content_margin_left, sb.content_margin_top)
	_next_mark.position = Vector2(text_pos.x + label.size.x + 2.0, text_pos.y + label.size.y - _next_mark.size.y)
