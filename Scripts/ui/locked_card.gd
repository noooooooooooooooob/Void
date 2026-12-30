@tool  # 에디터에서 종이를 바꾸면 바로 보이게
class_name LockedCard
extends Control
## 아직 잠긴 카드 한 장 (`Scenes/ui/office_screen/locked_card.tscn`). 게시판의 잠긴 의뢰처럼 먹에 젖어 있고, 이름과 열리는 급만 보인다.

## 먹에 젖은 종이
@export var paper: Texture2D:
	set(v):
		paper = v
		if is_node_ready():
			%Paper.texture = paper

## 이 카드
var card: CardData


func _ready() -> void:
	%Paper.texture = paper


## 카드를 적는다
func set_card(shown: CardData) -> void:
	card = shown
	%Name.text = shown.loc_name()
	%When.text = tr("UI_DECK_LOCKED_UNTIL") % UnitGrade.loc_name(shown.unlock_grade)
