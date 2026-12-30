class_name BagStrip
extends Control
## 가방의 작은 다섯 칸 (`bag_strip.tscn`). 보상 화면의 오른쪽 위: 지금 무엇을 가졌는지와 빈자리가 보인다.
## 새로 받은 아이템은 conceal() 로 잠깐 숨겼다가, 날아온 그림이 닿으면 land() 로 보인다.

## 아이템이 들어온 칸의 테두리가 밝은 시간 (초)
@export var land_time := 0.26

var _items: Array[ConsumableData] = []
var _concealed := -1


## 가방의 아이템들을 칸에 그린다
func set_items(items: Array[ConsumableData]) -> void:
	_items = items.duplicate()
	for i in %Slots.get_child_count():
		var item: ConsumableData = _items[i] if i < _items.size() else null
		var picture: TextureRect = %Slots.get_child(i).get_node("Picture")
		picture.texture = item.picture() if item else null
		picture.visible = i != _concealed


## index 칸의 그림을 숨긴다 (아직 날아오는 중)
func conceal(index: int) -> void:
	_concealed = index
	set_items(_items)


## 숨긴 칸에 그림이 닿았다: 다시 보이고 테두리가 잠깐 밝다
func land() -> void:
	if _concealed < 0:
		return
	var edge: ColorRect = %Slots.get_child(_concealed).get_node("Edge")
	_concealed = -1
	set_items(_items)
	edge.color = UiInk.LAMP
	create_tween().tween_property(edge, "color", UiInk.LINE, 0.0).set_delay(land_time)


## index 칸의 가운데 (화면 좌표)
func slot_center(index: int) -> Vector2:
	return %Slots.get_child(index).get_global_rect().get_center()


## 들어 있는 아이템 이름들
func names() -> PackedStringArray:
	return PackedStringArray(_items.map(func(i): return i.loc_name()))
