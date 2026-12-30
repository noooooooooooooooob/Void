@tool
class_name EnemyCard
extends Control
## 적의 카드 (`Scenes/ui/battle_screen/enemy_card.tscn`). 적 머리 위의 할 일 딱지에 마우스를 올리면 전투 화면이 띄운다.
## 플레이어 카드(CardView)와 달리 어두운 바탕에 붉은 테두리이고, 그 적의 얼굴과 이름·숫자·하는 일이 적힌다.
## 자리와 글씨는 씬에서 고친다. 높이는 설명 길이를 따른다.

## 숫자 하나의 틀 (숫자 수만큼 복제)
const CHIP := preload("res://Scenes/ui/battle_screen/enemy_chip.tscn")
## 이름의 글씨 (테마 변형). 앞의 것부터 써 보고 칸보다 길면 다음 것으로
const NAME_STYLES: Array[StringName] = [&"Strong", &"", &"Small"]

## 설명 아래의 빈 자리 (px)
@export var bottom_margin := 15.0
## 숫자가 없는 카드에서 설명이 시작되는 자리 (%Body 안, px)
@export var text_top_alone := 60.0
## 그림 띠를 뺐을 때 글이 시작되는 자리 (px)
@export var top_without_picture := 3.0
## 숫자의 기호 색 (숫자 틀에서 따로 정하지 않은 것)
@export var number_color := Color("e2483d")

## 지금 보이는 카드
var card: CardData
## 그림 띠를 보일지. 적이 화면 위쪽에 서 있어 머리 위가 좁으면 전투 화면이 끈다 (그 적이 바로 아래에 있으니 얼굴은 없어도 된다)
var with_picture := true:
	set(value):
		with_picture = value
		%Picture.visible = value
		_lay_out()

var _text_y := 0.0  # 씬에서 정한 설명의 자리 (%Body 안)


func _ready() -> void:
	_text_y = %Text.position.y


## 보여 줄 카드. unit = 그 적, frames = 이 전투에서만 쓰는 그림 (없으면 null), numbers = 지금 대상에게 줄 결과값
func show_card(c: CardData, unit: UnitData, frames: SpriteFrames, numbers: CardNumbers) -> void:
	card = c
	%Picture.show_card(c, unit, frames)
	var title: Label = %Name
	title.text = c.loc_name() if c.loc_name() != "" else tr("UI_COMMON_UNNAMED")
	for style in NAME_STYLES:
		title.theme_type_variation = style
		if title.get_theme_font("font").get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size")).x <= title.size.x:
			break
	%Text.text = c.loc_description()
	show_numbers(numbers)


## 숫자만 다시 적는다 (보고 있는 동안 대상이나 스탯이 바뀌었을 때)
func show_numbers(numbers: CardNumbers) -> void:
	var row: Control = %Numbers
	while row.get_child_count() > numbers.items.size():
		var extra := row.get_child(-1)
		row.remove_child(extra)
		extra.queue_free()
	while row.get_child_count() < numbers.items.size():
		row.add_child(CHIP.instantiate())
	for i in numbers.items.size():
		var chip: CardChip = row.get_child(i)
		chip.set_item(numbers.items[i], number_color)
		chip.set_style(0, 9)
	row.visible = not numbers.items.is_empty()
	_lay_out()


## 지금 적힌 숫자들의 글 (테스트에서 확인용)
func number_texts() -> Array:
	return %Numbers.get_children().map(func(c): return c.text)


## 첫 숫자의 글. 숫자가 없으면 ""
func number_text() -> String:
	return number_texts()[0] if %Numbers.get_child_count() > 0 else ""


# 높이를 설명 길이에 맞춘다. 숫자가 많아 넘치면 숫자 줄을 줄인다
func _lay_out() -> void:
	var row: Control = %Numbers
	var text: Label = %Text
	text.position.y = _text_y if row.visible else text_top_alone
	text.size.y = 0.0
	text.size.y = text.get_combined_minimum_size().y
	%Body.position.y = %Picture.position.y + %Picture.size.y if with_picture else top_without_picture
	size.y = %Body.position.y + text.position.y + text.size.y + bottom_margin
	row.size = Vector2.ZERO
	row.scale = Vector2.ONE * minf(1.0, text.size.x / maxf(row.get_combined_minimum_size().x, 1.0))
