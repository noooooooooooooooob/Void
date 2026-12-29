class_name IntentIcon
extends Control
## 적 머리 위의 할 일 딱지 하나: 무엇을 할지(그림)와 얼마나(숫자) (2026-12-08, 설계 docs/superpowers/specs/2026-12-08-enemy-intent-design.md).
## UnitToken 이 적의 예고(BattleUnit.intents) 개수만큼 intent_icon.tscn 을 복제해 IntentRow 에 둔다.
## 마우스를 올리면 hovered 를 알리고, 전투 화면이 카드 정보와 대상 강조를 띄운다. 떼면 unhovered.

## 마우스가 이 딱지에 올라왔을 때 (어느 적의 어느 예고인지)
signal hovered(unit: BattleUnit, intent: EnemyIntent)
## 마우스가 이 딱지에서 떠났을 때
signal unhovered()

## 종류별 그림. EnemyIntent.Kind 순서 (공격, 방어, 이동, 기타)
@export var icons: Array[Texture2D] = []
## 종류별 색 (그림과 테두리). 순서는 icons 와 같다
@export var colors: Array[Color] = []

## 이 딱지가 보여 주는 예고의 주인 (적)
var unit: BattleUnit
## 이 딱지가 보여 주는 예고
var intent: EnemyIntent

## 지금 보이는 그림 (종류에 맞는 icons)
var texture: Texture2D:
	get:
		return %Icon.texture

var _kind := 0
var _lit := false


func _ready() -> void:
	mouse_entered.connect(func(): hovered.emit(unit, intent))
	mouse_exited.connect(func(): unhovered.emit())
	%Box.minimum_size_changed.connect(_fit)
	_fit()


## 보여 줄 예고를 정하고 종류에 맞는 그림과 색으로 바꾼다. amount = 지금 대상에게 줄 결과값 (0 이면 숫자 없음)
func set_intent(owner_unit: BattleUnit, shown: EnemyIntent, amount := 0) -> void:
	unit = owner_unit
	intent = shown
	_kind = EnemyIntent.kind_of(shown.card if shown else null)
	%Icon.texture = icons[_kind] if _kind < icons.size() else null
	%Number.text = str(amount)
	%Number.visible = amount > 0
	_paint()
	_fit()


## 이 예고를 보고 있거나 지금 쓰는 중이면 테두리가 등불색
func set_lit(on: bool) -> void:
	_lit = on
	_paint()


func _paint() -> void:
	var c: Color = colors[_kind] if _kind < colors.size() else Color.WHITE
	%Icon.modulate = c
	%Edge.modulate = UiInk.LAMP if _lit else c


# 숫자 자릿수에 맞춰 너비를 정한다
func _fit() -> void:
	custom_minimum_size.x = %Box.get_combined_minimum_size().x
