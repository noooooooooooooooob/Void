@tool
class_name DamageEffect
extends CardEffect
## 피해 효과. 대상마다 피해를 주고, 방어도·스태미너·사망 처리는 Battle.apply_damage 가 한다.
##
## 수치 (기획 결정):
##   일반:   공격 × percent/100 × 배율 × (치명이면 치명피해/100) → 마지막에 내림, 최소 1
##   고정값: flat × 배율 × (치명) → 출혈 같은 고정 피해. 고정 피해도 방어도·치명·스태미너 규칙을 똑같이 따른다
##   배율이 0 이하이면 아무것도 하지 않는다.
## 치명: 피해 효과에만, 맞는 유닛마다 따로 판정. 행위자가 없으면(상태로 생긴 피해) 치명 없음.
## 상태로 생긴 피해(출혈 등)는 행위자가 없으므로 아무도 스태미너를 회복하지 않는다 (사용자 결정).
## 예) 피의 참격: percent 40, multiplier = 소모한 핏방울 수 → 공격 100, 5 소모면 200 피해
##
## 홍연 1단계 (2026-12-04):
##   - 카드 피해 고정 보너스: 행위자(카드를 쓴 유닛)의 상태 card_damage_bonus_per_stack × 수치를 기준값에 더한다
##     (공격 × % 다음, 배율·치명 앞). 상태 발동(행위자 없음)·반격에는 붙지 않는다. 예) 들끓는 피
##   - final_bonus: 주는/받는 피해 % 를 곱한 뒤, 방어도 앞에 더하는 값 (대상마다 평가). 예) 피 터뜨리기 + 대상 출혈
##   - 준 최종 피해의 합을 ctx.values["dealt"] 에 더해 기록한다. 예) 굶주린 광란: 준 피해의 25% 회복

## 공격 스탯의 몇 % 인지 (100 = 공격과 같은 값). use_flat 이면 무시.
@export var percent: float = 100.0
## true 면 공격 스탯 대신 flat 값을 기준으로 쓴다 (고정 피해).
@export var use_flat: bool = false
## 고정 피해 기준값 (use_flat 일 때)
@export var flat: int = 0
## 배율 (비우면 1). 예: 상태 수치, 소모한 수치.
@export var multiplier: ValueSource
## 치명타가 터질 수 있는지
@export var can_crit: bool = true
## true 면 상태 트리거에서도 상태 주인이 직접 친 공격으로 친다 (반격, 사용자 결정 2026-12-02):
## 행위자 = 주인 → 치명 판정·스태미너 회복·주는 피해 배율·흡혈이 적용되고, 수치도 주인 스탯 기준.
## 기본(false)은 기존 규칙 — 상태로 생긴 피해는 아무도 준 것이 아님.
@export var act_as_owner: bool = false
## 최종 피해에 더할 값 (비우면 0). 주는/받는 피해 % 를 곱한 뒤, 방어도 앞에 더한다 (내림).
## 대상마다 평가한다 — 값 부품에서 Who.TARGET 은 지금 맞는 대상. 예) 피 터뜨리기: StackCountValue("bleed", TARGET)
@export var final_bonus: ValueSource


## 손패 표시용 피해 수치: 공격 × percent/100 × 배율 (치명 제외). 배율 0 이하면 0, 스탯 주인이 없으면 -1.
func preview_amount(ctx: EffectContext) -> int:
	var mult := scale_of(ctx, multiplier)
	if mult <= 0.0:
		return 0
	var who := stat_unit(ctx)
	if use_flat:
		return final_amount(flat * mult)
	if who == null:
		return -1
	return final_amount(who.get_stat(BattleTypes.Stat.ATTACK) * percent / 100.0 * mult)


func apply(ctx: EffectContext) -> void:
	var mult := scale_of(ctx, multiplier)
	if mult <= 0.0:
		return
	# 행위자: 보통은 ctx.actor (상태 발동이면 없음), act_as_owner 면 상태 주인
	var actor: BattleUnit = ctx.owner if act_as_owner else ctx.actor
	var applier: BattleUnit = null if act_as_owner else ctx.applier
	var who: BattleUnit = actor if actor else ctx.owner
	# 기준값: 고정값이면 flat, 아니면 공격 × %. 스탯 주인이 없으면 고정값만 가능.
	var base: float
	if use_flat:
		base = flat
	elif who:
		base = who.get_stat(BattleTypes.Stat.ATTACK) * percent / 100.0
	else:
		return
	# 카드 피해 고정 보너스 (들끓는 피): 카드를 쓴 유닛이 있을 때만 — 반격·상태 피해에는 없음
	if ctx.actor:
		base += ctx.actor.card_damage_bonus()
	for t in resolve_targets(ctx):
		var value := base * mult
		var crit := false
		# 치명 판정은 대상마다 따로. 행위자 기준 치명확률·치명피해.
		if can_crit and actor:
			var rate := actor.get_stat(BattleTypes.Stat.CRIT_RATE)
			if ctx.battle.rng.randf() * 100.0 < rate:
				value *= actor.get_stat(BattleTypes.Stat.CRIT_DAMAGE) / 100.0
				crit = true
		# 최종 피해 추가: 지금 맞는 대상 기준으로 평가 (피 터뜨리기 = 그 대상의 출혈)
		var bonus := 0
		if final_bonus:
			ctx.current_target = t
			bonus = floori(final_bonus.evaluate(ctx))
			ctx.current_target = null
		var dealt: int = ctx.battle.apply_damage(actor, t, final_amount(value), ctx.source, applier, crit, bonus)
		ctx.values["dealt"] = int(ctx.values.get("dealt", 0)) + dealt
