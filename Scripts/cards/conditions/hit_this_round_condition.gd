@tool
class_name HitThisRoundCondition
extends CardCondition
## 이번 라운드에 맞은 적인지: of 유닛이 이번 라운드에 행위자와 같은 편 유닛에게 카드 피해를 받았으면 만족
## (Battle.history.attackers_this_round). exclude_actor 면 행위자 자신이 친 것은 세지 않는다. negate 면 반대.
## 예) 무리 사냥: [다른 아군이 이번 라운드에 친 적] 피해 128% / [아니면] 80% (홍연 4단계 2026-12-08)

## 누구가 맞았는지 볼지 (기본 TARGET = 카드의 대상)
@export var of: BattleTypes.Who = BattleTypes.Who.TARGET
## true 면 행위자 자신이 친 것은 세지 않는다 (홍연을 뺀 아군만, 사용자 결정)
@export var exclude_actor: bool = true
## true 면 결과를 뒤집는다 ("아니면" 묶음용)
@export var negate: bool = false


func check(ctx: EffectContext) -> bool:
	return _hit(ctx) != negate


func _hit(ctx: EffectContext) -> bool:
	var u := ctx.who(of)
	var actor := ctx.actor if ctx.actor else ctx.owner
	if u == null or actor == null or ctx.battle == null:
		return false
	for by in ctx.battle.history.attackers_this_round(u):
		if by == null or by.side != actor.side:
			continue
		if exclude_actor and by == actor:
			continue
		return true
	return false
