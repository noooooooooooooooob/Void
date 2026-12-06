@tool
class_name EnemyStacksSumValue
extends ValueSource
## 주인(카드에서는 사용자)의 살아 있는 적 전체가 가진 어떤 상태의 수치 합. 전투·주인이 없으면 0.
## 예) 피의 막: 적들의 출혈 수치 합만큼 방어도 → status_id "bleed" (홍연 3단계 2026-12-05)

## 수치를 더할 상태 id
@export var status_id: String


func evaluate(ctx: EffectContext) -> float:
	if ctx.battle == null or ctx.owner == null:
		return 0.0
	var total := 0
	for u in ctx.battle.enemies_of(ctx.owner):
		total += u.stacks_of(status_id)
	return float(total)
