@tool
class_name StackCountValue
extends ValueSource
## 어떤 상태의 현재 수치를 배율로 쓴다. 상태가 없으면 0.
## 예) 출혈 피해 = 고정 피해 1 × 출혈 수치 → StackCountValue("bleed")

## 수치를 볼 상태 id
@export var status_id: String
## 누구의 수치를 볼지. OWNER = 상태 주인(카드에서는 사용자), ACTOR = 행위자,
## TARGET = 지금 효과를 받는 대상(없으면 카드의 첫 대상). 예) 흡혈: 대상의 출혈
@export var of: BattleTypes.Who = BattleTypes.Who.OWNER
## 수치의 몇 % 를 배율로 쓸지 (100 = 그대로). 예) 흡혈: 대상 출혈의 절반 → 50
@export var percent: float = 100.0


func _init(id: String = "", who: int = BattleTypes.Who.OWNER) -> void:
	status_id = id
	of = who


func evaluate(ctx: EffectContext) -> float:
	var u := ctx.who(of)
	return float(u.stacks_of(status_id)) * percent / 100.0 if u else 0.0
