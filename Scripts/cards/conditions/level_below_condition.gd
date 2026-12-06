@tool
class_name LevelBelowCondition
extends CardCondition
## 레벨 조건: 누구(of)의 상태(status_id) 레벨(StatusInstance.level)이 below 미만일 때만 만족. 상태가 없으면 불만족.
## 예) 혈안: 레벨 4 가 되면 본능 코인이 더 쌓이지 않음 → 코인 효과를 [혈안 레벨 < 4] 조건 묶음 안에 (홍연 2단계 2026-12-05)

## 레벨을 볼 상태 id
@export var status_id: String
## 이 레벨 미만일 때 만족
@export var below: int = 1
## 누구의 상태를 볼지 (상태 트리거 안에서는 OWNER)
@export var of: BattleTypes.Who = BattleTypes.Who.OWNER


func check(ctx: EffectContext) -> bool:
	var u := ctx.who(of)
	if u == null:
		return false
	var inst := u.get_status(status_id)
	return inst != null and inst.level < below
