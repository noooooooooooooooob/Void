@tool  # 에디터에서 칸을 채우면 바로 보이게
class_name StatRow
extends VBoxContainer
## 종이에 적힌 능력치 한 줄 (`Scenes/ui/office_screen/stat_row.tscn`): 기호 · 이름 · 숫자, 밑에 가는 줄.

## 기호와 색
@export var icon: Texture2D:
	set(v):
		icon = v
		_refresh()
@export var icon_color := Color.WHITE:
	set(v):
		icon_color = v
		_refresh()
## 이름의 번역 키
@export var key := "":
	set(v):
		key = v
		_refresh()
## 숫자 ("100", "1~10")
@export var value := "":
	set(v):
		value = v
		_refresh()
## 밑줄을 긋는지 (맨 아래 줄은 끈다)
@export var underline := true:
	set(v):
		underline = v
		_refresh()


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if is_node_ready():
		%Icon.texture = icon
		%Icon.modulate = icon_color
		%Key.text = key
		%Value.text = value
		%Line.visible = underline
