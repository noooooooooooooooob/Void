@tool
class_name CloudShadow
extends ColorRect
## 낮에 바닥 위로 지나가는 구름 그림자. 부품 cloud_shadow.tscn 의 루트 (Scenes/backgrounds/parts/).
## 배경 씬에 두면 낮에만 보인다 (비가 와도 보임, 사용자 결정). 유닛보다 앞(z_index)에 그려서 그늘에 든 유닛도 같이 어두워진다.
## 설계 docs/superpowers/specs/2026-12-23-cloud-shadow-design.md
##
## 시각은 같은 배경의 BattleMood, 비는 Rain 에서 읽는다 (없으면 늘 맑은 낮으로 본다).
## 바닥 원근(지평선 줄 등)은 재질의 셰이더 값에서 배경 그림에 맞춘다.
## 임팩트 프레임 동안엔 전투 화면이 숨긴다 (그룹 impact_hidden).

## 그림자 진하기 (0 = 없음, 1 = 새까맣게)
@export_range(0.0, 1.0, 0.01) var amount := 0.48:
	set(v):
		amount = v
		_apply()
## 지나가는 빠르기 (0 = 멈춤)
@export_range(0.0, 0.5, 0.005) var speed := 0.05:
	set(v):
		speed = v
		_apply()
## 그늘이 덮는 넓이 (0 = 구름 없음, 1 = 거의 다 그늘)
@export_range(0.0, 1.0, 0.01) var cover := 0.44:
	set(v):
		cover = v
		_apply()
## 앞마당 그림의 뎁스맵 (밝을수록 가까움, 검정 = 그림 없음). 서 있는 물체가 발밑 바닥과 같은 그늘을 받고, 뒤 하늘·산엔 안 걸리게 한다
@export var depth_map: Texture2D:
	set(v):
		depth_map = v
		_apply()

## 비가 올 때 옅어지는 비율 (0 = 비와 상관없음, 1 = 비가 세면 없어짐). 같은 배경의 Rain 세기에 비례한다
@export_range(0.0, 1.0, 0.01) var rain_cut := 0.0:
	set(v):
		rain_cut = v
		_apply()

@export_group("나타나는 시각")
## 나타나기 시작하는 시각 (시)
@export_range(0.0, 24.0, 0.1) var start_hour := 6.0:
	set(v):
		start_hour = v
		_apply()
## 다 사라지는 시각 (시)
@export_range(0.0, 24.0, 0.1) var end_hour := 18.5:
	set(v):
		end_hour = v
		_apply()
## 서서히 나타나고 사라지는 데 걸리는 시간 (시)
@export_range(0.0, 6.0, 0.1) var fade_hours := 1.5:
	set(v):
		fade_hours = v
		_apply()

## 마지막으로 반영한 시각·비 (바뀔 때만 다시 계산하려고)
var _hour := -1.0
var _rain := 0.0


func _ready() -> void:
	resized.connect(_apply)
	_apply()


func _process(_delta: float) -> void:
	var mood := _sibling(BattleMood) as BattleMood
	if (mood and mood.time_of_day != _hour) or _rain_amount() != _rain:
		_apply()


## 지금 시각·비와 인스펙터 값을 셰이더에 넣는다
func _apply() -> void:
	if not is_node_ready() or not is_inside_tree():
		return
	# 1. 시각: 해가 있을 때만
	var strength := amount
	var mood := _sibling(BattleMood) as BattleMood
	if mood:
		_hour = mood.time_of_day
		strength *= AirParticles.hour_strength(_hour, start_hour, end_hour, fade_hours)
	# 2. 비: 바닥이 다 젖는 세기(Rain.FULL_WET_AT)에서 rain_cut 만큼 다 옅어진다
	_rain = _rain_amount()
	strength *= 1.0 - rain_cut * minf(_rain / Rain.FULL_WET_AT, 1.0)
	# 3. 반영
	visible = strength > 0.0
	var m := material as ShaderMaterial
	m.set_shader_parameter(&"strength", strength)
	m.set_shader_parameter(&"speed", speed)
	m.set_shader_parameter(&"cover", cover)
	m.set_shader_parameter(&"depth_map", depth_map)
	if depth_map:
		m.set_shader_parameter(&"visible_part", visible_part(size, depth_map.get_size()))


## 화면을 꽉 채우게(비율 유지) 그린 그림에서 화면에 보이는 부분의 비율 (가운데 기준, 1 = 다 보임)
static func visible_part(screen: Vector2, art: Vector2) -> Vector2:
	if screen.x <= 0.0 or screen.y <= 0.0:
		return Vector2.ONE
	var s := maxf(screen.x / art.x, screen.y / art.y)
	return screen / (art * s)


## 같은 배경에 내리는 비의 세기 (비 부품이 없으면 0)
func _rain_amount() -> float:
	var rain := _sibling(Rain) as Rain
	return rain.amount if rain else 0.0


## 같은 배경 씬 안의 부품 (없으면 null)
func _sibling(type: Variant) -> Node:
	if get_parent() == null:
		return null
	for n in get_parent().get_children():
		if is_instance_of(n, type):
			return n
	return null
