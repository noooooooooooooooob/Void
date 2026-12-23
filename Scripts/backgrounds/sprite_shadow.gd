@tool
class_name SpriteShadow
extends Sprite2D
## 그림의 지금 모양을 복사해 바닥에 눕히는 그림자의 공통 부분. 직접 쓰지 않고
## GroundShadow(해·달)와 LanternShadow(석등)가 이어받는다. 그림자를 드리울 그림의 **자식**으로 둔다.


## 부모 그림의 지금 텍스처·오프셋·뒤집기를 복사한다. AnimatedSprite2D 는 지금 동작·칸, Sprite2D 는 텍스처·영역·칸.
## 그림이 없으면(sprite_frames 없음·동작 없음) texture = null
func sync_from_target() -> void:
	var p := get_parent()
	if p is AnimatedSprite2D:
		var a := p as AnimatedSprite2D
		var f := a.sprite_frames
		texture = f.get_frame_texture(a.animation, a.frame) if f and f.has_animation(a.animation) \
				and a.frame < f.get_frame_count(a.animation) else null
		region_enabled = false
		hframes = 1
		vframes = 1
		_copy_common(a.offset, a.centered, a.flip_h, a.flip_v)
	elif p is Sprite2D:
		var s := p as Sprite2D
		texture = s.texture
		region_enabled = s.region_enabled
		region_rect = s.region_rect
		hframes = s.hframes
		vframes = s.vframes
		frame = s.frame
		_copy_common(s.offset, s.centered, s.flip_h, s.flip_v)


func _copy_common(off: Vector2, c: bool, fh: bool, fv: bool) -> void:
	offset = off
	centered = c
	flip_h = fh
	flip_v = fv


## 셰이더 인스턴스 값: 색·끝 흐림, 발밑·그림 맨 위 y (끝 흐림 기준)
func _set_look(color: Color, fade: float) -> void:
	set_instance_shader_parameter(&"shadow_color", color)
	set_instance_shader_parameter(&"fade", fade)
	set_instance_shader_parameter(&"foot_y", 0.0)
	set_instance_shader_parameter(&"top_y", _top_y())


## 그림 맨 위의 대상 기준 y (눕히기 전). 칸·영역을 쓰면 한 칸 높이로
func _top_y() -> float:
	if texture == null:
		return -1.0
	var h := float(texture.get_height()) / maxf(vframes, 1)
	if region_enabled:
		h = region_rect.size.y
	return offset.y - h * 0.5 if centered else offset.y
