class_name UnitReflection
extends Sprite2D
## 젖은 바닥에 비친 유닛. 부품 Scenes/backgrounds/parts/unit_reflection.tscn 의 루트.
## 바닥 그림자(GroundShadow)처럼 유닛 그림(AnimatedSprite2D)의 **자식**으로 둔다 — 전투 유닛(unit_token.tscn 의 Sprite)과
## 카드 연출의 Actor(연출 큐가 붙임). 원점 = 발밑이라 세로로 뒤집으면 발밑에 붙어 비친다.
##
## 그리기 바로 전에 본체의 지금 장을 복사하므로 공격·피격 동작도 그대로 비친다.
## 배경에 WetFloor 가 있으면 그 마스크(웅덩이·젖은 돌) 안에서, 핏빛 비(BloodRain)가 내렸으면 고인 핏물 안에서도 보인다. 발광(눈빛)은 비치지 않는다.
## 설계 docs/superpowers/specs/2026-12-22-wet-floor-reflection-design.md

## 임팩트 프레임 실루엣 셰이더 — 본체에 씌워진 동안은 숨긴다 (검은 판 위에 반사가 뜨지 않게)
const IMPACT_SILHOUETTE := preload("res://Scripts/performances/impact_silhouette.gdshader")

## 젖은 바닥이 없는 배경에서 핏물에 비친 상이 번지는 폭 (px). WetFloor 가 있으면 그 값을 따른다
const BLOOD_BLUR := 9.0

var _floor: WetFloor  # 찾아 둔 젖은 바닥 (빠지면 다시 찾음)


func _enter_tree() -> void:
	# 트윈(넉백 등)은 노드 _process 뒤에 돌아서, 늦지 않게 그리기 바로 전에 맞춘다 (EmissionOverlay 와 같음)
	if not RenderingServer.frame_pre_draw.is_connected(sync):
		RenderingServer.frame_pre_draw.connect(sync)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(sync):
		RenderingServer.frame_pre_draw.disconnect(sync)


## 본체의 지금 그림과 젖은 바닥의 값을 맞춘다. 젖은 바닥도 핏물도 없거나, 그림이 없거나, 임팩트 프레임 중이면 숨긴다
func sync() -> void:
	var body := get_parent() as AnimatedSprite2D
	if not is_instance_valid(_floor) or not _floor.is_inside_tree():
		_floor = get_tree().get_first_node_in_group(WetFloor.GROUP) as WetFloor
	texture = _frame_of(body)
	var blood := get_tree().get_first_node_in_group(BloodRain.GROUP) as BloodRain
	if blood and not blood.has_pool():
		blood = null
	visible = (_floor != null or blood != null) and texture != null and not _under_impact(body)
	if not visible:
		return
	# 1. 본체 복사
	offset = body.offset
	centered = body.centered
	flip_h = body.flip_h
	flip_v = body.flip_v
	light_mask = body.light_mask
	var h := float(texture.get_height())
	set_instance_shader_parameter(&"top_y", offset.y - h * 0.5 if centered else offset.y)
	# 2. 바닥 값 (재질은 모든 유닛 반사가 같이 쓴다)
	var m := material as ShaderMaterial
	m.set_shader_parameter(&"blood_strength", blood.unit_reflection if blood else 0.0)
	if blood:
		m.set_shader_parameter(&"blood_shape", blood.shape_texture())
		m.set_shader_parameter(&"blood_from", Vector2(BloodRain.SHAPE_FROM))
		m.set_shader_parameter(&"blood_offset", blood.floor_origin() - blood.global_position)
	if _floor == null:
		m.set_shader_parameter(&"puddle_strength", 0.0)
		m.set_shader_parameter(&"stone_strength", 0.0)
		m.set_shader_parameter(&"blur", BLOOD_BLUR)
		return
	var r := _floor.mask_rect()
	m.set_shader_parameter(&"mask", _floor.texture)
	m.set_shader_parameter(&"mask_pos", r.position)
	m.set_shader_parameter(&"mask_size", r.size)
	m.set_shader_parameter(&"blur", _floor.blur * r.size.y / _floor.texture.get_height() if _floor.texture else 0.0)
	m.set_shader_parameter(&"puddle_strength", _floor.unit_puddle_strength)
	m.set_shader_parameter(&"stone_strength", _floor.unit_stone_strength * _floor.current_wetness())


## 본체가 지금 보여 주는 장. 그림이 없으면 null
func _frame_of(body: AnimatedSprite2D) -> Texture2D:
	if body == null or body.sprite_frames == null or not body.sprite_frames.has_animation(body.animation) \
			or body.frame >= body.sprite_frames.get_frame_count(body.animation):
		return null
	return body.sprite_frames.get_frame_texture(body.animation, body.frame)


## 본체에 임팩트 프레임 실루엣이 씌워져 있는지 (battle_screen._start_impact)
func _under_impact(body: AnimatedSprite2D) -> bool:
	var m := body.material as ShaderMaterial
	return m != null and m.shader == IMPACT_SILHOUETTE
