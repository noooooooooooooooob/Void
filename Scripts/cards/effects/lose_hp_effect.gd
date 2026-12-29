@tool
class_name LoseHpEffect
extends CardEffect
## 최대 HP % 만큼 HP 를 잃는 효과. 피해가 아니라 HP 감소(Battle.lose_hp, HP_LOST 이벤트)라서
## 방어도·피격 효과·스태미너·치명과 무관하다. 대상마다 그 대상의 최대 HP × % (내림, 최소 1).
## 예) 혈안 레벨 4: 내 차례 시작마다 최대 HP 5% 잃음 (홍연 2단계 2026-12-05)

## 잃을 양: 대상 최대 HP 의 이 % (5 = 5%)
@export var max_hp_percent: float = 5.0


func forecast(ctx: EffectContext, out: BattleForecast) -> void:
	for t in resolve_targets(ctx):
		out.lose_hp(t, _amount_on(t))


func apply(ctx: EffectContext) -> void:
	if max_hp_percent <= 0.0:
		return
	for t in resolve_targets(ctx):
		ctx.battle.lose_hp(t, _amount_on(t), ctx.source)


# t 가 잃을 HP. 0 이하로 정해 두면 0
func _amount_on(t: BattleUnit) -> int:
	return maxi(1, floori(t.get_stat(BattleTypes.Stat.HP) * max_hp_percent / 100.0)) if max_hp_percent > 0.0 else 0
