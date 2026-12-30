class_name FieldIcon
extends HBoxContainer
## 모두에게 걸린 것 하나 (`field_icon.tscn`): 날씨 = 기호 + 이름, 결정 = 기호만, 잠식 = 기호 + "잠식 3".
## 전투 화면 왼쪽 위에 늘어놓는다. 유닛 줄에는 이런 효과를 따로 보여 주지 않는다 (2026-12-30 사용자 결정).
## 설명 쪽지는 이 칸을 쓰는 화면이 hovered 를 받아 띄운다.

## 마우스를 올림 / 내림
signal hovered(icon: FieldIcon)
signal unhovered

## 보여 주는 날씨 (날씨 칸이 아니면 null). 바꿀 때는 set_weather() 로
var weather: WeatherData
## 보여 주는 상태 (결정·잠식 칸이 아니면 null). 바꿀 때는 set_status() 로
var data: StatusData
## 그 상태의 수치
var count := 0


func _ready() -> void:
	mouse_entered.connect(func(): hovered.emit(self))
	mouse_exited.connect(func(): unhovered.emit())


## 보여 줄 날씨를 정한다. null 이면 칸을 숨긴다
func set_weather(w: WeatherData) -> void:
	weather = w
	data = null
	visible = w != null
	if w:
		_draw_icon(w.symbol, w.symbol_color, w.loc_name(), UiInk.WHITE)


## 보여 줄 상태를 정한다. 수치를 쓰는 상태(잠식)는 이름과 수치를 같이, 나머지(결정)는 기호만
func set_status(s: StatusData, stacks: int) -> void:
	weather = null
	data = s
	count = stacks
	visible = true
	_draw_icon(s.icon, s.icon_color, "%s %d" % [s.loc_name(), stacks] if s.uses_stacks else "", UiInk.BAD)


func _draw_icon(picture: Texture2D, tint: Color, text: String, text_color: Color) -> void:
	%Symbol.texture = picture
	%Symbol.modulate = tint
	%Text.text = text
	%Text.visible = text != ""
	%Text.add_theme_color_override("font_color", text_color)
