@tool
class_name MoveToTargetRowEffect
extends CardEffect
## 대상 행으로 이동: 행위자(카드 사용자)를 첫 대상과 같은 행으로 옮긴다. 이동력은 쓰지 않고 거리 제한도 없다.
## 칸 고르기: 지금 열 → 막혔으면 그 행에서 열 거리가 가장 가까운 빈 칸 (같은 거리면 x 가 큰 = 앞쪽) →
## 행이 다 찼거나 이미 그 행이면 움직이지 않는다.
## 예) 피 냄새: 표식 → 대상과 같은 행으로 이동 → 1장 드로우 (홍연 4단계 2026-12-08, 사용자 결정)


func apply(ctx: EffectContext) -> void:
	var mover := stat_unit(ctx)
	var picked := resolve_targets(ctx)
	if mover == null or picked.is_empty():
		return
	var row: int = picked[0].cell.y
	if mover.cell.y == row:
		return
	var cols: int = ctx.battle.cols_of(mover.side)
	# 지금 열에서 가까운 순서, 같은 거리면 앞쪽(큰 x) 먼저
	var order: Array[int] = []
	for x in cols:
		order.append(x)
	var from := mover.cell.x
	order.sort_custom(func(a: int, b: int) -> bool:
		var da := absi(a - from)
		var db := absi(b - from)
		return da < db if da != db else a > b)
	for x in order:
		if ctx.battle.force_move(mover, Vector2i(x, row)):
			return
