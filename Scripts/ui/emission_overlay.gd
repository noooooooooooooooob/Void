@tool
class_name EmissionOverlay
extends AnimatedSprite2D
## 발광 겹침 그림 (2026-12-21, 설계 docs/superpowers/specs/2026-12-21-emission-overlay-design.md).
## 유닛 전투 그림(AnimatedSprite2D)의 자식으로 두면, 부모의 동작·프레임·반전·기준점을 그대로 따라가며
## UnitData.battle_emission_frames 의 그림을 조명 무시(UNSHADED)로 그린다 — 어두운 전투에서도 원래 색으로 보인다.
## 위치·크기·modulate·보이기는 자식이라 부모에게서 물려받는다.
## 쓰는 곳: 유닛 박스(unit_token 의 Sprite), 카드 연출(%Actor), 에디터 연출 미리보기(stage_view).
## @tool: 에디터 연출 미리보기(독)에서도 따라가야 해서. 단 에디터에서 편집 중인 씬 안의 노드는 값을 바꾸지 않는다
## (바꾸면 visible·frame 등이 씬 파일에 저장돼 버림).

## 임팩트 프레임 실루엣 셰이더 — 본체에 씌워진 동안은 발광을 숨긴다 (원래 색이 흰 실루엣 위에 뜨지 않게)
const IMPACT_SILHOUETTE := preload("res://Scripts/performances/impact_silhouette.gdshader")

## 발광 세기 (0~1). 자기 그림의 알파로 들어간다
@export_range(0.0, 1.0) var strength: float = 1.0:
	set(v):
		strength = v
		self_modulate.a = v

var _parent: AnimatedSprite2D  # 따라갈 본체 그림


func _ready() -> void:
	self_modulate.a = strength
	_parent = get_parent() as AnimatedSprite2D
	if _parent:
		# 본체가 장·동작을 바꾼 바로 그때 맞춘다 — 그리기 전 맞추기만으로는 같은 프레임의 다음 처리와 순서가 꼬일 수 있다
		_parent.frame_changed.connect(sync)
		_parent.animation_changed.connect(sync)
	sync()


func _enter_tree() -> void:
	# offset·반전·material 은 바뀌어도 신호가 없다. 트윈(넉백)은 노드 _process 뒤에 돌아서
	# _process 로 맞추면 한 프레임 늦는다 → 그리기 바로 전에 맞춘다
	if not RenderingServer.frame_pre_draw.is_connected(sync):
		RenderingServer.frame_pre_draw.connect(sync)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(sync):
		RenderingServer.frame_pre_draw.disconnect(sync)


## 발광 그림 묶음을 넣고 바로 맞춘다. null 이면 숨긴다 (발광 그림이 없는 유닛)
func set_frames(frames: SpriteFrames) -> void:
	sprite_frames = frames
	sync()


## 부모의 지금 동작·장·반전·기준점을 복사한다. 발광 묶음에 그 동작이 없거나(hit 등) 임팩트 실루엣 중이면 숨긴다
func sync() -> void:
	if _in_edited_scene():
		return
	if _parent == null:
		_parent = get_parent() as AnimatedSprite2D
	if _parent == null or sprite_frames == null or not sprite_frames.has_animation(_parent.animation) \
			or _under_impact():
		visible = false
		return
	var n := sprite_frames.get_frame_count(_parent.animation)
	if n == 0:
		visible = false
		return
	visible = true
	if animation != _parent.animation:
		animation = _parent.animation
	# 발광 묶음 장 수가 모자라면 마지막 장 (장 수는 본체와 같게 만드는 게 규약)
	frame = mini(_parent.frame, n - 1)
	frame_progress = _parent.frame_progress
	flip_h = _parent.flip_h
	flip_v = _parent.flip_v
	offset = _parent.offset
	centered = _parent.centered


## 본체에 임팩트 프레임 실루엣이 씌워져 있는지 (battle_screen._start_impact·stage_view._draw_impact)
func _under_impact() -> bool:
	var m := _parent.material as ShaderMaterial
	return m != null and m.shader == IMPACT_SILHOUETTE


## 에디터에서 지금 편집 중인 씬에 속한 노드인지 (그때는 값을 건드리지 않는다)
func _in_edited_scene() -> bool:
	if not Engine.is_editor_hint() or not is_inside_tree():
		return false
	var root := get_tree().edited_scene_root
	return root != null and (root == self or root.is_ancestor_of(self))
