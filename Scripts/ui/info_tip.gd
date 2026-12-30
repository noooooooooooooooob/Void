class_name InfoTip
extends PanelContainer
## 설명 쪽지 (`Scenes/ui/info_tip/info_tip.tscn`). 상태 기호·날씨에 마우스를 올리면 바로 뜻을 보여 준다.
## 부르는 화면이 show_status()·show_text() 로 채우고 place() 로 자리를 정한다. 마우스가 떠나면 hide().

## 추가 설명 한 줄 (줄 수만큼 복제)
const LINE := preload("res://Scenes/ui/info_tip/info_tip_line.tscn")

## 상태 설명의 너비 (px)
@export var status_width := 612.0
## 짧은 설명의 가장 넓은 너비 (px). 글이 짧으면 글에 맞춘다
@export var text_width := 510.0
## 이 안에서만 움직인다 (px). 비우면 화면 전체
@export var area := Rect2()

var _placed := false
var _at := Vector2.ZERO
var _grow_left := false
var _above := false


func _ready() -> void:
	# 줄바꿈으로 높이가 뒤늦게 정해져도 화면 안에 있게
	resized.connect(_fit)


## 상태 하나의 설명으로 채우고 보인다. owner_unit 이 있으면 지금 붙어 있는 상태의 레벨과 추가 설명 줄도 보인다
func show_status(data: StatusData, count: int, owner_unit: BattleUnit = null) -> void:
	var inst := owner_unit.get_status(data.id) if owner_unit else null
	_head(data.loc_name() if data.loc_name() != "" else data.id, data.icon, data.icon_color)
	%Title.remove_theme_color_override("font_color")
	# 숫자: 레벨이 있는 상태는 레벨과 코인, 아니면 숫자의 뜻에 맞는 말
	%Count.visible = data.uses_stacks
	%Count.text = _count_text(data, count, inst)
	# 좋은 효과인지 나쁜 효과인지
	%Kind.visible = true
	match data.tag:
		BattleTypes.StatusTag.DEBUFF:
			_kind("UI_STATUS_KIND_BAD", UiInk.BAD)
		BattleTypes.StatusTag.BUFF:
			_kind("UI_STATUS_KIND_GOOD", UiInk.GOOD)
		_:
			_kind("UI_STATUS_KIND_PASSIVE", UiInk.GREY)
	_body(data.loc_description(), status_width)
	_notes(inst.notes if inst else PackedStringArray(), inst.highlighted_note if inst else -1)
	show()


## 제목과 본문만 있는 짧은 설명 (날씨·결정·잠식·카드가 거는 상태). symbol 은 흰 도트 그림, color 는 그 색
func show_text(title: String, body: String, symbol: Texture2D = null, color := Color.WHITE, title_color := Color.WHITE) -> void:
	_head(title, symbol, color)
	%Title.add_theme_color_override("font_color", title_color)
	%Count.visible = false
	%Kind.visible = false
	_body(body, 0.0)
	_notes(PackedStringArray(), -1)
	show()


## 왼쪽 위(grow_left 면 오른쪽 위) 모서리를 at 에 둔다. 밖으로 나가면 안으로 밀어 넣는다
func place(at: Vector2, grow_left := false) -> void:
	_above = false
	_place(at, grow_left)


## 화면의 네모 around 바로 위에, 가운데를 맞춰 둔다 (상점의 물건). 밖으로 나가면 안으로 밀어 넣는다
func place_above(around: Rect2) -> void:
	_above = true
	_place(Vector2(around.get_center().x, around.position.y), false)


func _place(at: Vector2, grow_left: bool) -> void:
	_placed = true
	_at = at
	_grow_left = grow_left
	reset_size()
	_fit()


func _fit() -> void:
	# 다른 상자 안에 줄 세워 쓸 때(카드 설명)는 그 상자가 자리를 정한다
	if not _placed:
		return
	var box := area if area.has_area() else Rect2(Vector2.ZERO, get_viewport_rect().size)
	var p := _at - (Vector2(size.x * 0.5, size.y) if _above else Vector2(size.x if _grow_left else 0.0, 0.0))
	position = p.clamp(box.position, (box.end - size).max(box.position)).round()


func _head(title: String, symbol: Texture2D, color: Color) -> void:
	%Title.text = title
	%Symbol.texture = symbol
	%Symbol.modulate = color
	%Symbol.visible = symbol != null


func _kind(key: String, color: Color) -> void:
	%Kind.text = tr(key)
	%Kind.add_theme_color_override("font_color", color)


func _count_text(data: StatusData, count: int, inst: StatusInstance) -> String:
	if data.show_level and inst:
		var next := LevelUpEffect.next_cost(inst)
		if next < 0:
			return tr("UI_STATUS_LEVEL_MAX") % inst.level
		return tr("UI_STATUS_LEVEL").format({"level": inst.level, "coins": count, "next": next})
	match data.count_kind:
		StatusData.CountKind.TURNS:
			return tr("UI_STATUS_COUNT_TURNS") % count
		StatusData.CountKind.TIMES:
			return tr("UI_STATUS_COUNT_TIMES") % count
	return tr("UI_STATUS_COUNT_STACKS") % count


# width 가 0 이면 글 너비에 맞추되 text_width 를 넘지 않는다
func _body(text: String, width: float) -> void:
	var l: Label = %Body
	l.text = text
	l.visible = text != ""
	if width <= 0.0:
		var one_line := l.get_theme_font("font").get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
		width = minf(ceilf(one_line) + 3.0, text_width)
	else:
		width -= get_theme_stylebox("panel").get_minimum_size().x
	l.custom_minimum_size.x = width


func _notes(lines: PackedStringArray, current: int) -> void:
	%NotesBox.visible = not lines.is_empty()
	for old in %Notes.get_children():
		%Notes.remove_child(old)
		old.queue_free()
	for i in lines.size():
		var line: InfoTipLine = LINE.instantiate()
		%Notes.add_child(line)
		line.set_line(lines[i], i == current)
