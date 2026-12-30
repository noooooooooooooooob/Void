@tool
class_name CardCost
extends Resource
## 카드 사용 비용 부품의 기반 클래스. CardData.costs 에 넣는다.
## SP 는 CardData.sp 로 자동 처리하므로, 여기에는 SP 외의 추가 비용만 만든다.
## 예: StatusCost(상태 수치 소모). 새 비용은 이 클래스를 상속해서 두 함수를 구현한다.
## (설계 문서 4.2)


## 지금 이 비용을 낼 수 있는지. 하나라도 false 면 카드를 쓸 수 없다.
## ctx: 이번 카드 사용의 정보 (사용자, 카드, 대상 등)
func can_pay(_ctx: EffectContext) -> bool:
	return true


## 이 비용을 못 낼 때 무엇이 모자란지: "hp" / "block" / "status" / "cost"(그 밖). BattleSession.why_not() 이 그대로 돌려준다
func lack() -> String:
	return "cost"


## 비용을 실제로 지불한다. 지불한 양은 ctx.values 에 기록해서 효과가 참조할 수 있게 한다.
func pay(_ctx: EffectContext) -> void:
	pass


## 손패 수치 표시용: 지금 쓴다면 ctx.values 에 기록될 값만 적는다. 실제로 지불하지는 않는다.
func preview(_ctx: EffectContext) -> void:
	pass


## 이 비용을 내면 어떻게 되는지 out 에 적는다 (조준 표시용). HP·방어도를 쓰지 않는 비용은 비워 둔다.
func forecast(_ctx: EffectContext, _out: BattleForecast) -> void:
	pass


## 카드 그림 아래의 큰 숫자 줄에 적을 것을 out 에 더한다 (HP 소모 "-10" 등). ctx 는 CardEffect.add_numbers 와 같다
func add_numbers(_ctx: EffectContext, _out: CardNumbers) -> void:
	pass
