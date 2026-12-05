@tool
class_name HasStatusCondition
extends CardCondition
## 카드를 쓰는 유닛이 특정 상태를 일정 수치 이상 가지고 있어야 쓸 수 있다는 조건. 수치는 소모하지 않는다.
## (소모까지 하려면 StatusCost 를 쓴다)

## 누구의 상태를 볼지 (기본 ACTOR = 카드를 쓰는 유닛). 상태 트리거 안에서는 행위자가 없으므로 OWNER 를 쓴다.
## 예) 혈안 코인: 주인이 광폭이면 +1 (홍연 2단계 2026-12-05)
@export var of: BattleTypes.Who = BattleTypes.Who.ACTOR
## 확인할 상태 id
@export var status_id: String
## 최소 수치. 0 이하면 "걸려 있기만 하면" 만족 (수치 0 상태 포함 — 예: 하품의 미몽 조건)
@export var min_stacks: int = 1


func check(ctx: EffectContext) -> bool:
	var u := ctx.who(of)
	if u == null:
		return false
	# min_stacks 0 이하 = "걸려 있기만 하면" (수치 0 으로 걸린 미몽 같은 상태 포함, 홍연 3단계 2026-12-05)
	if min_stacks <= 0:
		return u.get_status(status_id) != null
	return u.stacks_of(status_id) >= min_stacks
