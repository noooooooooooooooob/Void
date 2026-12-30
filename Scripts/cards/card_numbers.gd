class_name CardNumbers
extends RefCounted
## 카드 그림 아래에 크게 적는 숫자들: 피해 · 방어도 · 회복 · 거는 상태 · HP 소모 · 얻는 SP · 본능 레벨업 · 드로우.
## 카드의 비용과 효과가 저마다 add_numbers() 로 여기에 적는다 (새 효과를 만들면 add_numbers 도 채운다).
## - 전투 밖 (덱 보기·상점·보상): 쓰는 사람이 없으니 "60%" 처럼 비율로 적는다 → CardNumbers.of_card(card)
## - 전투 안: 실제로 들어갈 결과값을 적는다 (치명·방어도 제외) → BattleSession.card_numbers() · intent_numbers()
## 화면에는 CardView 가 기호와 색을 입혀 보인다 (색·기호는 `Scenes/ui/card_view/card_chip.tscn` 에서 고친다).

## 숫자의 종류. 적히는 순서이기도 하다
enum Kind { DAMAGE, BLOCK, HEAL, STATUS, LOSE_HP, SP, LEVEL, DRAW }

## 숫자 하나
class Item extends RefCounted:
	## 종류
	var kind: Kind
	## 적을 글. 예) "9" "60%" "+2" "-10" "×2". 수치가 없는 상태는 "" (기호만)
	var text: String
	## 되풀이 횟수. 2 이상이면 뒤에 "×3" 을 붙인다
	var times := 1
	## 거는 상태 (STATUS 일 때만)
	var status: StatusData

	## 횟수까지 붙인 글
	func label() -> String:
		return text if times <= 1 else "%s×%d" % [text, times]

## 적힌 숫자들 (Kind 순서)
var items: Array[Item] = []
## 이 카드가 거는 상태들 (수치를 아직 모르는 것도). 카드 옆 설명 쪽지에 쓴다
var statuses: Array[StatusData] = []
## 전투 안의 결과값인지 (false = 전투 밖의 비율)
var in_battle := false
# 조건이 맞아야 들어가는 숫자들. 전투 밖에서는 조건을 모르므로, 다른 숫자가 하나도 없을 때만 쓴다
var _conditional: Array[Item] = []


## card 의 숫자들. ctx 를 주면 전투 안(결과값), null 이면 전투 밖(비율)
static func of_card(card: CardData, ctx: EffectContext = null) -> CardNumbers:
	var out := CardNumbers.new()
	out.in_battle = ctx != null
	for cost in card.costs:
		if cost:
			cost.add_numbers(ctx, out)
	for effect in card.effects:
		if effect:
			effect.add_numbers(ctx, out)
	if out.items.is_empty():
		out.items = out._conditional
	return out


## 숫자 하나를 더한다. 같은 종류·같은 글이 이미 있으면 횟수만 늘린다 (광포한 할퀴기 9 두 번 = "9×2")
func add(kind: Kind, text: String, status: StatusData = null, times := 1) -> void:
	for i in items:
		if i.kind == kind and i.text == text and i.status == status:
			i.times += times
			return
	var item := Item.new()
	item.kind = kind
	item.text = text
	item.status = status
	item.times = times
	# 종류 순서대로, 같은 종류끼리는 적은 순서대로
	var at := items.size()
	while at > 0 and items[at - 1].kind > kind:
		at -= 1
	items.insert(at, item)


## 거는 상태 하나. 숨은 상태는 적지 않고, 수치를 안 쓰는 상태는 기호만 보인다. stacks 0 = 수치를 아직 모름 (설명에만)
func add_status(status: StatusData, stacks: int) -> void:
	if status == null or status.hidden:
		return
	mention(status)
	if stacks > 0:
		add(Kind.STATUS, str(stacks) if status.uses_stacks else "", status)


## 설명 쪽지에 나올 상태를 적어 둔다 (한 번만)
func mention(status: StatusData) -> void:
	if status and not statuses.has(status):
		statuses.append(status)


## effects 가 적는 숫자들을 times 번 되풀이해 더한다 (연타)
func add_repeated(effects: Array[CardEffect], ctx: EffectContext, times: int) -> void:
	var inner := _collect(effects, ctx)
	inner.statuses.map(mention)
	for i in inner.items:
		add(i.kind, i.text, i.status, i.times * times)


## 조건이 맞아야 들어가는 effects. 전투 밖에서는 조건을 모르므로 따로 두었다가, 다른 숫자가 없을 때만 보인다
## (여러 묶음이면 마지막 것 — 무리 사냥: [아군이 친 적 128%] [아니면 80%] → 80%)
func add_conditional(effects: Array[CardEffect]) -> void:
	var inner := _collect(effects, null)
	inner.statuses.map(mention)
	_conditional = inner.items


## 전투 밖에서 적을 비율 글. 공격·방어의 percent % (use_flat 이면 고정값 flat) × 배율. 숫자로 적을 수 없으면 ""
static func share_text(percent: float, use_flat: bool, flat: int, multiplier: ValueSource) -> String:
	var share := multiplier.outside_percent() if multiplier else 100.0
	if not use_flat:
		return "%d%%" % roundi(percent * (share if share >= 0.0 else 100.0) / 100.0)
	if multiplier == null:
		return str(flat)
	return "%d%%" % roundi(flat * share) if share > 0.0 else ""


static func _collect(effects: Array[CardEffect], ctx: EffectContext) -> CardNumbers:
	var out := CardNumbers.new()
	for e in effects:
		if e:
			e.add_numbers(ctx, out)
	return out
