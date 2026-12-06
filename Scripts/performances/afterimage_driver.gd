@tool
class_name AfterimageDriver
extends Node
## 순간 이동 잔상: 부모 그림(연출 씬의 Actor 등)이 한 프레임에 크게 움직이면 출발 자리 ~ 도착 자리 사이에
## 이동 직전 모습의 반투명 잔상을 몇 개 남기고 서서히 사라지게 한다 (설계 docs/superpowers/specs/2026-12-07-afterimage-design.md).
## 쓰는 법: 연출 씬의 Actor 아래에 Scenes/performances/afterimage.tscn 을 끌어다 놓는다 (번짐 smear.tscn 과 같이 써도 됨).
## 잔상은 연출 씬 바깥(연출 씬의 부모 층)에, 행위자보다 뒤에 둔다 — 연출 씬 루트 직계 자식이면 자리 맞추기가 다시 옮기므로.
## 연출이 끝나 지워져도 잔상은 스스로 사라진다.
## 에디터에서는 연출 화면 탭의 복제본에서만 돈다 — 편집 중인 씬에서 돌면 잔상 노드가 씬에 들어가므로 거기선 쉰다 (번짐과 같음).

## 한 프레임에 화면에서 이만큼(px) 이상 움직이면 순간 이동으로 보고 잔상을 남긴다
@export var min_move := 60.0
## 한 번에 남기는 잔상 수 (출발 자리부터 도착 쪽으로 고르게)
@export_range(1, 10) var count := 3
## 출발 자리 잔상의 불투명도 (0~1). 도착 쪽으로 갈수록 옅어진다
@export_range(0.0, 1.0, 0.01) var start_alpha := 0.5
## 잔상이 0 으로 사라지는 시간 (초)
@export var fade_time := 0.3

@onready var _template: Sprite2D = $Ghost  # 잔상 틀 (숨김) — 복제해서 씀

var _sprite: Node2D
var _last_xform: Transform2D  # 지난 프레임의 그림 전역 변환 (출발 자리)
var _last_tex: Texture2D  # 지난 프레임에 보이던 그림 (출발 자세)
var _fresh := true  # 첫 프레임: 연출 시작 때 자리 맞추기로 생기는 이동은 무시


func _ready() -> void:
	if Engine.is_editor_hint() and _in_edited_scene():
		set_process(false)
		return
	_sprite = get_parent() as Node2D


func _process(delta: float) -> void:
	step(delta)


## 한 프레임 진행: 크게 움직였으면 잔상을 남기고, 이번 자리·그림을 기억한다. _process 가 부르고, 테스트는 직접 부른다.
func step(_delta: float) -> void:
	if _sprite == null:
		return
	var now := _sprite.global_transform
	# 1. 이동 거리 (화면 px). 첫 프레임은 자리 맞추기라 버린다
	if not _fresh and (now.origin - _last_xform.origin).length() >= min_move:
		_spawn(_last_xform, now)
	_fresh = false
	# 2. 다음 프레임의 출발 자리·자세로 기억
	_last_xform = now
	_last_tex = _current_texture()


## 출발 변환 from ~ 도착 변환 to 사이에 count 개 잔상 (출발 쪽이 진하고, 도착 자리엔 안 남김)
func _spawn(from: Transform2D, to: Transform2D) -> void:
	var perf := _sprite.get_parent()
	var layer := perf.get_parent() if perf else null
	if layer == null or _last_tex == null:
		return
	for i in count:
		var t := float(i) / count
		var g := _template.duplicate() as Sprite2D
		g.texture = _last_tex
		_copy_look(g)
		layer.add_child(g)
		layer.move_child(g, perf.get_index())  # 연출(행위자)보다 뒤에
		g.global_transform = Transform2D(from.get_rotation(), from.get_scale(), from.get_skew(), from.origin.lerp(to.origin, t))
		g.modulate.a = start_alpha * (1.0 - t)
		g.visible = true
		var tw := g.create_tween()
		tw.tween_property(g, ^"modulate:a", 0.0, fade_time)
		tw.tween_callback(g.queue_free)


## 그림의 모양 설정(반전·오프셋·필터·색)을 잔상에 옮긴다
func _copy_look(g: Sprite2D) -> void:
	g.texture_filter = _sprite.texture_filter
	g.modulate = _sprite.modulate
	if _sprite is AnimatedSprite2D or _sprite is Sprite2D:
		g.flip_h = _sprite.flip_h
		g.flip_v = _sprite.flip_v
		g.offset = _sprite.offset
		g.centered = _sprite.centered


## 지금 보이는 그림 텍스처 (AnimatedSprite2D 면 지금 장, Sprite2D 면 그 텍스처)
func _current_texture() -> Texture2D:
	var s := _sprite as AnimatedSprite2D
	if s:
		if s.sprite_frames and s.sprite_frames.has_animation(s.animation) \
				and s.frame < s.sprite_frames.get_frame_count(s.animation):
			return s.sprite_frames.get_frame_texture(s.animation, s.frame)
		return null
	var sp := _sprite as Sprite2D
	return sp.texture if sp else null


## 에디터에서 지금 편집 중인 씬 안의 노드인지 (연출 화면 탭의 복제본은 아님)
func _in_edited_scene() -> bool:
	var root := get_tree().edited_scene_root
	return root != null and (root == self or root.is_ancestor_of(self))
