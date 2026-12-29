class_name BattleTips
extends Node
## 전투 화면의 설명 쪽지 (`battle_screen.tscn` 의 Tips). 쪽지(InfoTip)는 하나를 같이 쓴다.
## 상태 기호 = 그 유닛 줄 옆, 날씨·결정·잠식 = 그 기호 밑, 순서의 얼굴 = 얼굴 밑.

## 함께 쓰는 쪽지
@export var tip: InfoTip
## 유닛 줄에서 쪽지까지의 거리 (px)
@export var beside_row := 12.0
## 위쪽 기호에서 쪽지까지의 거리 (px)
@export var below_icon := 18.0


## 유닛 줄의 상태 기호에 쪽지를 단다
func watch_row(row: UnitStatusRow) -> void:
	row.status_hovered.connect(_show_status.bind(row))
	row.status_unhovered.connect(tip.hide)


## 위쪽의 날씨·결정·잠식 기호에 쪽지를 단다
func watch_field(icon: FieldIcon) -> void:
	icon.hovered.connect(_show_field)
	icon.unhovered.connect(tip.hide)


## 행동 순서의 얼굴에 쪽지를 단다 (이름과 속도)
func watch_order(order: TurnOrderRow) -> void:
	order.hovered.connect(_show_face)
	order.unhovered.connect(tip.hide)


func _show_status(icon: StatusIcon, row: UnitStatusRow) -> void:
	tip.show_status(icon.data, icon.stacks, icon.owner_unit)
	# 아군 줄은 오른쪽에, 적 줄은 왼쪽에
	var r := row.get_global_rect()
	var ally := row.unit.side == BattleTypes.Side.ALLY
	tip.place(Vector2(r.end.x + beside_row if ally else r.position.x - beside_row, icon.global_position.y), not ally)


func _show_field(icon: FieldIcon) -> void:
	if icon.weather:
		# 이름은 이미 옆에 적혀 있다: 하는 일이 있을 때만
		if not icon.weather.has_effect():
			return
		tip.show_text(icon.weather.loc_name(), icon.weather.loc_description(), icon.weather.symbol, icon.weather.symbol_color)
	elif icon.data:
		tip.show_text(icon.data.loc_name(), icon.data.loc_description(), icon.data.icon, icon.data.icon_color)
	tip.place(Vector2(icon.global_position.x, icon.get_global_rect().end.y + below_icon))


func _show_face(face: TurnPortrait) -> void:
	tip.show_text(face.unit.data.loc_name(), tr("UI_BATTLE_SPEED") % face.speed)
	tip.place(Vector2(face.global_position.x, face.get_global_rect().end.y + below_icon))
