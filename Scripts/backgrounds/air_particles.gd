@tool
class_name AirParticles
extends Control
## 공중에 떠다니는 작은 입자. 부품 falling_leaves.tscn(단풍잎)·fireflies.tscn(반딧불) 의 루트 (Scenes/backgrounds/parts/).
## 배경 씬에 두면 정한 시간대에만 나타난다. 인스펙터 값은 에디터 2D 화면에서 바로 보인다.
## 설계 docs/superpowers/specs/2026-12-23-air-particles-design.md
##
## 자식: Far(유닛 뒤) / Near(유닛 앞 — z_index). 모양과 움직임은 두 층의 셰이더가 정한다.
## 시각은 같은 배경의 BattleMood 에서 읽는다. BattleMood 가 없으면 늘 보인다.

## 입자의 양 (0 = 없음, 1 = 가장 많음)
@export_range(0.0, 1.0, 0.01) var amount := 0.4:
	set(v):
		amount = v
		_apply()
## 밝은 쪽 색 (단풍잎의 빛 받는 면, 반딧불의 가운데)
@export var color := Color.WHITE:
	set(v):
		color = v
		_apply()
## 어두운 쪽 색 (단풍잎의 그늘, 반딧불 둘레의 빛)
@export var shade_color := Color.GRAY:
	set(v):
		shade_color = v
		_apply()

@export_group("나타나는 시각")
## 나타나기 시작하는 시각 (시, 0~24). 끝 시각보다 크면 자정을 넘긴다
@export_range(0.0, 24.0, 0.1) var start_hour := 0.0:
	set(v):
		start_hour = v
		_apply()
## 다 사라지는 시각 (시, 0~24). 시작 시각과 같으면 하루 종일
@export_range(0.0, 24.0, 0.1) var end_hour := 0.0:
	set(v):
		end_hour = v
		_apply()
## 서서히 늘고 주는 데 걸리는 시간 (시, 0 = 바로)
@export_range(0.0, 6.0, 0.1) var fade_hours := 1.5:
	set(v):
		fade_hours = v
		_apply()

## 마지막으로 반영한 시각 (시각이 바뀔 때만 다시 계산하려고)
var _hour := -1.0


func _ready() -> void:
	resized.connect(_apply)
	_apply()


func _process(_delta: float) -> void:
	var mood := _mood()
	if mood and mood.time_of_day != _hour:
		_apply()


## 지금 시각과 인스펙터 값을 두 층에 넣는다
func _apply() -> void:
	if not is_node_ready() or not is_inside_tree():
		return
	var mood := _mood()
	var strength := 1.0
	if mood:
		_hour = mood.time_of_day
		strength = hour_strength(_hour, start_hour, end_hour, fade_hours)
	var density := amount * strength
	visible = density > 0.0
	for layer: CanvasItem in [$Far, $Near]:
		var m := layer.material as ShaderMaterial
		m.set_shader_parameter(&"grid", Rain.grid_for(size))
		m.set_shader_parameter(&"density", density)
		m.set_shader_parameter(&"light", color)
		m.set_shader_parameter(&"dark", shade_color)


## 같은 배경 씬의 시간대 부품 (없으면 null)
func _mood() -> BattleMood:
	if get_parent() == null:
		return null
	for n in get_parent().get_children():
		if n is BattleMood:
			return n
	return null


## 시각 hour 에 얼마나 보이는지 (0~1). start 부터 fade 시간 동안 늘고, end 앞 fade 시간 동안 준다
static func hour_strength(hour: float, start: float, end: float, fade: float) -> float:
	var span := fposmod(end - start, 24.0)
	if span == 0.0:
		return 1.0
	var t := fposmod(hour - start, 24.0)
	if t >= span:
		return 0.0
	return clampf(minf(t, span - t) / fade, 0.0, 1.0) if fade > 0.0 else 1.0
