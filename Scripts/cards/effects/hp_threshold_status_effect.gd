@tool
class_name HpThresholdStatusEffect
extends CardEffect
## HP 문턱 효과. 상태 주인의 HP 가 최대 HP 의 hp_percent% 이하면 status 를 붙이고, 넘으면 뗀다.
## 피의 갈망(패시브)이 HP 가 바뀔 수 있는 이벤트마다 이 효과를 불러 광폭을 켜고 끈다 (버프 상태 설계 2026-12-02).
## 이미 그 상태면 아무것도 하지 않으므로, 상태를 붙이고 떼며 생기는 STATUS 이벤트로 다시 불려도 반복되지 않는다.
## 대상 설정(target)은 쓰지 않는다 — 항상 상태 주인(ctx.owner) 기준.

## 붙였다 뗄 상태 (예: 광폭 frenzy.tres). 수치 1 로 붙고 건 유닛 = 주인.
@export var status: StatusData
## 문턱 (최대 HP 의 %). HP ≤ 최대 HP × hp_percent / 100 이면 붙인다. 예) 피의 갈망 40
@export var hp_percent: float = 40.0
## 문턱 올림 상태 id: 주인이 이 상태를 가지고 있으면 문턱 = raised_percent. 비우면 없음.
## 예) 피의 맛: "instinct_taste_of_blood" → 광폭 기준 40% → 60% (홍연 3단계 2026-12-05)
@export var raise_status_id: String = ""
## 올림 상태가 있을 때의 문턱 (최대 HP 의 %)
@export var raised_percent: float = 60.0


func apply(ctx: EffectContext) -> void:
	var u := ctx.owner
	if status == null or u == null or not u.alive or ctx.battle == null:
		return
	# 1. 문턱 아래인지: HP × 100 ≤ 최대 HP × % (소수 오차 없이 비교)
	var limit := hp_percent
	if raise_status_id != "" and u.get_status(raise_status_id) != null:
		limit = raised_percent
	var low := u.hp * 100.0 <= u.get_stat(BattleTypes.Stat.HP) * limit
	var has := u.get_status(status.id) != null
	# 2. 바뀔 때만 붙이거나 뗀다
	if low and not has:
		ctx.battle.apply_status(u, status, 1, u)
	elif not low and has:
		ctx.battle.remove_status(u, status.id)
