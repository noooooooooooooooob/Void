@tool
class_name DamageEffect
extends CardEffect
## 피해 효과. 대상마다 피해를 주고, 방어도·스태미너·사망 처리는 Battle.apply_damage 가 한다.
## 계산 단계 ①~⑤ 는 여기서, ⑥~⑨ 는 Battle.apply_damage 에서 — 단계 이름·순서는 DamageCalc.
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


## 카드에 보일 피해 수치: 단계 ①~⑧ 에서 치명(④)만 뺀 값. 방어도(⑨)는 빼지 않는다 (사용자 승인 2026-12-27).
## ⑥~⑧ 은 실제 피해와 같은 Battle.damage_result 로 계산하고, 대상을 아직 모르면 주는 피해 % 까지만.
## 카드 피해 보너스(②, 들끓는 피)도 실제 피해처럼 넣는다 (2026-12-10). 배율 0 이하면 0, 스탯 주인이 없으면 -1.
func preview_amount(ctx: EffectContext) -> int:
	return _amount_on(ctx, preview_target(ctx))


# hit 에게 들어갈 피해 수치 (치명·방어도 빼고). 배율 0 이하면 0, 스탯 주인이 없으면 -1
func _amount_on(ctx: EffectContext, hit: BattleUnit) -> int:
	var mult := scale_of(ctx, multiplier)
	if mult <= 0.0:
		return 0
	var who := stat_unit(ctx)
	if who == null and not use_flat:
		return -1
	var attack := who.get_stat(BattleTypes.Stat.ATTACK) if who else 0
	var value := DamageCalc.card_bonus(DamageCalc.base(attack, percent, use_flat, flat), ctx.actor)
	var amount := DamageCalc.round_hit(DamageCalc.multiply(value, mult))
	var bonus := 0
	if final_bonus and hit:
		ctx.current_target = hit
		bonus = floori(final_bonus.evaluate(ctx))
		ctx.current_target = null
	return ctx.battle.damage_result(ctx.owner if act_as_owner else ctx.actor, hit, amount, bonus) if ctx.battle else amount


func add_numbers(ctx: EffectContext, out: CardNumbers) -> void:
	if ctx == null:
		var share := CardNumbers.share_text(percent, use_flat, flat, multiplier)
		if share != "":
			out.add(CardNumbers.Kind.DAMAGE, share)
		return
	var amount := preview_amount(ctx)
	if amount >= 0:
		out.add(CardNumbers.Kind.DAMAGE, str(amount))


func forecast(ctx: EffectContext, out: BattleForecast) -> void:
	var actor: BattleUnit = ctx.owner if act_as_owner else ctx.actor
	for t in resolve_targets(ctx):
		var amount := _amount_on(ctx, t) if out.survives(t) else 0
		if amount > 0:
			out.hit(actor, t, amount)
			ctx.values["dealt"] = int(ctx.values.get("dealt", 0)) + amount


## 카드 대상이 이미 쓰러져 이 피해가 들어가지 않을 때, 들어갔을 수치를 HIT_SKIPPED 로 알리기만 한다.
## 전투는 아무것도 바뀌지 않는다. 연타 연출이 정해진 횟수를 끝까지 보여 주는 데 쓴다 (본능의 발톱 2026-12-28)
func skip(ctx: EffectContext) -> void:
	if ctx.battle == null or ctx.actor == null or target != BattleTypes.Target.TARGETS:
		return
	for t in ctx.targets:
		if t == null or t.alive:
			continue
		var amount := _amount_on(ctx, t)
		if amount > 0:
			ctx.battle.events.emit(BattleEvent.make(BattleTypes.Event.HIT_SKIPPED, ctx.actor, t, amount, ctx.source))


func apply(ctx: EffectContext) -> void:
	var mult := scale_of(ctx, multiplier)
	if mult <= 0.0:
		return
	# 행위자: 보통은 ctx.actor (상태 발동이면 없음), act_as_owner 면 상태 주인
	var actor: BattleUnit = ctx.owner if act_as_owner else ctx.actor
	var applier: BattleUnit = null if act_as_owner else ctx.applier
	var who: BattleUnit = actor if actor else ctx.owner
	# ① 기준값: 고정값이면 flat, 아니면 공격 × %. 스탯 주인이 없으면 고정값만 가능.
	if who == null and not use_flat:
		return
	var base := DamageCalc.base(who.get_stat(BattleTypes.Stat.ATTACK) if who else 0, percent, use_flat, flat)
	# ② 카드 피해 보너스 (들끓는 피): 카드를 쓴 유닛이 있을 때만 — 반격·상태 피해에는 없음
	base = DamageCalc.card_bonus(base, ctx.actor)
	var hit_units := resolve_targets(ctx)
	if hit_units.is_empty():
		skip(ctx)
	for t in hit_units:
		# ③ 배율
		var value := DamageCalc.multiply(base, mult)
		var crit := false
		# ④ 치명: 판정은 대상마다 따로. 행위자 기준 치명확률·치명피해.
		if can_crit and actor:
			var rate := actor.get_stat(BattleTypes.Stat.CRIT_RATE)
			if ctx.battle.rng.randf() * 100.0 < rate:
				value = DamageCalc.crit(value, actor.get_stat(BattleTypes.Stat.CRIT_DAMAGE))
				crit = true
		# 최종 피해 추가: 지금 맞는 대상 기준으로 평가 (피 터뜨리기 = 그 대상의 출혈)
		var bonus := 0
		if final_bonus:
			ctx.current_target = t
			bonus = floori(final_bonus.evaluate(ctx))
			ctx.current_target = null
		# ⑤ 정리 → ⑥~⑨ 는 apply_damage
		var dealt: int = ctx.battle.apply_damage(actor, t, DamageCalc.round_hit(value), ctx.source, applier, crit, bonus)
		ctx.values["dealt"] = int(ctx.values.get("dealt", 0)) + dealt
