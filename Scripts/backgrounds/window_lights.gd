@tool
class_name WindowLights
extends TextureRect
## 먼 누각의 창문 불빛. 산 신사 배경에서 먼 산(Peaks) 바로 다음, 구름보다 앞 순서에 둔다 (구름이 지나가면 가려지게).
## 해가 지면 창문이 하나씩 켜지고 새벽에 하나씩 꺼진다. 시각은 같은 배경의 BattleMood 에서 읽는다.
## 그림은 창문 지도(2_peaks_windows.png), 재질은 window_lights.gdshader.
## 설계 docs/superpowers/specs/2026-12-25-shrine-night-windows-and-ambience-design.md

## 불빛 세기 (0 = 없음). 창문과 번지는 빛에 같이 걸린다
@export_range(0.0, 1.0, 0.01) var strength := 0.9
## 창문 둘레로 등불처럼 번지는 빛의 세기 (0 = 안 번짐). 0.8 = 사용자 결정
@export_range(0.0, 2.0, 0.01) var glow := 0.8
## 비가 셀 때 불빛이 흐려지는 비율 (0 = 비와 상관없음, 1 = 안 보임)
@export_range(0.0, 1.0, 0.01) var rain_cut := 0.5
@export_group("켜지는 시각")
## 첫 창문이 켜지는 시각 (시, 0~24)
@export_range(0.0, 24.0, 0.1) var start_hour := 17.5
## 마지막 창문이 꺼지는 시각 (시, 0~24)
@export_range(0.0, 24.0, 0.1) var end_hour := 6.0
## 첫 창문부터 마지막 창문까지 켜지는(꺼지는) 데 걸리는 시간 (시)
@export_range(0.0, 6.0, 0.1) var fade_hours := 3.0


func _ready() -> void:
	refresh()


func _process(_delta: float) -> void:
	refresh()


## 지금 시각과 비를 재질에 넣는다. 켜진 창문이 없으면 그리지 않는다
func refresh() -> void:
	var hour := 0.0
	var rain := 0.0
	for n in get_parent().get_children():
		if n is BattleMood:
			hour = n.time_of_day
		elif n is Rain:
			rain = n.amount
	var progress := AirParticles.hour_strength(hour, start_hour, end_hour, fade_hours)
	# 숨겨도 _process 는 돌아서, 시각이 되면 다시 켜진다
	visible = progress > 0.0
	var m := material as ShaderMaterial
	if m and visible:
		m.set_shader_parameter(&"progress", progress)
		m.set_shader_parameter(&"glow", glow)
		m.set_shader_parameter(&"strength", strength * (1.0 - rain_cut * minf(rain / Rain.FULL_WET_AT, 1.0)))
