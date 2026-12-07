class_name EnemyIntent
extends RefCounted
## 적의 행동 예고 하나 (설계 docs/superpowers/specs/2026-12-08-enemy-intent-design.md).
## 라운드 시작에 EnemyAI.make_intents 가 적의 행동 수만큼 만들어 BattleUnit.intents 에 넣고,
## 그 적의 차례에 맨 앞 예고를 꺼내 쓴다. 화면은 이것을 읽어 머리 위 아이콘·호버 카드 정보를 그린다.
## 예고 카드는 덱·손패·버린 더미 어디에도 없고 여기에만 있다.

## 이번 행동에 쓸 카드 (예고하면 바뀌지 않는다 — 사용자 결정 B)
var card: CardData
## 원거리 카드의 기억한 대상. 대상이 유효한 동안 유지하고, 무효가 되면 Battle.intent_origin 이 다시 고른다.
## 근접·아군·자신 카드는 볼 때마다 계산하므로 null.
var target: BattleUnit


func _init(intent_card: CardData = null, intent_target: BattleUnit = null) -> void:
	card = intent_card
	target = intent_target
