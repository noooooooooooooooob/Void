class_name EnemyIntent
extends RefCounted
## 적의 행동 예고 하나 (설계 docs/superpowers/specs/2026-12-08-enemy-intent-design.md).
## 라운드 시작에 EnemyAI.make_intents 가 적의 행동 수만큼 만들어 BattleUnit.intents 에 넣고,
## 그 적의 차례에 맨 앞 예고를 꺼내 쓴다. 화면은 이것을 읽어 머리 위 아이콘·호버 카드 정보를 그린다.
## 예고 카드는 덱·손패·버린 더미 어디에도 없고 여기에만 있다.

## 머리 위 아이콘 종류. 화면의 IntentIcon.icons 배열이 이 순서를 따른다.
enum Kind { ATTACK, DEFEND, MOVE, OTHER }

## 이번 행동에 쓸 카드 (예고하면 바뀌지 않는다 — 사용자 결정 B)
var card: CardData
## 원거리 카드의 기억한 대상. 대상이 유효한 동안 유지하고, 무효가 되면 Battle.intent_origin 이 다시 고른다.
## 근접·아군·자신 카드는 볼 때마다 계산하므로 null.
var target: BattleUnit
## 칸 공격(CardData.tile_strike)이 노린 칸. 라운드 시작의 좌표를 기억하고, 이동한 대상을 따라가지 않는다. 지목 공격이면 NO_CELL
var locked_cell := BattleTypes.NO_CELL
## 칸 공격이 실제로 치는 칸들 (화면의 붉은 칸)
var locked_tiles: Array[Vector2i] = []


## 칸 공격 예고인지 (아니면 근접·지목·방어 등)
func is_tile_strike() -> bool:
	return locked_cell != BattleTypes.NO_CELL


## 이 예고가 cell 을 치는지
func covers(cell: Vector2i) -> bool:
	return cell in locked_tiles


func _init(intent_card: CardData = null, intent_target: BattleUnit = null) -> void:
	card = intent_card
	target = intent_target


## 카드 효과로 아이콘 종류를 고른다 (설계: 사용자 이견 없음). 우선순위 공격 > 방어 > 이동 > 기타.
## 피해 효과가 하나라도 있으면 공격, 아니면 방어도면 방어, 끌어당기기면 이동, 그 밖(버프·회복 등)은 기타.
## 반복·조건 효과 안의 효과도 펼쳐서 본다.
static func kind_of(c: CardData) -> Kind:
	if c == null:
		return Kind.OTHER
	var found := {}
	_collect(c.effects, found)
	if found.has(Kind.ATTACK):
		return Kind.ATTACK
	if found.has(Kind.DEFEND):
		return Kind.DEFEND
	if found.has(Kind.MOVE):
		return Kind.MOVE
	return Kind.OTHER


## effects 와 그 안의 묶음 효과(반복·조건)를 펼쳐 찾은 종류를 found 에 표시한다.
static func _collect(effects: Array, found: Dictionary) -> void:
	for e in effects:
		if e is DamageEffect:
			found[Kind.ATTACK] = true
		elif e is BlockEffect:
			found[Kind.DEFEND] = true
		elif e is PullEffect:
			found[Kind.MOVE] = true
		elif e is RepeatEffect or e is ConditionalEffect:
			_collect(e.effects, found)
