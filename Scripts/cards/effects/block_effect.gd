@tool
class_name BlockEffect
extends CardEffect
## 방어도(쉴드) 효과. 대상이 방어도를 얻는다. 방어도는 피해를 HP 보다 먼저 막고, 라운드 시작 시 초기화된다.
## 수치: 방어 × percent/100 × 배율 (또는 flat × 배율) → 마지막에 내림, 최소 1. 배율 0 이하면 아무것도 안 함.
## 예) 엔드 페이즈에 use_flat, flat 1, multiplier = 상태 수치(StackCountValue) → 수치만큼 방어도

## 방어 스탯의 몇 % 인지. use_flat 이면 무시.
@export var percent: float = 100.0
## true 면 방어 스탯 대신 flat 값을 기준으로 쓴다.
@export var use_flat: bool = false
## 고정 기준값 (use_flat 일 때)
@export var flat: int = 0
## 배율 (비우면 1)
@export var multiplier: ValueSource
## 최소 방어도: 방어 스탯의 이 % (내림). 계산값이 이보다 작으면(배율 0 포함) 이 값을 준다. 0 이면 없음.
## 예) 피의 막: 적 출혈 합만큼, 최소 방어 100% (홍연 3단계 2026-12-05)
@export var min_percent: float = 0.0


## 카드에 보일 방어도 수치: 아래 계산값에 받는 유닛의 얻는 방어도 % 까지 적용한 값. 모르면 -1.
func preview_amount(ctx: EffectContext) -> int:
	var amount := _base_preview(ctx)
	return ctx.battle.block_result(preview_target(ctx), amount) if ctx.battle else amount


# 방어 × percent/100 × 배율 (최소 방어도 반영). 배율 0 이하면 최소값(없으면 0), 스탯 주인이 없으면 -1.
func _base_preview(ctx: EffectContext) -> int:
	if preview_unknown(multiplier):
		return -1
	var mult := scale_of(ctx, multiplier)
	var who := stat_unit(ctx)
	var minimum := floori(who.get_stat(BattleTypes.Stat.DEFENSE) * min_percent / 100.0) if who and min_percent > 0.0 else 0
	if mult <= 0.0:
		return minimum
	if use_flat:
		return maxi(final_amount(flat * mult), minimum)
	if who == null:
		return -1
	return maxi(final_amount(who.get_stat(BattleTypes.Stat.DEFENSE) * percent / 100.0 * mult), minimum)


func add_numbers(ctx: EffectContext, out: CardNumbers) -> void:
	if ctx == null:
		var share := CardNumbers.share_text(percent, use_flat, flat, multiplier)
		# 그때그때 다른 값이면 최소 방어도라도 적는다 (피의 막)
		if share == "" and min_percent > 0.0:
			share = "%d%%" % roundi(min_percent)
		if share != "":
			out.add(CardNumbers.Kind.BLOCK, share)
		return
	var amount := preview_amount(ctx)
	if amount >= 0:
		out.add(CardNumbers.Kind.BLOCK, str(amount))


func forecast(ctx: EffectContext, out: BattleForecast) -> void:
	for t in resolve_targets(ctx):
		out.add_block(t, _amount(ctx))


func apply(ctx: EffectContext) -> void:
	var amount := _amount(ctx)
	if amount <= 0:
		return
	for t in resolve_targets(ctx):
		ctx.battle.add_block(t, amount, ctx.source)


# 줄 방어도 (받는 유닛의 % 적용 전). 줄 것이 없으면 0
func _amount(ctx: EffectContext) -> int:
	var mult := scale_of(ctx, multiplier)
	var who := stat_unit(ctx)
	# 최소 방어도 (min_percent): 배율이 0 이어도 준다
	var minimum := floori(who.get_stat(BattleTypes.Stat.DEFENSE) * min_percent / 100.0) if who and min_percent > 0.0 else 0
	if mult <= 0.0 and minimum <= 0:
		return 0
	var base: float
	if use_flat:
		base = flat
	elif who:
		base = who.get_stat(BattleTypes.Stat.DEFENSE) * percent / 100.0
	else:
		return 0
	return maxi(final_amount(base * mult) if mult > 0.0 else 0, minimum)
