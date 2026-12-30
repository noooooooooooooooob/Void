class_name BattleForecast
extends RefCounted
## "이대로 쓰면 어떻게 되나"를 실제로 쓰지 않고 미리 센 값. 조준하는 동안 유닛 줄과 발밑 숫자에 쓴다.
## 카드·아이템의 비용과 효과가 저마다 forecast() 로 여기에 적는다. 전투(HP·난수·이벤트)는 아무것도 바뀌지 않는다.
## 세지 않는 것: 치명타, 맞고 나서 반응하는 상태(반격·표식 등).
## 만드는 곳: BattleSession.card_forecast() · item_forecast() · intent_forecast()

## 한 유닛에게 생길 변화
class Change extends RefCounted:
	## 이대로 쓰면 남을 HP
	var hp: int
	## 이대로 쓰면 남을 방어도 (얻은 몫 포함)
	var block: int
	## 이대로 쓰면 남을 스태미너
	var stamina: int
	## 들어올 피해의 합 (방어도에 막힐 몫까지)
	var damage := 0
	## 얻을 방어도의 합
	var block_gain := 0
	## 걸릴 상태 [[StatusData, 수치], …]. 같은 상태는 한 줄로 합친다
	var statuses := []

	func _init(u: BattleUnit) -> void:
		hp = u.hp
		block = u.block
		stamina = u.stamina

## 유닛 → 변화. 아무 일도 안 생기는 유닛은 없다
var changes := {}

var _battle: Battle


func _init(battle: Battle) -> void:
	_battle = battle


## u 의 변화 (없으면 지금 값으로 새로 만든다)
func of(u: BattleUnit) -> Change:
	if not changes.has(u):
		changes[u] = Change.new(u)
	return changes[u]


## 아직 쓰러지지 않을 유닛인지
func survives(u: BattleUnit) -> bool:
	return u.alive and (not changes.has(u) or changes[u].hp > 0)


## 피해. amount = Battle.damage_result 까지 계산한 값 (방어도에 막히기 전). 규칙은 Battle.apply_damage 와 같다
func hit(actor: BattleUnit, target: BattleUnit, amount: int) -> void:
	# 1. 대신 맞아 주는 유닛이 있으면 그 유닛에게
	var c := of(_battle.damage_receiver(actor, target))
	c.damage += amount
	# 2. 방어도가 먼저 막고 남은 만큼 HP 가 깎인다. 불굴이면 1 로 버틴다
	var blocked := DamageCalc.blocked(amount, c.block)
	c.block -= blocked
	_drop(c, _battle.damage_receiver(actor, target), amount - blocked)
	# 3. 스태미너는 막힌 양까지 깎인다
	c.stamina = maxi(0, c.stamina - amount)
	# 4. 흡혈
	if actor and survives(actor):
		heal(actor, floori(amount * actor.status_sum(&"lifesteal_percent") / 100.0))


## 피해가 아닌 HP 감소 (HP 비용 등). 방어도·스태미너와 상관없다
func lose_hp(u: BattleUnit, amount: int) -> void:
	if amount > 0:
		_drop(of(u), u, amount)


## 회복. amount = 받는 회복 % 를 적용하기 전 값
func heal(u: BattleUnit, amount: int) -> void:
	if amount > 0 and survives(u):
		var c := of(u)
		c.hp = maxi(c.hp, mini(u.get_stat(BattleTypes.Stat.HP), c.hp + _battle.heal_result(u, amount)))


## 방어도 얻기. amount = 얻는 방어도 % 를 적용하기 전 값
func add_block(u: BattleUnit, amount: int) -> void:
	if amount > 0 and survives(u):
		var c := of(u)
		var gain := _battle.block_result(u, amount)
		c.block += gain
		c.block_gain += gain


## 상태 걸기 (면역이 막으면 적지 않는다)
func add_status(u: BattleUnit, status: StatusData, stacks: int) -> void:
	if stacks <= 0 or not survives(u) or _battle.debuff_blocked(u, status):
		return
	for pair in of(u).statuses:
		if pair[0] == status:
			pair[1] += stacks
			return
	of(u).statuses.append([status, stacks])


func _drop(c: Change, u: BattleUnit, amount: int) -> void:
	var least := 1 if u.first_status_with(&"prevents_death") else 0
	c.hp = mini(c.hp, maxi(least, c.hp - amount))
