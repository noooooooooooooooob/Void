class_name IntentIcon
extends TextureRect
## 적 머리 위의 행동 예고 아이콘 하나 (2026-12-08, 설계 docs/superpowers/specs/2026-12-08-enemy-intent-design.md).
## UnitToken 이 적의 예고(BattleUnit.intents) 개수만큼 intent_icon.tscn 을 복제해 IntentRow 에 둔다.
## 마우스를 올리면 hovered 를 알리고, 전투 화면이 카드 정보와 대상 강조를 띄운다. 떼면 unhovered.

## 마우스가 이 아이콘에 올라왔을 때 (어느 적의 어느 예고인지)
signal hovered(unit: BattleUnit, intent: EnemyIntent)
## 마우스가 이 아이콘에서 떠났을 때
signal unhovered()

## 종류별 그림. EnemyIntent.Kind 순서 (공격, 방어, 이동, 기타). 임시 그림은 Art/ui/intent/ — 교체 가능.
@export var icons: Array[Texture2D] = []

## 이 아이콘이 보여 주는 예고의 주인 (적)
var unit: BattleUnit
## 이 아이콘이 보여 주는 예고
var intent: EnemyIntent


func _ready() -> void:
	mouse_entered.connect(func(): hovered.emit(unit, intent))
	mouse_exited.connect(func(): unhovered.emit())


## 보여 줄 예고를 정하고 종류에 맞는 그림으로 바꾼다.
func set_intent(owner_unit: BattleUnit, shown: EnemyIntent) -> void:
	unit = owner_unit
	intent = shown
	var kind := EnemyIntent.kind_of(shown.card if shown else null)
	texture = icons[kind] if kind < icons.size() else null
