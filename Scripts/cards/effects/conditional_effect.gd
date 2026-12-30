@tool
class_name ConditionalEffect
extends CardEffect
## 조건부 효과 묶음. 실행하는 순간 conditions 를 모두 만족할 때만 effects 를 위에서부터 차례로 실행한다.
## 조건은 카드 사용 조건(CardCondition)과 같은 부품을 쓴다 (예: HasStatusCondition — 카드를 쓴 유닛의 상태).
## 앞 효과의 결과(예: 첫 타로 HP 가 깎여 광폭이 됨)를 반영해 그 시점에 판정한다.
## 대상은 안의 효과들이 각자 정한다 (이 부품의 target 칸은 쓰지 않음).
## 예) 광포한 할퀴기: 피해 60% → 출혈 3 → [광폭이면] 피해 60% → 출혈 3 (홍연 1단계 2026-12-04)

## 모두 만족해야 실행한다. 비어 있으면 항상 실행.
@export var conditions: Array[CardCondition] = []
## 조건을 만족하면 실행할 효과들
@export var effects: Array[CardEffect] = []


## 카드에 보일 수치: 지금 조건을 만족하면 안쪽 효과의 첫 수치, 아니면 -1
func preview_amount(ctx: EffectContext) -> int:
	for cond in conditions:
		if cond and not cond.check(ctx):
			return -1
	for effect in effects:
		var amount := effect.preview_amount(ctx) if effect else -1
		if amount >= 0:
			return amount
	return -1


func add_numbers(ctx: EffectContext, out: CardNumbers) -> void:
	if ctx == null:
		out.add_conditional(effects)
	elif conditions.all(func(c): return c == null or c.check(ctx)):
		out.add_repeated(effects, ctx, 1)


func forecast(ctx: EffectContext, out: BattleForecast) -> void:
	for cond in conditions:
		if cond and not cond.check(ctx):
			return
	for effect in effects:
		if effect:
			effect.forecast(ctx, out)


func apply(ctx: EffectContext) -> void:
	for cond in conditions:
		if cond and not cond.check(ctx):
			return
	for effect in effects:
		if effect:
			effect.apply(ctx)
