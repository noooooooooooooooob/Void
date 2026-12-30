class_name LevelBar
extends HSlider
## 칸으로 된 음량 막대 (`Scenes/ui/settings_panel/level_bar.tscn`). Godot 의 HSlider 그대로이고 칸 모양은 테마 변형 LevelBar 가 그린다.
## 누른 칸까지 켜진다. 첫 칸만 켜져 있을 때 그 칸을 다시 누르면 0. 글쇠는 ←/→.

## 칸 하나의 폭 (px, 사이 간격 포함). 막대의 폭 = 칸 수 × 이 값
@export var cell_width := 42.0


func _ready() -> void:
	value_changed.connect(func(_v): _show_number())
	_show_number()


## 값을 보여 주기만 한다 (value_changed 를 알리지 않음)
func show_level(level: float) -> void:
	set_value_no_signal(level)
	queue_redraw()
	_show_number()


# HSlider 는 가까운 눈금으로 반올림해서 누른 칸이 안 켜질 때가 있다. 누른 자리가 속한 칸으로 바꿔 준다
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var to := _cell_at(event.position.x)
			value = 0.0 if to == 1.0 and value == 1.0 else to
		accept_event()
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		value = _cell_at(event.position.x)
		accept_event()


func _cell_at(x: float) -> float:
	return clampf(ceilf(x / cell_width), min_value, max_value)


func _show_number() -> void:
	%Number.text = str(int(value))
