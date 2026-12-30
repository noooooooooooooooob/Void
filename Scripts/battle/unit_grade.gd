@tool
class_name UnitGrade
extends RefCounted
## 사원의 급과 "어느 급에 열리는 카드인가" (모두 static, 2026-12-30).
## 급은 유닛 데이터(UnitData.grade)에, 카드가 열리는 급은 카드 데이터(CardData.unlock_grade)에 적는다.
## 전투 보상과 상점에는 그 캐릭터의 급에서 열린 카드만 나온다 (CardPool.pick_party_cards). 시작 덱과 강화에는 상관없다.
## 급을 올리는 방법은 아직 없다. 전부 열어 놓고 시험하려면 인스펙터에서 유닛의 grade 를 KNIGHT(기사)로 둔다.

## 급. 숫자가 클수록 높다
enum Rank {
	TRAINEE,  ## 수습
	FIFTH,    ## 5급
	FOURTH,   ## 4급
	THIRD,    ## 3급
	SECOND,   ## 2급
	FIRST,    ## 1급
	KNIGHT,   ## 기사
}

## 급 이름의 번역 키 (Rank 순서)
const KEYS := ["UI_GRADE_TRAINEE", "UI_GRADE_FIFTH", "UI_GRADE_FOURTH", "UI_GRADE_THIRD", "UI_GRADE_SECOND", "UI_GRADE_FIRST", "UI_GRADE_KNIGHT"]

## 둥근 급 도장에 찍는 짧은 글의 번역 키 (Rank 순서). 긴 이름이 도장에 안 들어가는 언어가 있어서 따로 둔다
const MARK_KEYS := ["UI_GRADE_MARK_TRAINEE", "UI_GRADE_MARK_FIFTH", "UI_GRADE_MARK_FOURTH", "UI_GRADE_MARK_THIRD", "UI_GRADE_MARK_SECOND", "UI_GRADE_MARK_FIRST", "UI_GRADE_MARK_KNIGHT"]


## 지금 언어의 급 이름 ("5급")
static func loc_name(rank: int) -> String:
	return TranslationServer.translate(KEYS[rank])


## 그 유닛의 급에서 열려 있는 카드인지
static func is_open(card: CardData, unit: UnitData) -> bool:
	return card.unlock_grade <= unit.grade
