@tool
class_name EventAmountValue
extends ValueSource
## 상태 트리거를 일으킨 이벤트의 수치(피해량, 회복량 등)를 배율로 쓴다. 이벤트가 없으면 0.
## 예) 핏방울: 출혈 피해를 줄 때마다 그 피해량만큼 쌓임 → ModifyStacksEffect(+1 × EventAmountValue)

## 이벤트 수치의 몇 % 를 쓸지. 예) 핏빛 비의 비에 씻긴 상처: 준 피해의 10%
@export var percent := 100.0


func evaluate(ctx: EffectContext) -> float:
	return ctx.event.amount * percent / 100.0 if ctx.event else 0.0
