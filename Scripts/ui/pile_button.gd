@tool
class_name PileButton
extends MarginContainer
## 카드 더미 하나의 장수 (`pile_button.tscn`): 덱 · 묘지 · 제외. 전투 화면 오른쪽 아래.
## 누르면 pressed 를 알린다 (더미 안의 카드를 보여 주는 것은 전투 화면이 한다).

## 더미를 눌렀을 때
signal pressed

## 더미 이름 (i18n 키)
@export var word := "UI_BATTLE_DECK":
	set(v):
		word = v
		_paint()
## 카드 그림의 색
@export var icon_color := Color("e9ecec"):
	set(v):
		icon_color = v
		_paint()

## 보이는 장수
var count := 0:
	set(v):
		count = v
		_paint()


func _ready() -> void:
	%Button.pressed.connect(func(): pressed.emit())
	_paint()


## 카드가 나오고 들어가는 자리 (화면 좌표)
func mouth() -> Vector2:
	return %Icon.get_global_rect().get_center()


func _paint() -> void:
	if not is_node_ready():
		return
	%Icon.modulate = icon_color
	%Count.text = str(count)
	%Word.text = word
