@tool
class_name ValueSource
extends Resource
## 효과 수치나 스탯 보정에 곱하는 "배율"의 기반 클래스. (설계 문서 4.4)
## 예) 소모한 핏방울 수만큼 피해 → DamageEffect.multiplier = ConsumedValue("blood_drop")
## 새 배율은 이 클래스를 상속해서 evaluate 를 구현한다.


## 배율 값을 계산한다. ctx: 지금 실행 중인 효과·보정의 정보(EffectContext).
func evaluate(_ctx: EffectContext) -> float:
	return 1.0


## 카드를 쓰기 전(손패 미리보기)에도 값을 알 수 있는지. false 면 미리보기에서 그 효과의 수치를 숨긴다.
## 예) RecordedValue 는 앞 효과가 실행돼야 값이 생겨서, 미리보기 때는 늘 0 이라 false.
func known_in_preview() -> bool:
	return true


## 전투 밖(덱 보기·상점)의 카드에 적을 비율 %. 그때그때 달라서 적을 수 없으면 -1.
## 예) 소모한 쉴드의 150% → 150 / 잃은 HP 에 따라 커지는 피해 → 100 (HP 가 가득일 때)
func outside_percent() -> float:
	return -1.0
