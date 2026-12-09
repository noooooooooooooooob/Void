class_name DamageCalc
extends RefCounted
## 피해 계산 단계 — 이름과 순서를 한 곳에 고정한다 (StS2 의 Modify 단계 참고,
## 설계 docs/superpowers/specs/2026-12-10-damage-stages-design.md). 모두 static, 계산만 한다.
##
## 순서 (ORDER):
##   [DamageEffect — 카드·상태 효과]
##   ① BASE        기준값: 공격 × % (또는 고정값)
##   ② CARD_BONUS  + 카드 피해 보너스 (들끓는 피). 카드를 쓴 유닛이 있을 때만 — 반격·상태 피해엔 없음
##   ③ MULTIPLIER  × 배율 (소모량·상태 수치 등)
##   ④ CRIT        × 치명피해/100 (대상마다 판정)
##   ⑤ ROUND       내림, 최소 1 → Battle.apply_damage 로
##   [Battle.apply_damage]
##   ⑥ GUARD       대신 맞기 감소 % (내림, 최소 1). 이 단계부터 대상 = 대신 맞는 유닛
##   ⑦ PERCENT     × (1 + 주는 %/100) × (1 + 받는 %/100) (내림, 최소 1). 주는 쪽은 행위자가 있을 때만
##   ⑧ FINAL_BONUS + 최종 피해 추가 (피 터뜨리기)
##   ⑨ BLOCK       방어도가 먼저 막고 남은 만큼 HP
## 새 피해 규칙을 만들 땐 어느 단계인지 정해서 그 단계 함수(또는 그 값을 모으는 곳)에 넣는다.

## 피해 계산 단계
enum Stage { BASE, CARD_BONUS, MULTIPLIER, CRIT, ROUND, GUARD, PERCENT, FINAL_BONUS, BLOCK }

## 단계 순서 (바꾸면 게임 규칙이 바뀐다)
const ORDER: Array[Stage] = [Stage.BASE, Stage.CARD_BONUS, Stage.MULTIPLIER, Stage.CRIT, Stage.ROUND,
	Stage.GUARD, Stage.PERCENT, Stage.FINAL_BONUS, Stage.BLOCK]


## ① 기준값: use_flat 이면 flat, 아니면 공격 × percent/100
static func base(attack: int, percent: float, use_flat: bool, flat: int) -> float:
	return float(flat) if use_flat else attack * percent / 100.0


## ② 카드 피해 보너스: card_user(카드를 쓴 유닛)의 들끓는 피 등을 더한다. 카드가 아니면(null) 그대로
static func card_bonus(value: float, card_user: BattleUnit) -> float:
	return value + card_user.card_damage_bonus() if card_user else value


## ③ 배율
static func multiply(value: float, mult: float) -> float:
	return value * mult


## ④ 치명: × 치명피해 % (판정은 부르는 쪽이 한다)
static func crit(value: float, crit_damage: float) -> float:
	return value * crit_damage / 100.0


## ⑤ 정리: 내림, 최소 1
static func round_hit(value: float) -> int:
	return maxi(1, floori(value))


## ⑥ 대신 맞기: reduction % 만큼 줄인다 (내림, 최소 1)
static func guard(amount: int, reduction: float) -> int:
	return maxi(1, floori(amount * (100.0 - reduction) / 100.0))


## ⑦ 피해 %: 주는 % 합(dealt)과 받는 % 합(taken)을 각각 곱한다 (내림, 최소 1). 둘 다 0 이면 그대로
static func percent(amount: int, dealt: float, taken: float) -> int:
	if dealt == 0.0 and taken == 0.0:
		return amount
	return maxi(1, floori(amount * (1.0 + dealt / 100.0) * (1.0 + taken / 100.0)))


## ⑧ 최종 피해 추가 (음수는 0 으로)
static func final_bonus(amount: int, bonus: int) -> int:
	return amount + maxi(0, bonus)


## ⑨ 방어도가 막는 양 (나머지가 HP 로)
static func blocked(amount: int, block: int) -> int:
	return mini(block, amount)
