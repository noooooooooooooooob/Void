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
## 결과에 더할 값 (기본 0). 값 = plus + 기록 × percent/100.
## 예) 달려들기: key "dashed"(덮치기로 이동한 칸 수), percent 25, plus 1 → 1칸당 피해 +25% (홍연 4단계 2026-12-08)
@export var plus: float = 0.0


## 앞 효과가 실행된 뒤에야 값이 생기므로 손패 미리보기에서는 수치를 숨긴다 (딱지가 "0" 으로 보이지 않게).
func known_in_preview() -> bool:
	return false


func evaluate(ctx: EffectContext) -> float:
	return plus + float(ctx.values.get(key, 0)) * percent / 100.0
