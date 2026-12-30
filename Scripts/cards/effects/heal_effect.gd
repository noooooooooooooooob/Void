@tool
class_name HealEffect
extends CardEffect
## 회복 효과. 대상의 HP 를 회복한다 (최대 HP 까지).
## 수치 (내림은 마지막에, 최소 1, 배율 0 이하면 아무것도 안 함). 우선순위:
##   1. max_hp_percent > 0 → 대상마다 그 대상의 최대 HP × max_hp_percent/100 × 배율 (예: 낮잠 10%)
##   2. use_flat → flat × 배율 (예: 재생 = 1 × 재생 수치)
##   3. 그 밖 → 공격 × percent/100 × 배율 (노션: 회복은 공격 스탯 기준)

## 공격 스탯의 몇 % 인지
@export var percent: float = 100.0
## 배율 (비우면 1)
@export var multiplier: ValueSource
## true 면 공격 스탯 대신 flat 값을 기준으로 쓴다 (고정 회복)
@export var use_flat: bool = false
## 고정 회복 기준값 (use_flat 일 때)
@export var flat: int = 0
## 0 보다 크면 대상 최대 HP 의 이 % 를 기준으로 쓴다 (percent·use_flat 보다 우선)
@export var max_hp_percent: float = 0.0


## 카드에 보일 회복 수치: 아래 계산값에 받는 유닛의 받는 회복 % 까지 적용한 값 (최대 HP 에서 멈추기 전). 모르면 -1.
func preview_amount(ctx: EffectContext) -> int:
	var amount := _base_preview(ctx)
	return ctx.battle.heal_result(preview_target(ctx), amount) if ctx.battle else amount


# 배율 0 이하면 0, 스탯 주인이 없거나 최대 HP % 방식인데 대상을 모르면 -1.
func _base_preview(ctx: EffectContext) -> int:
	if preview_unknown(multiplier):
		return -1
	var mult := scale_of(ctx, multiplier)
	if mult <= 0.0:
		return 0
	if max_hp_percent > 0.0:
		var who_heals := preview_target(ctx)
		return final_amount(who_heals.get_stat(BattleTypes.Stat.HP) * max_hp_percent / 100.0 * mult) if who_heals else -1
	if use_flat:
		return final_amount(flat * mult)
	var who := stat_unit(ctx)
	if who == null:
		return -1
	return final_amount(who.get_stat(BattleTypes.Stat.ATTACK) * percent / 100.0 * mult)


func add_numbers(ctx: EffectContext, out: CardNumbers) -> void:
	if ctx == null:
		var share := "%d%%" % roundi(max_hp_percent) if max_hp_percent > 0.0 else CardNumbers.share_text(percent, use_flat, flat, multiplier)
		if share != "":
			out.add(CardNumbers.Kind.HEAL, "+" + share)
		return
	var amount := preview_amount(ctx)
	if amount > 0:
		out.add(CardNumbers.Kind.HEAL, "+%d" % amount)


func forecast(ctx: EffectContext, out: BattleForecast) -> void:
	for t in resolve_targets(ctx):
		out.heal(t, _amount_on(ctx, t))


func apply(ctx: EffectContext) -> void:
	for t in resolve_targets(ctx):
		var amount := _amount_on(ctx, t)
		if amount > 0:
			ctx.battle.heal(t, amount, ctx.source)


# t 에게 줄 회복량 (받는 유닛의 % 적용 전). 줄 것이 없으면 0
func _amount_on(ctx: EffectContext, t: BattleUnit) -> int:
	var mult := scale_of(ctx, multiplier)
	var who := stat_unit(ctx)
	if mult <= 0.0 or (max_hp_percent <= 0.0 and not use_flat and who == null):
		return 0
	var base: float
	if max_hp_percent > 0.0:
		base = t.get_stat(BattleTypes.Stat.HP) * max_hp_percent / 100.0
	elif use_flat:
		base = flat
	else:
		base = who.get_stat(BattleTypes.Stat.ATTACK) * percent / 100.0
	return final_amount(base * mult)
