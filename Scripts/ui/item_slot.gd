class_name ItemSlot
extends Control
## 소비 아이템 칸 하나 (`item_slot.tscn`). 그림만 보인다 — 이름과 효과는 가방 아래 줄(BagPanel)과 툴팁에.
## 가방의 5칸, 결과 창의 "바꿀 칸 고르기", 상점 진열이 쓴다.
## 왼쪽 버튼을 누르면 pressed, 누른 뒤 떼면 released 를 낸다 — 전투 화면이 이것으로 카드처럼 끌어서 쓴다.
## (마우스를 누른 칸이 뗄 때의 입력도 받으므로, 다른 곳까지 끌고 가서 떼도 released 가 나온다)
## 빈 칸은 눌러도 아무것도 내지 않는다.

## 아이템이 있는 칸에서 왼쪽 버튼을 눌렀을 때. index = 가방 칸 번호
signal pressed(index: int)
## pressed 를 낸 뒤 왼쪽 버튼을 뗐을 때 (어디서 떼든). index = 가방 칸 번호
signal released(index: int)

## 테두리 색: 평소 / 마우스를 올린 아이템·고른 아이템
@export var edge_color := Color("3a3d46")
@export var lit_color := Color("ffb93c")
## 지금 쓸 수 없는 아이템의 어두운 색
@export var dimmed_tint := Color(0.45, 0.45, 0.45)
## 끌고 있는 아이템이 칸에 남는 진하기
@export_range(0.0, 1.0, 0.05) var held_alpha := 0.25

## 가방에서 이 칸의 번호 (0 부터). 패널이 정해 준다.
var index := 0
## 이 칸의 아이템 (빈 칸이면 null)
var item: ConsumableData = null

var _down := false      # 이 칸에서 누른 채인지 (released 를 한 번만 내려고)
var _hover := false
var _dimmed := false
var _selected := false


func _ready() -> void:
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	_refresh()  # 트리에 들어가기 전에 set_item 을 불렀으면 여기서 그린다


## 보여 줄 아이템을 정한다. null 이면 빈 칸
func set_item(new_item: ConsumableData) -> void:
	item = new_item
	_refresh()


## 지금 쓸 수 없는 아이템을 어둡게 표시한다 (적 차례·연출 중·전투 끝).
func set_dimmed(on: bool) -> void:
	_dimmed = on
	_refresh()


## 고른(끌고 있는) 칸: 등불색 테두리, 그림은 옅게 (그림은 마우스가 들고 있다)
func set_selected(on: bool) -> void:
	_selected = on
	_refresh()


## 칸의 그림을 잠깐 숨긴다 (새로 산 아이템이 날아오는 동안)
func set_concealed(on: bool) -> void:
	%Content.visible = not on


## 어둡게 표시 중인지
func is_dimmed() -> bool:
	return _dimmed


## 고른 칸으로 표시 중인지
func is_selected() -> bool:
	return _selected


## 마우스가 올라와 있는지
func is_hovered() -> bool:
	return _hover


func _on_hover(on: bool) -> void:
	_hover = on
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	# 1. 그림, 없으면 이름 첫 글자
	var picture := item.picture() if item else null
	%Picture.texture = picture
	%Letter.visible = item != null and picture == null
	%Letter.text = item.loc_name().left(1) if item else ""
	%Content.modulate = Color(dimmed_tint, held_alpha if _selected else 1.0) if _dimmed else Color(1, 1, 1, held_alpha if _selected else 1.0)
	%Edge.color = lit_color if item and (_selected or (_hover and not _dimmed)) else edge_color
	# 2. 마우스를 올리면 뜨는 툴팁: 이름 + 설명 + 효과 줄 (빈 줄은 뺀다)
	var tip := PackedStringArray()
	if item:
		for t in [item.loc_name(), item.loc_description(), item.describe_lines()]:
			if not t.is_empty():
				tip.append(t)
	tooltip_text = "\n".join(tip)


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if event.pressed:
		if item == null:
			return
		_down = true
		pressed.emit(index)
	elif _down:
		_down = false
		released.emit(index)
