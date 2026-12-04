@tool
class_name RecordedValue
extends ValueSource
## 이번 효과 실행 중 앞 부품이 ctx.values 에 기록한 값을 배율로 쓴다. 기록이 없으면 0.
## 기록하는 쪽 (홍연 1단계 2026-12-04):
##   "dealt"        — DamageEffect 가 준 최종 피해의 합. 예) 굶주린 광란: 준 피해의 25% 회복
##   "added:<id>"   — ModifyStacksEffect(double) 가 늘린 수치의 합. 예) 딱지: 늘어난 출혈만큼 쉴드
##   "consumed:<id>" — StatusCost 가 소모한 수치 (ConsumedValue 와 같은 값)

## 읽을 ctx.values 의 키
@export var key: String
## 기록된 값의 몇 % 를 배율로 쓸지 (100 = 그대로)
@export var percent: float = 100.0


func evaluate(ctx: EffectContext) -> float:
	return float(ctx.values.get(key, 0)) * percent / 100.0
