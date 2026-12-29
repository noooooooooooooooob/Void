@tool
class_name ApplyStatusEffect
extends CardEffect
## 상태 부여 효과. 대상에게 상태를 건다. 이미 있으면 수치를 합치고, 건 유닛(행위자)을 기억한다.
## 수치: floor(stacks × 배율). 배율 0 이하이거나 결과가 0 이하면 아무것도 안 함.
## 건 유닛: 카드면 사용한 유닛, 상태 발동이면 그 상태의 주인.
## 예) 출혈 3 부여: status = 출혈.tres, stacks 3

## 걸 상태 데이터 (statuses/data/*.tres)
@export var status: StatusData
## 걸 수치
@export var stacks: int = 1
## 배율 (비우면 1)
@export var multiplier: ValueSource
## true 면 상태 트리거 안에서 건 유닛을 "발동한 상태를 건 유닛"(ctx.applier)으로 한다 (카드 사용에서는 무시).
## 예) 표식: 출혈 — 적이 가진 표식이 거는 출혈은 표식을 건 홍연이 건 것 (혈안 코인 "내가 건 출혈", 홍연 4단계)
@export var by_applier: bool = false


func add_numbers(ctx: EffectContext, out: CardNumbers) -> void:
	# 그때그때 다른 수치(잃은 HP 만큼 등)는 전투 안에서만 적는다
	if ctx:
		out.add_status(status, floori(stacks * scale_of(ctx, multiplier)))
	else:
		out.add_status(status, stacks if multiplier == null else 0)


func forecast(ctx: EffectContext, out: BattleForecast) -> void:
	if status:
		for t in resolve_targets(ctx):
			out.add_status(t, status, floori(stacks * scale_of(ctx, multiplier)))


func apply(ctx: EffectContext) -> void:
	if status == null:
		return
	var amount := floori(stacks * scale_of(ctx, multiplier))
	if amount <= 0:
		return
	for t in resolve_targets(ctx):
		ctx.battle.apply_status(t, status, amount, _applier(ctx))


## 건 유닛: 카드면 사용한 유닛, 상태 발동이면 주인 (by_applier 면 그 상태를 건 유닛, 없으면 주인)
func _applier(ctx: EffectContext) -> BattleUnit:
	if ctx.actor:
		return ctx.actor
	if by_applier and ctx.applier:
		return ctx.applier
	return ctx.owner
