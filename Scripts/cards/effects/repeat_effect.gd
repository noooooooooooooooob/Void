@tool
class_name RepeatEffect
extends CardEffect
## 반복 효과. 안의 효과들을 count 번 차례로 실행한다 (회마다 치명·코인·출혈 판정이 따로).
## 카드의 대상(ctx.targets)이 모두 죽으면 남은 회는 하지 않고, 버린 피해만 화면에 알린다 (DamageEffect.skip). target 칸은 쓰지 않는다 (안의 효과가 정함).
## 예) 본능의 발톱: count = 혈안 레벨 + 1 (StatusLevelValue), 안에 피해 40% (홍연 3단계 2026-12-05)

## 반복 횟수 (내림). 비우면 1
@export var count: ValueSource
## 회마다 실행할 효과들
@export var effects: Array[CardEffect] = []


## 손패 표시용 수치 = 첫 안쪽 효과의 1회분 값
func preview_amount(ctx: EffectContext) -> int:
	for e in effects:
		if e:
			return e.preview_amount(ctx)
	return -1


# 전투 밖에서는 몇 번인지 몰라 1회분만 적는다
func add_numbers(ctx: EffectContext, out: CardNumbers) -> void:
	out.add_repeated(effects, ctx, floori(count.evaluate(ctx)) if ctx and count else 1)


func forecast(ctx: EffectContext, out: BattleForecast) -> void:
	for i in floori(count.evaluate(ctx)) if count else 1:
		if not ctx.targets.is_empty() and not ctx.targets.any(out.survives):
			return
		for e in effects:
			if e:
				e.forecast(ctx, out)


func apply(ctx: EffectContext) -> void:
	var n := floori(count.evaluate(ctx)) if count else 1
	for i in n:
		# 대상이 있었는데 모두 죽었으면 멈춘다 (근접 대상은 바뀌지 않는다)
		if not ctx.targets.is_empty() and ctx.targets.all(func(u): return not u.alive):
			for k in range(i, n):
				for e in effects:
					if e is DamageEffect:
						e.skip(ctx)
			return
		for e in effects:
			if e:
				e.apply(ctx)
