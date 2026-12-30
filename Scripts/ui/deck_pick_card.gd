class_name DeckPickCard
extends LookButton
## 덱에서 카드 한 장을 고르는 화면(DeckPick)의 카드 하나 (`Scenes/ui/shop_screen/deck_pick_card.tscn`).
## 같은 카드는 한 자리에 겹치고 장수를 적는다. 고를 수 없는 카드는 어둡다 (눌러도 까닭만 알려 준다).

## 이 카드
var card: CardData
## 같은 카드의 장수
var count := 1
## 덱에서 이 카드가 처음 놓인 칸
var index := 0
## 고를 수 있는지
var can_pick := true


## 카드·장수·덱의 칸·주인을 적는다
func set_card(c: CardData, copies: int, at: int, unit: UnitData, ok: bool) -> void:
	card = c
	count = copies
	index = at
	can_pick = ok
	%Deck.set_card(c, copies, unit)
	%Deck.get_node("%Card").set_dimmed(not ok)
