@tool
class_name PushEffect
extends CardEffect
## 밀어내기: 대상마다 그 편 격자에서 앞에서 멀어지는 쪽으로 1칸 민다 (맨 앞 열 = cols − 1, 뒤 = x − 1). 이동력은 쓰지 않는다.
## 뒤가 격자 끝이거나 다른 유닛이 있으면 밀지 않고, 그 대상 하나에게만 blocked_effects 를 실행한다.
## 예) 몰아세우기: 피해 → 밀어내기(막히면 출혈 4) (홍연 4단계 2026-12-08)

## 밀 수 없을 때(끝 칸·뒤에 유닛) 그 대상에게 실행할 효과들. 효과의 TARGETS 는 그 대상 하나.
@export var blocked_effects: Array[CardEffect] = []


func apply(ctx: EffectContext) -> void:
	for t in resolve_targets(ctx):
		var back := t.cell + Vector2i(-1, 0)
		if ctx.battle.force_move(t, back):
			continue
		# 막힘: 대상 목록을 잠시 그 대상 하나로 바꿔 효과를 돌린다
		var saved := ctx.targets.duplicate()
		ctx.targets.assign([t])
		for effect in blocked_effects:
			if effect:
				effect.apply(ctx)
		ctx.targets.assign(saved)


# 뒤가 막혀 있을 때의 효과만 적는다 (밀리는 것은 HP·상태에 안 드러난다)
func forecast(ctx: EffectContext, out: BattleForecast) -> void:
	for t in resolve_targets(ctx):
		if out.survives(t) and not ctx.battle.can_force_move(t, t.cell + Vector2i(-1, 0)):
			var saved := ctx.targets.duplicate()
			ctx.targets.assign([t])
			for effect in blocked_effects:
				if effect:
					effect.forecast(ctx, out)
			ctx.targets.assign(saved)
