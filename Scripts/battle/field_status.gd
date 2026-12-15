class_name FieldStatus
extends RefCounted
## 전투 밖(공허 지도의 결정·잠식)에서 온 상태 하나: 전투가 시작될 때 한 편 전원에게 건다.
## StageRun.field_statuses() 가 만들고 Battle.field_statuses 에 넣는다.

## 걸 상태
var status: StatusData
## 거는 편
var side: BattleTypes.Side
## 처음 수치 (수치를 쓰지 않는 상태면 0)
var stacks: int


func _init(p_status: StatusData, p_side: BattleTypes.Side, p_stacks := 0) -> void:
	status = p_status
	side = p_side
	stacks = p_stacks
