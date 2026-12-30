@tool  # 에디터에서 종류를 바꾸면 바로 보이게
class_name EquipSlot
extends PanelContainer
## 장비 칸 하나 (`Scenes/ui/office_screen/equip_slot.tscn`). 비어 있으면 점선 안에 종류의 이름, 착용했으면 장비의 이름.
## 마우스를 올리면 장비의 설명이 뜬다. 같은 종류를 여러 개 착용했으면 첫 이름 뒤에 "+1".

## 비어 있을 때 적는 종류의 이름 (EquipmentData.slot → 번역 키)
const KIND_KEYS := {"weapon": "UI_EQUIP_WEAPON", "armor": "UI_EQUIP_ARMOR", "accessory": "UI_EQUIP_ACCESSORY"}

## 종류 (EquipmentData.slot)
@export_enum("weapon", "armor", "accessory") var slot := "weapon":
	set(v):
		slot = v
		show_items([])

## 적힌 글 (비어 있으면 종류의 번역 키)
var text: String:
	get:
		return %Text.text
## 착용한 장비가 있는지
var worn := false


func _ready() -> void:
	show_items([])


## 착용한 장비들 중 이 칸의 것을 적는다
func show_items(equipment: Array) -> void:
	if not is_node_ready():
		return
	var mine := equipment.filter(func(e): return e != null and e.slot == slot)
	worn = not mine.is_empty()
	theme_type_variation = &"EquipBoxWorn" if worn else &"EquipBox"
	%Text.add_theme_color_override("font_color", UiInk.PAPER_TEXT if worn else UiInk.PAPER_SOFT)
	if worn:
		%Text.text = mine[0].loc_name() + (" +%d" % (mine.size() - 1) if mine.size() > 1 else "")
	else:
		%Text.text = KIND_KEYS[slot]
	tooltip_text = "\n".join(mine.map(func(e): return "%s\n%s" % [e.loc_name(), e.loc_description()]))
