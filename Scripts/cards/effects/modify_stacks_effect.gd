@tool
class_name ModifyStacksEffect
extends CardEffect
## 상태 수치 변경 효과. 대상이 이미 가진 상태의 수치를 늘리거나 줄인다 (없으면 아무것도 안 함).
## 수치를 쓰는 상태가 0 이하가 되면 사라진다.
## 변화량: floor(delta × 배율). 배율 0 이하이면 아무것도 안 함.
## 예) 상태 자연 감소: TURN_END 트리거에서 delta −1 / 출혈 반감: halve
##     핏방울: 출혈 피해를 줄 때마다 delta +1 × 이벤트 피해량(EventAmountValue)

## 바꿀 상태 id
@export var status_id: String
## 바꿀 양 (음수면 감소)
@export var delta: int = 1
## 배율 (비우면 1)
@export var multiplier: ValueSource
## true 면 delta·배율을 무시하고 수치를 절반으로 (내림). 예) 출혈: 피해를 준 뒤 반으로 감소 (1 → 0 이면 사라짐)
@export var halve: bool = false
## true 면 delta·배율을 무시하고 대상마다 지금 수치만큼 더한다 (2배). 상태가 없으면 아무것도 안 함.
## 늘어난 양의 합을 ctx.values["added:<status_id>"] 에 더해 기록한다 (RecordedValue 가 읽음). 디버프면 면역이 막는다.
## 예) 덧난 상처: 대상의 출혈 2배 / 딱지: 그 뒤 늘어난 출혈만큼 쉴드 (홍연 1단계 2026-12-04)
## halve 와 같이 켜지 않는다 (둘 다 켜면 halve 가 먼저).
@export var double: bool = false


# 카드에는 "2배" 만 적는다 (줄이거나 조금 늘리는 것은 상태의 내부 동작이라 안 보인다)
func add_numbers(_ctx: EffectContext, out: CardNumbers) -> void:
	if double and not halve:
		out.mention(StatusData.find(status_id))
		out.add(CardNumbers.Kind.STATUS, "×2", StatusData.find(status_id))


# 늘어나는 수치만 적는다 (줄어드는 것은 숨긴 비용이라 따로 안 보인다)
func forecast(ctx: EffectContext, out: BattleForecast) -> void:
	if halve:
		return
	for t in resolve_targets(ctx):
		var inst := t.get_status(status_id)
		if inst == null:
			continue
		var more := inst.stacks if double else floori(delta * scale_of(ctx, multiplier))
		if double and not ctx.battle.debuff_blocked(t, inst.data):
			# 뒤에 오는 효과가 늘어난 양을 읽는다 (딱지)
			ctx.values["added:" + status_id] = int(ctx.values.get("added:" + status_id, 0)) + more
		out.add_status(t, inst.data, more)


func apply(ctx: EffectContext) -> void:
	if halve:
		for t in resolve_targets(ctx):
			var now := t.stacks_of(status_id)
			if now > 0:
				ctx.battle.change_stacks(t, status_id, floori(now / 2.0) - now)
		return
	if double:
		var added := 0
		for t in resolve_targets(ctx):
			var now := t.stacks_of(status_id)
			# 디버프 수치를 늘리는 것도 면역이 막는다 (막히면 늘어난 양 0)
			if now > 0 and not ctx.battle.debuff_blocked(t, t.get_status(status_id).data):
				ctx.battle.change_stacks(t, status_id, now)
				added += now
		var key := "added:" + status_id
		ctx.values[key] = int(ctx.values.get(key, 0)) + added
		return
	var mult := scale_of(ctx, multiplier)
	if mult <= 0.0:
		return
	var change := floori(delta * mult)
	if change == 0:
		return
	for t in resolve_targets(ctx):
		ctx.battle.change_stacks(t, status_id, change)
