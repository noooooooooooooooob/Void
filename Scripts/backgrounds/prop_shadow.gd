@tool
class_name PropShadow
extends ColorRect
## 배경 그림에 그려진 물체(나무·토리이·석등·울타리)가 바닥에 드리우는 그림자. 나무·토리이 그늘은 석등 몸통에도 걸린다. 부품 prop_shadow.tscn 의 루트.
## 바닥 그림(예: Terrace)의 **자식**으로 둔다. 방향·색·끝 흐림은 유닛 그림자(GroundShadow)와 같은 BattleMood 값이라
## 해·달을 따라 같이 움직이고 비가 오면 같이 옅어진다. 같은 부모 아래의 ClothSway 는 흔들리는 그대로 그림자가 진다.
## 설계 docs/superpowers/specs/2026-12-23-cloth-and-prop-shadow-design.md

## 그림자를 드리울 수 있는 천 칸의 최대 개수 (셰이더 배열 크기)
const MAX_CLOTHS := 20

## 진하기 (유닛 그림자 대비 배율, 0 = 없음)
@export_range(0.0, 2.0, 0.05) var amount := 1.0
## 길이 (유닛 그림자 대비 배율). 1 이면 너무 납작해 거의 안 보인다
@export_range(0.5, 5.0, 0.1) var length_scale := 2.6
## 석등 몸통에 걸리는 나무·토리이 그늘의 진하기 (바닥 그림자 대비, 0 = 석등엔 안 걸림 → 석등만 떠 보인다)
@export_range(0.0, 1.0, 0.05) var lantern_shade := 1.0
## 물체 모양 그림: R 나무, G 토리이, B 석등, 노랑(R+G) 울타리, 흰색 = 바닥
@export var casters: Texture2D
## 천만 있는 그림 (없으면 천 그림자 없음)
@export var cloth_art: Texture2D
## 그림자를 드리우는 천들 (ClothSway, 칸을 모두 합쳐 최대 20개)
@export var cloths: Array[NodePath] = []

@export_group("발밑 자리 (그림 픽셀)")
## 나무가 바닥에 닿는 자리
@export var tree_foot := Vector2(85, 190)
## 토리이(받침 돌 포함)가 바닥에 닿는 자리
@export var torii_foot := Vector2(530, 192)
## 왼쪽 석등이 바닥에 닿는 자리
@export var lantern_left_foot := Vector2(47, 198)
## 오른쪽 석등이 바닥에 닿는 자리
@export var lantern_right_foot := Vector2(600, 198)
## 울타리가 바닥에 닿는 자리 (y = 울타리 밑줄, x = 울타리 가운데)
@export var fence_foot := Vector2(290, 189)

var _mood: BattleMood  # 값을 읽는 무드 (찾아 둔 것, 빠지면 다시 찾음)


func _process(_delta: float) -> void:
	update()


## 지금 해·달과 무드 값으로 셰이더를 맞춘다
func update() -> void:
	var m := material as ShaderMaterial
	if m == null or casters == null:
		return
	# 1. 무드 (없으면 그림자도 없음)
	if not is_instance_valid(_mood) or not _mood.is_inside_tree():
		_mood = get_tree().get_first_node_in_group(BattleMood.GROUP) as BattleMood
	if _mood == null:
		m.set_shader_parameter(&"shadow_color", Color.TRANSPARENT)
		return
	# 2. 유닛 그림자와 같은 규칙: 해·달 반대쪽, 궤도 끝에서는 짧게
	var body := _mood.sky_body()
	var length := _mood.shadow_no_sun_length
	if body:
		length = lerpf(length, _mood.shadow_length, _mood.sky_factor())
		m.set_shader_parameter(&"sun", to_art(body.global_position))
	m.set_shader_parameter(&"has_sun", body != null)
	m.set_shader_parameter(&"shadow_length", length * length_scale)
	m.set_shader_parameter(&"tilt", _mood.shadow_tilt)
	m.set_shader_parameter(&"fade", _mood.shadow_fade)
	var c := _mood.current_shadow_color()
	m.set_shader_parameter(&"shadow_color", Color(c, clampf(c.a * amount, 0.0, 1.0)))
	m.set_shader_parameter(&"lantern_shade", lantern_shade)
	# 3. 물체 자리와 천
	m.set_shader_parameter(&"casters", casters)
	m.set_shader_parameter(&"cloth_art", cloth_art)
	m.set_shader_parameter(&"tree_foot", tree_foot)
	m.set_shader_parameter(&"torii_foot", torii_foot)
	m.set_shader_parameter(&"lantern_left_foot", lantern_left_foot)
	m.set_shader_parameter(&"lantern_right_foot", lantern_right_foot)
	m.set_shader_parameter(&"fence_foot", fence_foot)
	_send_cloths(m)


## 전역 자리 → 그림 픽셀. 바닥 그림은 화면을 덮게(비율 유지) 그려져 일부가 잘려 있다
func to_art(at: Vector2) -> Vector2:
	var art := casters.get_size()
	var drawn := WetFloor.cover_rect(size, art)
	return (get_global_transform().affine_inverse() * at - drawn.position) / drawn.size * art


func _send_cloths(m: ShaderMaterial) -> void:
	var rects: Array[Vector4] = []
	var motions: Array[Vector4] = []
	var winds := PackedFloat32Array()
	for p in cloths:
		var c := get_node_or_null(p) as ClothSway
		if c and c.visible and cloth_art:
			rects.append_array(c.rect_vectors())
			motions.append_array(c.motions())
			winds.append_array(c.winds())
	m.set_shader_parameter(&"cloth_count", mini(rects.size(), MAX_CLOTHS))
	rects.resize(MAX_CLOTHS)
	motions.resize(MAX_CLOTHS)
	winds.resize(MAX_CLOTHS)
	m.set_shader_parameter(&"cloth_rects", rects)
	m.set_shader_parameter(&"cloth_motions", motions)
	m.set_shader_parameter(&"cloth_winds", winds)
