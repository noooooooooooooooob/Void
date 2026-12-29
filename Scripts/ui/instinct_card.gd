class_name InstinctCard
extends Control
## 본능 고르기의 카드 한 장 (`instinct_card.tscn`): 왼쪽에 그림, 오른쪽에 이름과 설명. 마우스를 올리면 떠오르고 누르면 picked 를 낸다.
## `instinct_pick.tscn` 에 세 장이 놓여 있다. 그림은 검은 그림자라서 뒤의 바탕색(Band)이 비친다 (`Art_src/ui/make_instincts.py`).
## 본능은 카드가 아니라서 CardView 를 쓰지 않는다 (SP·분류 색이 없음).

## 이 카드를 눌렀을 때
signal picked()

## 마우스를 올리면 떠오르는 높이 (px)
@export var rise := 12.0
## 그림의 바탕색
@export var band_color := Color("5f1a19")
## 마우스를 올렸을 때의 바탕색
@export var band_color_hover := Color("8e211e")
## 가장 낮은 카드 높이 (px). 설명이 길면 위로 길어진다
@export var smallest_height := 162.0
## 설명과 카드 아래 끝 사이 (px)
@export var bottom_margin := 15.0
## 설명에서 수치를 칠하는 색
@export var mark_color := Color("a8281c")
## 설명에서 수치와 함께 칠할 상태들 (예: "출혈 1")
@export var marked_statuses: Array[StatusData] = []

## 누를 수 있는지. 나타나는 동안에는 꺼져 있다 (방금 카드를 쓴 클릭이 본능까지 고르지 않게)
var takes_clicks := true
## 보여 주는 본능
var instinct: InstinctData


func _ready() -> void:
	mouse_entered.connect(_hover.bind(true))
	mouse_exited.connect(_hover.bind(false))
	_hover(false)


## 본능 데이터로 칸을 채운다
func set_instinct(data: InstinctData) -> void:
	instinct = data
	%Picture.texture = data.art
	%Name.text = data.loc_name()
	var names := PackedStringArray()
	for s in marked_statuses:
		names.append(s.loc_name() + " \\d+")
	var text: RichTextLabel = %Text
	text.text = CardView.marked(data.loc_description(), mark_color, names)
	text.size.y = text.get_content_height()
	custom_minimum_size.y = maxf(smallest_height, text.position.y + text.size.y + bottom_margin)


## 나타날 차례를 기다리게 숨긴다
func wait() -> void:
	%Player.stop()
	%Lift.visible = false
	takes_clicks = false


## 아래에서 올라오며 나타난다. 다 올라온 뒤부터 누를 수 있다
func appear() -> void:
	takes_clicks = false
	%Player.play("appear")
	if not GameSettings.ink_motion:
		%Player.advance(%Player.current_animation_length)


func _hover(on: bool) -> void:
	%Lift.position.y = -rise if on else 0.0
	%Select.visible = on
	%Band.color = band_color_hover if on else band_color


## 왼쪽 클릭으로 고른다
func _gui_input(event: InputEvent) -> void:
	if takes_clicks and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		picked.emit()
