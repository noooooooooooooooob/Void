@tool
class_name CardView
extends Control
## 카드 한 장 (`Scenes/ui/card_view/card_view.tscn`). 손패·보상·상점·강화·덱 보기가 모두 이 씬 하나를 쓰고, set_card() 로 내용을 채운다.
##
## - 접힌 모습(compact) = 그림 + 이름 + 큰 숫자. 펼친 모습 = 설명까지.
## - 비용 = 왼쪽 위 불꽃 수, 분류 = 그림 바탕색(공격 빨강 / 스킬 파랑 / 특수 보라), 큰 숫자 = CardNumbers
##   (전투 밖은 비율, 전투 안은 BattleSession.card_numbers() 의 결과값을 show_numbers() 로 넣는다).
## - 강화한 카드는 종이가 금빛이다 (2026-11-17 사용자 결정: "+N" 배지 대신 카드 모양으로 구분).
## - 마우스를 올리면 옆에 이 카드가 거는 상태와 키워드의 뜻이 뜬다 (자리가 모자라면 왼쪽).
## - 노드의 자리·글씨·그림은 씬에서 고친다. 그림 아래의 것들은 %Body 안에 있고, 그림 높이에 따라 %Body 가 통째로 움직인다.

## 숫자 하나의 틀 (숫자 수만큼 복제)
const CHIP := preload("res://Scenes/ui/card_view/card_chip.tscn")
## 옆에 뜨는 설명 하나의 틀 (상태·키워드 수만큼 복제)
const TIP := preload("res://Scenes/ui/card_view/card_tip.tscn")
## 이름의 글씨 (테마 변형). 앞의 것부터 써 보고 칸보다 길면 다음 것으로
const NAME_STYLES: Array[StringName] = [&"PaperStrong", &"PaperText", &"PaperSmall"]

@export_group("크기")  # i18n-ignore 에디터 인스펙터 묶음 이름
## 접힌 모습(이름과 큰 숫자만)인지
@export var compact := false:
	set(on):
		if compact == on:
			return
		compact = on
		_lay_out()
## 접힌 모습의 크기 (px)
@export var compact_size := Vector2(210, 300)
## 접힌 모습의 그림 높이 (px)
@export var compact_picture := 102.0
## 펼친 모습의 너비 (px)
@export var full_width := 300.0
## 펼친 모습의 그림 높이 (px)
@export var full_picture := 144.0
## 펼친 모습의 높이 (px). 0 이면 설명 길이에 맞춘다. 정해 두면 설명이 길 때 그림이 먼저 줄어들고, 그래도 모자라면 카드가 길어진다
@export var full_height := 0.0
## 높이를 정했을 때 그림이 줄어들 수 있는 가장 낮은 높이 (px)
@export var smallest_picture := 90.0
## 설명이 이 줄 수를 넘으면 (높이가 정해져 있지 않을 때) 카드가 옆으로 먼저 넓어진다
@export var most_lines := 6
## 그렇게 넓어질 수 있는 가장 넓은 너비 (px)
@export var widest := 396.0
## 큰 숫자가 없는 카드에서 설명이 시작되는 자리 (그림 아래에서, px)
@export var text_top_alone := 60.0
## 설명 아래의 빈 자리 (px)
@export var bottom_margin := 21.0

@export_group("모습")  # i18n-ignore 에디터 인스펙터 묶음 이름
## 고른 카드의 테두리를 보일지
@export var selected := false:
	set(on):
		selected = on
		if is_node_ready():
			%Select.visible = on
## 강화한 카드의 종이에 곱하는 색 (금빛)
@export var upgraded_tint := Color(1.0, 0.87, 0.55)
## 지금 못 쓰는 카드의 글자색
@export var dimmed_text := Color("c9bfa6")
## 설명에서 숫자·상태를 돋보이게 하는 색
@export var mark_color := Color("a8281c")

@export_group("설명 쪽지")  # i18n-ignore 에디터 인스펙터 묶음 이름
## 마우스를 올리면 스스로 쪽지를 띄울지. 손패는 전투 화면이 카드를 올린 뒤에 직접 띄운다
@export var tips_on_hover := true
## 카드에서 쪽지까지의 거리 (px). x = 옆, y = 카드 위에서 아래로
@export var tips_offset := Vector2(18, 120)
## 키워드 데이터(KeywordData .tres)가 있는 폴더. 카드에는 키워드 id 만 있어서 여기서 이름·설명을 찾는다
@export var keyword_dir := "res://cards/keywords"

## 지금 보이는 카드
var card: CardData

var _owner_data: UnitData       # 카드 주인 (그림에 쓴다)
var _frames: SpriteFrames       # 이 전투에서만 쓰는 주인의 그림
var _numbers: CardNumbers       # 지금 적힌 숫자들
var _dimmed := false
var _keywords: Array[KeywordData] = []  # 이 카드의 키워드 중 데이터 파일이 있는 것
var _text_y := 0.0              # 씬에서 정한 설명의 자리 (%Body 안)


func _ready() -> void:
	_text_y = %Text.position.y
	# 에디터에서 이 씬 자체를 고치는 중이면 예시 글이 그대로 보이게 아무것도 바꾸지 않는다
	if Engine.is_editor_hint() and get_tree().edited_scene_root == self:
		return
	%Select.visible = selected
	%Tips.visible = false
	set_process(false)
	mouse_entered.connect(func(): if tips_on_hover: show_tips())
	mouse_exited.connect(func(): if tips_on_hover: hide_tips())
	# set_card() 가 _ready 전에 불렸으면 여기서 마저 채운다
	if card:
		set_card(card, _owner_data, _frames)


## 보여 줄 카드. unit = 카드 주인(그림에 그 캐릭터의 동작을 쓴다, 모르면 null), frames = 이 전투에서만 쓰는 그림.
## 큰 숫자는 전투 밖의 비율로 적힌다. 전투 안에서는 이어서 show_numbers() 를 부른다.
func set_card(c: CardData, unit: UnitData = null, frames: SpriteFrames = null) -> void:
	card = c
	_owner_data = unit
	_frames = frames
	if not is_node_ready():
		return
	# 1. 그림과 종이
	%Picture.show_card(c, unit, frames)
	%Sheet.modulate = upgraded_tint if is_upgraded(c) else Color.WHITE
	# 2. 비용: 불꽃. 0 이면 "0", 자리보다 많으면 불꽃 하나와 숫자
	var flames: Array = %Flames.get_children()
	var many := c.sp > flames.size()
	%Flames.visible = c.sp > 0
	for i in flames.size():
		flames[i].visible = i < (1 if many else c.sp)
	%CostText.visible = c.sp <= 0 or many
	%CostText.text = str(maxi(c.sp, 0))
	# 3. 이름
	%Name.text = c.loc_name() if c.loc_name() != "" else tr("UI_COMMON_UNNAMED")
	# 4. 키워드: 파일이 없는 것(웹 에디터에서 지운 것)은 건너뛴다
	_keywords.clear()
	for id in c.keywords:
		var kw := KeywordData.find(keyword_dir, id)
		if kw:
			_keywords.append(kw)
	# 5. 숫자와 설명
	show_numbers(CardNumbers.of_card(c))


## 큰 숫자를 바꾼다 (전투 안의 결과값: BattleSession.card_numbers)
func show_numbers(n: CardNumbers) -> void:
	_numbers = n
	if not is_node_ready():
		return
	for old in %Numbers.get_children():
		%Numbers.remove_child(old)
		old.queue_free()
	for item in n.items:
		%Numbers.add_child(CHIP.instantiate())
	%Numbers.visible = not n.items.is_empty()
	_paint()
	_lay_out()


## 지금 적힌 숫자들의 글 (테스트에서 확인용)
func number_texts() -> Array:
	return %Numbers.get_children().map(func(c): return c.text)


## 지금 쓸 수 없는 카드를 어둡게
func set_dimmed(on: bool) -> void:
	if _dimmed == on:
		return
	_dimmed = on
	_paint()


## 지금 어둡게 보이는지
func is_dimmed() -> bool:
	return _dimmed


## 뒷면으로 보일지 (드로우 연출: 덱에서 날아오는 동안 뒷면, 손패에서 뒤집히며 앞면)
func set_face_down(on: bool) -> void:
	%Back.visible = on


## 지금 뒷면으로 보이는지
func is_face_down() -> bool:
	return %Back.visible


## c 가 강화한 카드인지. 강화 카드는 원래 카드 .tres 안에 든 리소스라 경로가 "파일::id" 모양이다
static func is_upgraded(c: CardData) -> bool:
	return c != null and c.resource_path.contains("::")


# ---------------- 옆의 설명 쪽지 ----------------

## 쪽지로 뜰 것들의 제목: 거는 상태들, 키워드들 (테스트에서 확인용)
func tip_titles() -> Array:
	var out := []
	for s in (_numbers.statuses if _numbers else []):
		out.append(s.loc_name())
	for kw in _keywords_to_tell():
		out.append(kw.loc_name())
	return out


# 설명할 키워드. 이 카드가 거는 상태와 이름이 같은 것(예: 도발)은 상태 쪽에서 이미 설명한다
func _keywords_to_tell() -> Array:
	var told := (_numbers.statuses if _numbers else []).map(func(s): return s.loc_name())
	return _keywords.filter(func(kw): return not told.has(kw.loc_name()))


## 이 카드가 거는 상태와 키워드의 뜻을 카드 옆에 띄운다. 띄운 동안은 카드를 따라다닌다
func show_tips() -> void:
	if card == null or tip_titles().is_empty():
		return
	for old in %Tips.get_children():
		%Tips.remove_child(old)
		old.queue_free()
	for s in _numbers.statuses:
		var bad := s.tag == BattleTypes.StatusTag.DEBUFF
		_add_tip(s.loc_name(), s.loc_description(), s.icon, UiInk.RED if bad else s.icon_color, UiInk.RED if bad else UiInk.WHITE)
	for kw in _keywords_to_tell():
		_add_tip(kw.loc_name(), kw.loc_description() if kw.loc_description() != "" else tr("UI_CARD_NO_DESC"), null, Color.WHITE, UiInk.LAMP)
	%Tips.visible = true
	%Tips.reset_size()
	_place_tips()
	set_process(true)


## 쪽지를 숨긴다
func hide_tips() -> void:
	%Tips.visible = false
	set_process(false)


func _add_tip(title: String, body: String, symbol: Texture2D, color: Color, title_color: Color) -> void:
	var tip: InfoTip = TIP.instantiate()
	%Tips.add_child(tip)
	tip.show_text(title, body, symbol, color, title_color)


func _process(_delta: float) -> void:
	_place_tips()


# 카드 오른쪽에, 자리가 모자라면 왼쪽에. 위아래도 화면 안으로
func _place_tips() -> void:
	var tips: Control = %Tips
	tips.size = tips.get_combined_minimum_size()
	var view := get_viewport_rect().size
	var x := global_position.x + size.x + tips_offset.x
	if x + tips.size.x > view.x:
		x = global_position.x - tips_offset.x - tips.size.x
	var y := clampf(global_position.y + tips_offset.y, 0.0, maxf(0.0, view.y - tips.size.y))
	tips.global_position = Vector2(maxf(0.0, x), y).round()


# ---------------- 모습 ----------------

# 쓸 수 있는 카드와 없는 카드의 색
func _paint() -> void:
	if not is_node_ready() or _numbers == null:
		return
	%Text.text = _marked(card.loc_description())
	%Dark.visible = _dimmed
	%Picture.dimmed = _dimmed
	for l in [%Name, %Text]:
		var key := "default_color" if l is RichTextLabel else "font_color"
		if _dimmed:
			l.add_theme_color_override(key, dimmed_text)
		else:
			l.remove_theme_color_override(key)
	for f in %Flames.get_children():
		f.modulate = Color(1, 1, 1, 0.45) if _dimmed else Color.WHITE
	var base: Color = %Picture.colors()[0]
	for i in _numbers.items.size():
		%Numbers.get_child(i).set_item(_numbers.items[i], base, _dimmed)


# 크기를 정하고 안의 것들을 놓는다
func _lay_out() -> void:
	if not is_node_ready() or card == null:
		return
	var text: RichTextLabel = %Text
	var side := text.position.x
	text.visible = not compact
	var text_y := _text_y if %Numbers.visible else text_top_alone
	# 1. 크기: 접힌 모습은 정해진 크기, 펼친 모습은 설명 길이에 맞춘다
	var s := compact_size
	var picture := compact_picture
	if not compact:
		s.x = full_width
		picture = full_picture
		text.size.x = s.x - side * 2.0
		# 설명이 아주 길면 옆으로 먼저 넓어진다
		while full_height <= 0.0 and text.get_line_count() > most_lines and s.x < widest:
			s.x = minf(s.x + 24.0, widest)
			text.size.x = s.x - side * 2.0
		var text_h := float(text.get_content_height())
		text.size.y = text_h
		s.y = picture + text_y + text_h + bottom_margin
		# 높이를 정해 둔 카드: 모자라면 그림을 줄이고, 그래도 모자라면 길어진다
		if full_height > 0.0:
			picture = maxf(picture - maxf(s.y - full_height, 0.0), minf(smallest_picture, picture))
			s.y = maxf(full_height, picture + text_y + text_h + bottom_margin)
	# 2. 놓기
	custom_minimum_size = s
	size = s
	%Picture.size = Vector2(s.x - %Picture.position.x * 2.0, picture)
	%Body.position.y = picture
	text.position.y = text_y
	_fit_name(s.x - side * 2.0 + 6.0)
	_fit_numbers(s.x - side - 9.0)


# 이름이 칸보다 길면 작은 글씨로 (그래도 길면 끝을 줄인다)
func _fit_name(width: float) -> void:
	var l: Label = %Name
	l.size.x = width
	for style in NAME_STYLES:
		l.theme_type_variation = style
		if l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x <= width:
			break


# 숫자 줄이 칸보다 길면 사이를 좁히고, 그래도 길면 작은 글씨로, 마지막에는 줄 전체를 줄인다
func _fit_numbers(width: float) -> void:
	var row: Control = %Numbers
	var first := 0 if _numbers.in_battle else 1
	var need := 0.0
	# [글씨 (CardChip.styles 의 번호), 기호와 숫자 사이, 숫자끼리 사이]. 큰 숫자는 글자 안에 이미 빈 자리가 있어 좁게
	for step in [[first, 6 if first == 0 else 9, 18], [first, 6, 12], [1, 6, 12], [2, 6, 12], [3, 6, 12], [3, 3, 6]]:
		for chip: CardChip in row.get_children():
			chip.set_style(step[0], step[1])
		row.add_theme_constant_override("separation", step[2])
		need = row.get_combined_minimum_size().x
		if need <= width:
			break
	row.size = Vector2.ZERO
	row.scale = Vector2.ONE * minf(1.0, width / maxf(need, 1.0))


# 설명 글: 비율과 HP·SP 수치, 이 카드가 거는 상태를 붉게
func _marked(text: String) -> String:
	# 어두운 바탕(못 쓰는 카드)에서는 붉은 글씨가 안 보인다
	if _dimmed:
		return text.replace("[", "[lb]")
	var names := PackedStringArray()
	for s in _numbers.statuses:
		if s.loc_name() != "":
			names.append(s.loc_name().replace("(", "\\(").replace(")", "\\)") + "(?: \\d+)?")
	return marked(text, mark_color, names)


## 설명 글의 비율(ATK 60%)과 HP·SP 수치를 color 로 칠한 BBCode. more = 더 칠할 말 (정규식). 본능 카드도 쓴다
static func marked(text: String, color: Color, more := PackedStringArray()) -> String:
	var parts := PackedStringArray(["(?:[가-힣A-Za-z]+ )?[+-]?\\d+%", "(?:HP|SP) [+-]?\\d+"])  # i18n-ignore 한글 글자를 찾는 규칙
	parts.append_array(more)
	return RegEx.create_from_string("|".join(parts)).sub(text.replace("[", "[lb]"), "[color=#%s]$0[/color]" % color.to_html(false), true)
