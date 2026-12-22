@tool
class_name WetFloor
extends TextureRect
## 젖은 바닥. 부품 Scenes/backgrounds/parts/wet_floor.tscn 의 루트. 그룹 wet_floor.
## 배경 씬에서 **바닥 그림 바로 다음 순서**에 두고 texture 에 바닥 마스크를 넣는다 (바닥 그림과 같은 크기·앵커·늘이기).
## 그때까지 그려진 배경을 실시간으로 뒤집어 비추므로 시간대 색·석등 빛·해·달이 그대로 비친다.
## 격자·유닛은 나중에 그려져서 안 섞이고, 유닛 반사는 UnitReflection 이 이 노드의 값을 읽어 따로 그린다.
##
## 웅덩이는 늘 비치고, 돌바닥은 wetness(젖음)만큼만 비친다 (2026-12-22 사용자 결정: 평소엔 살짝, 비가 오면 진하게 — 산 신사 평소 0.35).
## 마스크: R = 웅덩이, G = 비치는 돌, B = 뒤집는 기준선 y. 만드는 법은 Art_src/backgrounds/mountain_shrine/make_wet_mask.py
## 설계 docs/superpowers/specs/2026-12-22-wet-floor-reflection-design.md

## UnitReflection 이 젖은 바닥을 찾는 그룹
const GROUP := &"wet_floor"

## 돌바닥이 젖은 정도 (0 = 마름, 웅덩이만 비침 / 1 = 흠뻑 젖음). 비가 오면 여기서 1 까지 더 젖는다
@export_range(0.0, 1.0, 0.01) var wetness := 0.0:
	set(v):
		wetness = v
		_apply()

## 비가 적신 정도 (0 = 비 없음 ~ 1). Rain 이 넣는다. 저장되는 wetness 는 그대로 두고 그 위에 더한다
var rain := 0.0:
	set(v):
		rain = v
		_apply()

## 비친 상이 번지는 폭 (그림 픽셀, 세로 기준. 0 = 거울처럼 또렷, 3 = 조금 번짐, 6 = 색만 남음). 배경과 유닛 반사에 같이 걸린다
@export_range(0.0, 8.0, 0.1) var blur := 0.0:
	set(v):
		blur = v
		_apply()

@export_group("배경 반사")
## 웅덩이에 배경이 비치는 세기 (0 = 끔)
@export_range(0.0, 1.0, 0.01) var puddle_strength := 0.8:
	set(v):
		puddle_strength = v
		_apply()
## 돌바닥에 배경이 비치는 세기 (젖음 1 일 때)
@export_range(0.0, 1.0, 0.01) var stone_strength := 0.18:
	set(v):
		stone_strength = v
		_apply()
## 젖은 돌이 어두워지는 정도 (젖음 1 일 때)
@export_range(0.0, 1.0, 0.01) var stone_darken := 0.18:
	set(v):
		stone_darken = v
		_apply()

@export_group("유닛 반사")
## 웅덩이에 유닛이 비치는 세기 (0 = 끔)
@export_range(0.0, 1.0, 0.01) var unit_puddle_strength := 0.6
## 돌바닥에 유닛이 비치는 세기 (젖음 1 일 때)
@export_range(0.0, 1.0, 0.01) var unit_stone_strength := 0.25


func _ready() -> void:
	_apply()


## 셰이더에 값을 넣는다. 돌 쪽 값에는 젖음을 곱한다
func _apply() -> void:
	var m := material as ShaderMaterial
	if m == null:
		return
	m.set_shader_parameter(&"mask", texture)
	m.set_shader_parameter(&"blur", blur)
	m.set_shader_parameter(&"puddle_strength", puddle_strength)
	m.set_shader_parameter(&"stone_strength", stone_strength * current_wetness())
	m.set_shader_parameter(&"stone_darken", stone_darken * current_wetness())


## 지금 실제 젖음 (평소 젖음 + 비)
func current_wetness() -> float:
	return lerpf(wetness, 1.0, rain)


## 마스크 전체가 놓인 전역 자리 (화면 비율 때문에 잘린 부분 포함). 전투 화면의 줌·이동을 따라간다
func mask_rect() -> Rect2:
	if texture == null:
		return get_global_rect()
	return get_global_transform() * cover_rect(size, texture.get_size())


## '비율 유지하며 덮기'(STRETCH_KEEP_ASPECT_COVERED)로 그린 그림 전체의 자리 (노드 기준).
## area = 노드 크기, tex = 그림 크기
static func cover_rect(area: Vector2, tex: Vector2) -> Rect2:
	var s := maxf(area.x / tex.x, area.y / tex.y)
	return Rect2((area - tex * s) * 0.5, tex * s)
