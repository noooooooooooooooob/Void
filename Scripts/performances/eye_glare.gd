@tool
class_name EyeGlare
extends Node2D
## 눈빛 번쩍 이펙트 (2026-12-11, 설계 docs/superpowers/specs/2026-12-11-eye-glare-design.md).
## 둥근 빛(Glow)과 가로 빛줄기(Streak)가 더하기 블렌드로 겹쳐 한 번 번쩍이고 사라진다. 그림 없이 그라데이션 텍스처로만 만든다.
## 쓰는 법은 연기(SmokePuff)와 같다: 연출 씬 루트 아래에 Scenes/performances/eye_glare.tscn 을 놓고 2D 화면에서 눈 자리에 맞춘 뒤,
## AnimationPlayer 에 이 노드를 가리키는 Call Method 트랙을 만들고 puff 키를 찍는다.
## 키가 불리면 이 자리(전역 변환 그대로)에 복제본을 연출 씬 바깥(행위자 앞)에 띄워 재생 — 연출이 끝나도 끝까지 돌고 스스로 지워진다.
## 색·크기는 씬의 Glow·Streak 텍스처(그라데이션)와 scale, 시간은 AnimationPlayer 의 "glare" 키에서 고친다.
## 편집 중인 씬에서는 자리 잡기용으로 보이고, 게임·연출 화면 독에서는 키 시각에만 보인다 (독은 preview_at 으로 그림).

## 씬 AnimationPlayer 의 애니메이션 이름
const ANIM := &"glare"

# 연출 화면 독의 복제본에서는 AnimationPlayer 가 빠지므로 없을 수 있다
@onready var _player: AnimationPlayer = get_node_or_null(^"AnimationPlayer")

var _is_copy := false  # puff 가 만든 재생용 복제본인지 (복제본은 숨기지 않음)


func _ready() -> void:
	if _is_copy:
		return
	# 편집 중인 씬: 자리 잡기용으로 씬에 저장된 모양(가장 밝은 모양) 그대로 보임 — 여기서 값을 바꾸면
	# 놓은 연출 씬을 저장할 때 인스턴스 덮어쓰기로 남으므로 건드리지 않는다. 게임·독: 키 전엔 숨김
	if Engine.is_editor_hint() and _in_edited_scene():
		return
	visible = false


## 타임라인 키: 지금 자리에서 눈빛을 한 번 터뜨린다
func puff() -> void:
	# 연출 씬 루트 (더 깊이 놓아도 루트 바깥에 만든다)
	var perf := get_parent()
	var n := perf
	while n:
		if n is CardPerformance:
			perf = n
			break
		n = n.get_parent()
	var layer := perf.get_parent() if perf else null
	if layer == null:
		return
	var g := duplicate() as EyeGlare
	g._is_copy = true
	layer.add_child(g)
	layer.move_child(g, perf.get_index() + 1)  # 연출(행위자)보다 앞에
	g.global_transform = global_transform
	# play() 는 다음 처리 때 첫 키 값을 넣으므로, 그 전에 저장된 밝은 모양이 한 프레임 보이지 않게 시작 모양을 바로 씌움
	g._pose(g.glare_animation(), 0.0)
	g.visible = true
	g._player.animation_finished.connect(func(_a: StringName) -> void: g.queue_free())
	g._player.play(ANIM)


## 연출 화면 독용: 키에서 elapsed 초 지난 모양으로 보인다. elapsed 가 0 미만이거나 재생 길이 이상이면 숨김.
## anim = 쓸 glare 애니메이션 (독 복제본엔 AnimationPlayer 가 없어 원본 노드의 것을 넘겨받음). null 이면 자기 것
func preview_at(elapsed: float, anim: Animation = null) -> void:
	if anim == null:
		anim = glare_animation()
	var shown := anim != null and elapsed >= 0.0 and elapsed < anim.length
	visible = shown
	if shown:
		_pose(anim, elapsed)


## 한 번 재생 길이 (초). 애니메이션이 없으면 0
func length() -> float:
	var a := glare_animation()
	return a.length if a else 0.0


## 이 노드의 glare 애니메이션 (AnimationPlayer 가 없으면 null)
func glare_animation() -> Animation:
	var p: AnimationPlayer = _player if is_node_ready() else get_node_or_null(^"AnimationPlayer")
	return p.get_animation(ANIM) if p and p.has_animation(ANIM) else null


## anim 의 값 트랙들을 t 초 시점 값으로 직접 적용한다 (AnimationPlayer 없이도 같은 모양)
func _pose(anim: Animation, t: float) -> void:
	for i in anim.get_track_count():
		if anim.track_get_type(i) != Animation.TYPE_VALUE:
			continue
		var path := anim.track_get_path(i)
		var node := get_node_or_null(NodePath(path.get_concatenated_names()))
		if node:
			node.set_indexed(NodePath(path.get_concatenated_subnames()), anim.value_track_interpolate(i, t))


## 에디터에서 지금 편집 중인 씬 안의 노드인지 (연출 화면 독의 복제본은 아님)
func _in_edited_scene() -> bool:
	var root := get_tree().edited_scene_root
	return root != null and (root == self or root.is_ancestor_of(self))
