class_name WokenInstinct
extends HBoxContainer
## 본능 고르기 화면 위쪽의 "지금까지" 줄에 놓이는 이미 깨운 본능 하나: 기호와 이름 (`woken_instinct.tscn`)


## 본능 하나를 보여 준다. 기호는 그 본능이 거는 상태의 것
func set_instinct(data: InstinctData) -> void:
	%Name.text = data.loc_name()
	%Symbol.visible = data.status != null and data.status.icon != null
	if %Symbol.visible:
		%Symbol.texture = data.status.icon
		%Symbol.modulate = data.status.icon_color
