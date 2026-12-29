@tool
class_name LevelUpEffect
extends CardEffect
## 레벨업 효과 (상태 트리거 전용). 레벨과 코인을 가진 상태 하나(status_id)를 다룬다:
## 레벨 = StatusInstance.level, 코인 = 그 상태의 수치. 효과를 받는 유닛은 상태의 주인(ctx.owner).
## - start = true: 레벨 0 으로 시작 — steps[0] 의 상태를 걸고, 툴팁 줄 = 모든 단계의 line, 강조 = 0.
## - start = false: 다음 단계가 있고 코인이 coins_needed 이상이면 코인을 그만큼 쓰고 레벨 +1,
##   그 단계의 remove_ids 를 떼고 apply 를 건 뒤 강조 줄을 새 레벨로. 한 번 실행에 최대 1레벨, 남는 코인은 이월.
## 예) 혈안: BATTLE_START → start, 내 DRAW_PHASE → 레벨업 (코인 3 → 4 → 5 → 6, 홍연 2단계 2026-12-05)
## - free = true: 코인 없이(빼지도 않고) 1레벨. 예) 눈뜨는 피 "본능 레벨업" (홍연 3단계 2026-12-05)
## start 가 아닌 레벨업이 일어날 때마다 본능 고르기 대기를 남긴다 (Battle.queue_instinct_pick).

## 레벨·코인을 가진 상태 id
@export var status_id: String
## true 면 시작 모드 (레벨 0 단계 적용)
@export var start: bool = false
## 레벨 표. steps[0] = 레벨 0, steps[n] = 레벨 n 으로 오르는 단계.
## 비우면 그 상태(status_id)의 트리거에 든 레벨업 효과(start 아님)의 표를 쓴다 — 카드(눈뜨는 피)가 혈안의 표를 다시 적지 않게.
@export var steps: Array[LevelStep] = []
## true 면 코인 없이 레벨업 (코인을 확인하지도 빼지도 않음)
@export var free: bool = false


# 카드로 거저 오르는 레벨만 (눈뜨는 피)
func add_numbers(_ctx: EffectContext, out: CardNumbers) -> void:
	if free:
		out.add(CardNumbers.Kind.LEVEL, "+1")


func apply(ctx: EffectContext) -> void:
	var u := ctx.owner
	if u == null:
		return
	var inst := u.get_status(status_id)
	if inst == null:
		return
	var table := _table(inst)
	if table.is_empty():
		return
	if start:
		# 레벨 0: 단계 상태 걸고, 툴팁에 모든 단계 줄
		inst.level = 0
		var lines := PackedStringArray()
		for s in table:
			lines.append(s.loc_line() if s else "")
		inst.notes = lines
		_enter(ctx, u, table[0])
		inst.highlighted_note = 0
		return
	# 레벨업: 다음 단계가 있고 코인이 충분할 때만, 한 번에 1레벨
	var next := inst.level + 1
	if next >= table.size() or table[next] == null:
		return
	var step := table[next]
	if not free:
		if inst.stacks < step.coins_needed:
			return
		if step.coins_needed > 0:
			ctx.battle.change_stacks(u, status_id, -step.coins_needed)
	inst.level = next
	_enter(ctx, u, step)
	inst.highlighted_note = next
	# 본능 고르기 대기 (홍연 3단계)
	ctx.battle.queue_instinct_pick(u)


## 이 상태가 다음 레벨로 오르는 데 필요한 코인. 마지막 레벨이거나 레벨이 없는 상태면 -1 (설명 쪽지가 쓴다)
static func next_cost(inst: StatusInstance) -> int:
	for t in inst.data.triggers:
		if t == null:
			continue
		for e in t.effects:
			if e is LevelUpEffect and not e.start and inst.level + 1 < e.steps.size() and e.steps[inst.level + 1]:
				return e.steps[inst.level + 1].coins_needed
	return -1


## 쓸 레벨 표: steps 가 있으면 그것, 비었으면 상태 트리거 안의 (start 아닌) 레벨업 효과의 표
func _table(inst: StatusInstance) -> Array[LevelStep]:
	if not steps.is_empty():
		return steps
	for t in inst.data.triggers:
		if t == null:
			continue
		for e in t.effects:
			if e is LevelUpEffect and not e.start and e != self and not e.steps.is_empty():
				return e.steps
	return []


## 단계에 들어갈 때: 뗄 상태를 먼저 떼고 걸 상태를 건다 (건 유닛 = 주인)
func _enter(ctx: EffectContext, u: BattleUnit, step: LevelStep) -> void:
	for id in step.remove_ids:
		ctx.battle.remove_status(u, id)
	for st in step.apply:
		if st:
			ctx.battle.apply_status(u, st, 0, u)
