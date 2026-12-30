@tool  # 에디터에서 핀을 바꾸면 바로 보이게
class_name DeckCard
extends Control
## 덱 보기에 꽂힌 카드 한 장 (`Scenes/ui/office_screen/deck_card.tscn`). 같은 카드가 여러 장이면 뒤에 한 장이 더 겹쳐 보이고 "×2" 가 붙는다.
## 설명은 적지 않는다. 마우스를 올리면 덱 보기가 큰 카드로 펼친다 (DeckView).

## 꽂은 핀 그림
@export var pin: Texture2D:
	set(v):
		pin = v
		if is_node_ready():
			%Pin.texture = pin

## 이 카드
var card: CardData
## 같은 카드의 장수
var count := 1


func _ready() -> void:
	%Pin.texture = pin


## 카드와 장수를 적는다. unit = 카드 주인 (그림에 그 사람의 동작을 쓴다)
func set_card(shown: CardData, copies: int, unit: UnitData) -> void:
	card = shown
	count = copies
	%Card.set_card(shown, unit)
	%Single.visible = copies <= 1
	%More.visible = copies > 1
	%CountTag.visible = copies > 1
	%CountText.text = "×%d" % copies
