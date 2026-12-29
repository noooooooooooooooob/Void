class_name TargetOutline
extends Node2D
## 조준 강조 아웃라인 (2026-12-29, 설계 docs/superpowers/specs/2026-12-29-aim-focus-design.md).
## 유닛 전투 그림(AnimatedSprite2D)의 자식으로 두면, 부모의 지금 장을 네 방향으로 조금씩 밀어 단색으로 부모 뒤에 그린다.
## 부모의 재질은 건드리지 않는다 (임팩트 프레임이 재질을 갈아 끼우므로). 쓰는 곳: 유닛 박스(unit_token.tscn).

## 선 굵기 (1920×1080 기준 px). 3 = 배경 픽셀 한 칸. 그림 배율이 유닛마다 달라도 화면에서는 같은 굵기다
@export var width_px := 3.0

## 지금 선 색
var color := Color.TRANSPARENT


func _ready() -> void:
	hide_outline()


## 이 색으로 선을 보인다. 완전히 투명한 색이면 숨긴다
func show_color(c: Color) -> void:
	color = c
	visible = c.a > 0.0
	set_process(visible)
	set_instance_shader_parameter(&"color", c)
	queue_redraw()


func hide_outline() -> void:
	show_color(Color.TRANSPARENT)


## 화면에서 width_px 이 되는 그림 픽셀 수
func offset_px() -> float:
	var k := absf(get_global_transform().get_scale().x)
	return width_px / k if k > 0.0 else 0.0


## 그릴 복제본들의 자리 (부모 그림 기준). 그림이 없으면 빈 목록
func copies() -> PackedVector2Array:
	if _texture() == null:
		return PackedVector2Array()
	var d := offset_px()
	return PackedVector2Array([Vector2(-d, 0), Vector2(d, 0), Vector2(0, -d), Vector2(0, d)])


# 부모 그림의 장·크기가 언제든 바뀌므로 보이는 동안은 매 프레임 다시 그린다
func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var tex := _texture()
	if tex == null:
		return
	var s := get_parent() as AnimatedSprite2D
	var half := tex.get_size() * 0.5
	var mid := s.offset + (Vector2.ZERO if s.centered else half)
	var flip := Vector2(-1.0 if s.flip_h else 1.0, -1.0 if s.flip_v else 1.0)
	for at in copies():
		draw_set_transform(mid + at, 0.0, flip)
		draw_texture(tex, -half)


# 부모가 지금 보여 주는 장
func _texture() -> Texture2D:
	var s := get_parent() as AnimatedSprite2D
	if s == null or s.sprite_frames == null or not s.sprite_frames.has_animation(s.animation) \
			or s.sprite_frames.get_frame_count(s.animation) == 0:
		return null
	return s.sprite_frames.get_frame_texture(s.animation, s.frame)
