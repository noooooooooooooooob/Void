class_name BattleHistory
extends RefCounted
## 전투 하나의 기록: 누가 어떤 카드를 썼는지, 누가 누구에게 피해를 줬는지 (라운드 번호와 함께).
## Battle 이 하나 가지고(Battle.history) 이벤트를 내기 전에 적는다 — 이벤트를 받는 쪽도 최신 기록을 본다.
## "이번 라운드에 ~했나" 같은 조건·규칙은 변수를 따로 두지 않고 여기에 물어본다
## (StS2 CombatHistory 참고, 설계 docs/superpowers/specs/2026-12-10-battle-history-design.md).

## 카드 사용 기록 한 줄
class CardRecord:
	## 카드를 쓴 유닛
	var actor: BattleUnit
	## 실제로 쓴 카드 (대체·강화 반영)
	var card: CardData
	## 쓴 라운드
	var round: int

## 피해 기록 한 줄
class DamageRecord:
	## 피해를 준 유닛 (상태 피해 등이면 null)
	var actor: BattleUnit
	## 피해를 받은 유닛 (대신 맞기면 대신 맞은 유닛)
	var target: BattleUnit
	## 피해의 출처 (CardData·StatusData 등, 없으면 null)
	var source
	## 방어도·HP 에 들어간 피해 (배율 뒤)
	var amount: int
	## 피해를 준 라운드
	var round: int

## 지금 라운드 번호. 전투 시작 전 0, 첫 라운드 1 (Battle.start_round 가 next_round 를 부른다)
var round: int = 0
## 이번 전투의 카드 사용 기록 (쓴 순서)
var cards: Array[CardRecord] = []
## 이번 전투의 피해 기록 (준 순서)
var damage: Array[DamageRecord] = []


## 기록을 비운다 (전투 시작). 라운드도 0 으로
func clear() -> void:
	round = 0
	cards.clear()
	damage.clear()


## 새 라운드로 (라운드 번호 +1)
func next_round() -> void:
	round += 1


## actor 가 card 를 썼다
func record_card(actor: BattleUnit, card: CardData) -> void:
	var r := CardRecord.new()
	r.actor = actor
	r.card = card
	r.round = round
	cards.append(r)


## actor 가 target 에게 source 로 amount 피해를 줬다
func record_damage(actor: BattleUnit, target: BattleUnit, source, amount: int) -> void:
	var r := DamageRecord.new()
	r.actor = actor
	r.target = target
	r.source = source
	r.amount = amount
	r.round = round
	damage.append(r)


## 이번 라운드에 target 에게 카드 피해를 준 유닛들 (행위자가 있는 것만, 겹치지 않게, 처음 친 순서).
## 예) 무리 사냥 "이번 라운드에 아군이 공격한 적이면" (HitThisRoundCondition, 홍연 4단계 2026-12-08)
func attackers_this_round(target: BattleUnit) -> Array[BattleUnit]:
	var out: Array[BattleUnit] = []
	for r in damage:
		if r.round == round and r.target == target and r.actor != null and r.source is CardData \
				and not out.has(r.actor):
			out.append(r.actor)
	return out


## 이번 전투에서 unit 이 쓴 카드의 빌드별 장수 { 빌드: 장수 }. 빌드 "none" 은 세지 않는다.
## 본능 고르기 후보 1장을 가장 많이 쓴 빌드에서 뽑는 데 쓴다 (홍연 3단계 2026-12-05)
func build_counts(unit: BattleUnit) -> Dictionary:
	var out := {}
	for r in cards:
		if r.actor == unit and r.card.build != "none":
			out[r.card.build] = int(out.get(r.card.build, 0)) + 1
	return out
