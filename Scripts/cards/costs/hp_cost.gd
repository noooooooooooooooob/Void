@tool
class_name HpCost
extends CardCost
## HP 를 소모하는 비용. 피해가 아니라 HP 감소(HP_LOST)라서 방어도·피격 효과·스태미너·치명과 무관하다
## (음수 HP 소비 아이템과 같은 처리 — Battle.lose_hp). 피의 갈망 같은 HP 문턱 상태는 HP_LOST 에도 반응한다.
## HP 가 소모량보다 많아야 쓸 수 있다 — 자기 HP 로 쓰러지지 않게 (홍연 1단계 2026-12-04).
## 예) 사혈: HP 10 소모 → SP +1

## 소모할 HP
@export var amount: int = 10


func can_pay(ctx: EffectContext) -> bool:
	return ctx.actor.hp > amount


func lack() -> String:
	return "hp"


func pay(ctx: EffectContext) -> void:
	ctx.battle.lose_hp(ctx.actor, amount, ctx.source)


func forecast(ctx: EffectContext, out: BattleForecast) -> void:
	out.lose_hp(ctx.actor, amount)


func add_numbers(_ctx: EffectContext, out: CardNumbers) -> void:
	out.add(CardNumbers.Kind.LOSE_HP, "-%d" % amount)
