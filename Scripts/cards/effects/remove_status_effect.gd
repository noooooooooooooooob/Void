@tool
class_name RemoveStatusEffect
extends CardEffect
## 상태 떼기 효과. 대상(target — 상태 주인에게서 떼려면 OWNER)에게서 status_id 상태를 뗀다 (수치와 상관없이 통째로). 없으면 아무 일 없음.
## 예) 상처가 힘 중첩: 주인 차례 끝에 자신을 뗌 / 야행 "이동 직후": 공격 카드를 쓴 뒤 자신을 뗌 (홍연 3단계 2026-12-05)

## 뗄 상태 id
@export var status_id: String


func apply(ctx: EffectContext) -> void:
	if status_id == "" or ctx.battle == null:
		return
	for t in resolve_targets(ctx):
		ctx.battle.remove_status(t, status_id)
