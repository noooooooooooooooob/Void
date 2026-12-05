@tool
class_name StatusLevelValue
extends ValueSource
## 어떤 상태의 레벨(StatusInstance.level) + offset 을 값으로 쓴다. 상태가 없으면 offset.
## 예) 본능의 발톱: 혈안 레벨 + 1 회 공격 → status_id "blood_eye", offset 1 (홍연 3단계 2026-12-05)

## 레벨을 볼 상태 id
@export var status_id: String
## 누구의 상태를 볼지 (기본 OWNER = 상태 주인, 카드에서는 사용자)
@export var of: BattleTypes.Who = BattleTypes.Who.OWNER
## 레벨에 더할 값
@export var offset: float = 0.0


func evaluate(ctx: EffectContext) -> float:
	var u := ctx.who(of)
	var inst := u.get_status(status_id) if u else null
	return (inst.level if inst else 0) + offset
