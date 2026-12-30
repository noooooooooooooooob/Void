@tool
class_name CardChip
extends HBoxContainer
## 카드에 크게 적는 숫자 하나: 기호 + 숫자 (`Scenes/ui/card_view/card_chip.tscn`). CardView 가 CardNumbers 의 숫자마다 하나씩 복제한다.
## 기호와 색은 여기 인스펙터에서 고친다. 색을 정하지 않은 것은 카드 분류 색을 쓴다.

## 종류마다의 기호 (상태는 그 상태의 기호를 쓴다)
@export var icons: Dictionary[CardNumbers.Kind, Texture2D] = {}
## 종류마다의 기호 색
@export var colors: Dictionary[CardNumbers.Kind, Color] = {}
## 상태마다의 기호 색 (상태 id → 색)
@export var status_colors: Dictionary[String, Color] = {}
## 지금 못 쓰는 카드의 색
@export var dimmed_color := Color("9aa0ab")
## 글씨 (테마 변형), 큰 것부터. 0 = 전투 안의 결과값, 1 = 전투 밖의 비율, 그 뒤는 자리가 모자랄 때
@export var styles: Array[StringName] = [&"PaperNumber", &"PaperStrong", &"PaperText", &"PaperSmall"]

## 적힌 글. 예) "9×2" (테스트에서도 읽는다)
var text: String:
	get:
		return %Text.text


## 숫자 하나를 적는다. base = 카드 분류 색
func set_item(item: CardNumbers.Item, base: Color, dimmed := false) -> void:
	var symbol: Texture2D = item.status.icon if item.status else icons.get(item.kind)
	%Symbol.texture = symbol
	%Symbol.visible = symbol != null
	if symbol:
		%Symbol.custom_minimum_size.y = UiInk.odd_dots(symbol.get_height())
	var color: Color = status_colors.get(item.status.id, base) if item.status else colors.get(item.kind, base)
	%Symbol.modulate = dimmed_color if dimmed else color
	%Text.text = item.label()
	# 수치가 없는 상태는 기호만. 기호도 없으면 이름으로
	if %Text.text == "" and symbol == null and item.status:
		%Text.text = item.status.loc_name()
	%Text.visible = %Text.text != ""
	if dimmed:
		%Text.add_theme_color_override("font_color", dimmed_color)
	else:
		%Text.remove_theme_color_override("font_color")


## 글씨 (styles 의 몇 번째) 와 기호·글 사이 (px)
func set_style(style: int, gap: int) -> void:
	var l: Label = %Text
	l.theme_type_variation = styles[mini(style, styles.size() - 1)]
	add_theme_constant_override("separation", gap)
	# 글씨 크기가 달라도 점 자리에 놓이게 칸을 홀수 점 높이로 (너비는 점의 배수로)
	l.custom_minimum_size = Vector2.ZERO
	var need := l.get_minimum_size()
	l.custom_minimum_size = Vector2(ceilf(need.x / UiInk.DOT) * UiInk.DOT, UiInk.odd_dots(need.y))
