class_name PassiveTag
extends MarginContainer
## 종이에 적힌 패시브 하나 (`Scenes/ui/office_screen/passive_tag.tscn`): 기호와 이름. 마우스를 올리면 밑줄이 그어지고,
## 설명 쪽지는 이 태그를 가진 화면이 띄운다 (Roster).

## 적힌 상태
var status: StatusData


func _ready() -> void:
	mouse_entered.connect(%Line.show)
	mouse_exited.connect(%Line.hide)


## 적을 상태를 정한다
func set_status(data: StatusData) -> void:
	status = data
	%Symbol.texture = data.icon
	%Symbol.modulate = UiInk.on_paper(data.icon_color)
	%Symbol.visible = data.icon != null
	%Name.text = data.loc_name()
