@tool
class_name MissingHpStepValue
extends ValueSource
## 잃은 HP 를 단계로 끊어 배율로 쓴다: base + per_step × floor(잃은 HP% / step_percent).
## 잃은 HP% 는 MissingHpPercentValue 와 같은 계산 (0~100).
## 예) 광란 "ATK 70%, 잃은 HP 10%당 피해 +10%" → DamageEffect(70, multiplier = 이것(base 1, per_step 0.1))
##     잃은 HP 35% → 3단계 → 1.3 (홍연 1단계 2026-12-04: 10% 단위로 내림)
##     피의 광란 "잃은 HP 10%당 출혈 1" → ApplyStatusEffect(출혈 1, multiplier = 이것(base 0, per_step 1))

## 누구의 HP 를 볼지. OWNER = 상태 주인(카드에서는 사용자), ACTOR = 행위자, TARGET = 대상.
@export var of: BattleTypes.Who = BattleTypes.Who.OWNER
## 한 단계의 크기 (잃은 HP 의 %). 예) 10
@export var step_percent: float = 10.0
## 0단계일 때의 값
@export var base: float = 1.0
## 단계마다 더하는 값
@export var per_step: float = 0.1


func evaluate(ctx: EffectContext) -> float:
	var u := ctx.who(of)
	if u == null or step_percent <= 0.0:
		return base
	var max_hp := u.get_stat(BattleTypes.Stat.HP)
	if max_hp <= 0:
		return base
	var missing := (1.0 - float(u.hp) / max_hp) * 100.0
	# 부동소수 오차로 30.000001% 가 2단계가 되지 않게 아주 작은 값을 더해 내림
	return base + per_step * floorf(missing / step_percent + 0.000001)


func outside_percent() -> float:
	return base * 100.0
