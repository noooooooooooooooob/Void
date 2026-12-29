@tool
class_name MiniCard
extends Control
## 아주 작은 카드 한 장 (`Scenes/ui/card_view/mini_card.tscn`): 종이와 분류 색만 있다.
## 보상 줄의 그림, 날아가는 카드처럼 내용을 읽을 수 없는 크기에 쓴다. 크기는 노드의 크기를 그대로 따른다.

## 카드 분류 (CardData.category). 위쪽 그림 자리의 색이 된다
@export_enum("attack", "skill", "special", "enemy") var category := "attack":
	set(v):
		category = v
		if is_node_ready():
			%Top.color = color_of(category)


func _ready() -> void:
	%Top.color = color_of(category)


## 카드 분류의 색 (CardData.category)
static func color_of(kind: String) -> Color:
	match kind:
		"skill":
			return UiInk.SKILL
		"special":
			return UiInk.SPECIAL
		"enemy":
			return UiInk.ENEMY
	return UiInk.ATTACK
