class_name StatusIcon
extends Control
## 전투 상태 패널(UnitStatusRow)의 상태 아이콘 한 칸 (status_icon.tscn 의 루트).
## 그림(StatusData.icon)이 있으면 그림, 없으면 분류 색 네모 + 이름 첫 글자. 오른쪽 아래에 수치.
## 마우스를 올리면 Godot 기본 툴팁에 status_tooltip.tscn 을 넣어 보여 준다 (설계 2026-12-02-status-icons-design.md).
## 툴팁은 올린 그 순간 만들므로, 상태가 붙은 뒤 생긴 추가 설명 줄(StatusInstance.notes)도 바로 보인다.

## 툴팁 상자 씬 (제목·설명·추가 줄)
const TOOLTIP_SCENE := "res://Scenes/ui/battle_screen/status_tooltip.tscn"

## 보여 주는 상태 데이터
var data: StatusData
## 보여 주는 수치 (연출 중이면 스냅숏 값)
var stacks: int = 0
## 상태를 가진 유닛 (추가 설명 줄을 찾을 때 씀). 없으면 추가 줄 없음.
var owner_unit: BattleUnit

@onready var _fallback: ColorRect = %Fallback      # 그림이 없을 때 분류 색 네모
@onready var _letter: Label = %Letter              # 그림이 없을 때 이름 첫 글자
@onready var _picture: TextureRect = %Picture      # 상태 그림
@onready var _stacks: Label = %Stacks              # 오른쪽 아래 수치


## 그림이 없을 때 쓸 분류 색: 버프 파랑 / 디버프 빨강 / 패시브 회색
static func fallback_color(tag: int) -> Color:
	match tag:
		BattleTypes.StatusTag.DEBUFF:
			return Color(0.8, 0.27, 0.27)
		BattleTypes.StatusTag.PASSIVE:
			return Color(0.45, 0.45, 0.5)
	return Color(0.27, 0.47, 0.85)


## 보여 줄 상태를 정한다. status_owner 는 추가 설명 줄을 찾을 유닛 (없어도 됨).
func set_status(status: StatusData, count: int, status_owner: BattleUnit = null) -> void:
	data = status
	stacks = count
	owner_unit = status_owner
	# 1. 그림 또는 임시 표시
	var has_icon := status.icon != null
	_picture.texture = status.icon
	_picture.visible = has_icon
	_fallback.visible = not has_icon
	_letter.visible = not has_icon
	_fallback.color = fallback_color(status.tag)
	_letter.text = _label_name().left(1).to_upper()
	# 2. 수치: 수치를 쓰는 상태만
	_stacks.visible = status.uses_stacks
	_stacks.text = str(count)
	# 3. 툴팁: 글자가 비어 있으면 Godot 이 툴팁을 띄우지 않으므로 이름을 넣어 둔다 (내용은 _make_custom_tooltip)
	tooltip_text = _label_name()


## Godot 이 툴팁을 띄울 때 부른다: 그 순간의 설명으로 툴팁 상자를 만든다.
func _make_custom_tooltip(_for_text: String) -> Object:
	if data == null:
		return null
	var tip: Control = load(TOOLTIP_SCENE).instantiate()
	# 제목: 이름 + 수치 (수치를 안 쓰는 상태는 이름만)
	var title: Label = tip.get_node("%Title")
	title.text = "%s %d" % [_label_name(), stacks] if data.uses_stacks else _label_name()
	# 설명: 비어 있으면 숨김
	var body: Label = tip.get_node("%Body")
	body.text = data.loc_description()
	body.visible = not data.loc_description().is_empty()
	# 추가 줄: 유닛의 지금 상태 인스턴스에서 (연출 중 이미 사라진 상태면 없음)
	# 강조 줄(highlighted_note)은 툴팁 씬의 강조 색으로 — 혈안의 지금 단계 줄 (홍연 2단계 2026-12-05)
	var notes := PackedStringArray()
	var highlighted := -1
	if owner_unit:
		var inst := owner_unit.get_status(data.id)
		if inst:
			notes = inst.notes
			highlighted = inst.highlighted_note
	var lines := PackedStringArray()
	for i in notes.size():
		# 줄 글자의 [ 가 BBCode 로 읽히지 않게
		var line := notes[i].replace("[", "[lb]")
		if i == highlighted:
			line = "[color=#%s]%s[/color]" % [tip.highlight_color.to_html(false), line]
		lines.append(line)
	var notes_label: RichTextLabel = tip.get_node("%Notes")
	notes_label.text = "\n".join(lines)
	notes_label.visible = not notes.is_empty()
	return tip


## 화면에 쓸 이름 (이름이 비면 id)
func _label_name() -> String:
	return data.loc_name() if not data.loc_name().is_empty() else data.id
