class_name InfoTipLine
extends MarginContainer
## 설명 쪽지의 추가 설명 한 줄 (`info_tip_line.tscn`). 지금 해당하는 줄은 화살표와 등불색으로 보인다.
## 예) 혈안의 다섯 단계 — 지금 단계만 등불색

## 지금 해당하는 줄인가
var current := false


## 글을 넣고 지금 줄인지 정한다
func set_line(text: String, is_current: bool) -> void:
	current = is_current
	%Text.text = text
	%Text.add_theme_color_override("font_color", UiInk.LAMP if is_current else UiInk.GREY)
	%Arrow.self_modulate.a = 1.0 if is_current else 0.0
	%Mark.visible = is_current
