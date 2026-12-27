@tool
class_name ClawMark
extends AnimatedSprite2D
## 맞은 자리에 남아 쌓이는 발톱 자국 (2026-12-28, 본능의 발톱 연타 연출).
## 쓰는 법: 연출 씬 루트 아래에 Scenes/performances/claw_mark.tscn 을 놓고 대상 몸에 자리를 잡는다 (반대 손은 Flip H).
## AnimationPlayer 의 Call Method 트랙에서 타격마다 puff 키, 마무리 타격에 burst 키를 찍는다.
## puff 는 자국을 하나 더 남기고(조금씩 어긋나게), burst 는 이 노드가 남긴 자국을 한꺼번에 터뜨린다.
## 동작 2개: mark = 긋고 나서 마지막 장으로 남아 있음 / burst = 터지며 사라짐.
## 자국은 연출 씬 바깥(행위자 앞)에 만들어 연출이 끝나도 끝까지 터진다.
## 편집 중인 씬에서는 자리 잡기용으로 보이고, 게임에서는 키 시각에만 보인다.

## 자국이 쌓일 때마다 어긋나는 자리 (연출 좌표 px, 순서대로 돌려 씀)
@export var offsets: Array[Vector2] = [Vector2.ZERO, Vector2(-26, 36), Vector2(24, -34)]

var _is_copy := false              # puff 가 남긴 자국인지
var _marks: Array[ClawMark] = []   # 이 노드가 남겨 두고 아직 안 터뜨린 자국들


func _ready() -> void:
	if _is_copy:
		return
	# 편집 중인 씬: 자리 잡기용으로 보임. 게임: 원본은 늘 숨김
	if Engine.is_editor_hint() and get_tree().edited_scene_root and get_tree().edited_scene_root.is_ancestor_of(self):
		return
	visible = false


## 타임라인 키: 자국을 하나 더 남긴다
func puff() -> void:
	var perf := get_parent()
	var layer := perf.get_parent() if perf else null
	if layer == null:
		return
	var g := duplicate() as ClawMark
	g._is_copy = true
	layer.add_child(g)
	layer.move_child(g, perf.get_index() + 1)  # 연출(행위자)보다 앞에
	g.global_transform = global_transform
	if not offsets.is_empty():
		g.position += offsets[_marks.size() % offsets.size()] * perf.scale
	g.visible = true
	g.play(&"mark")
	_marks.append(g)


## 타임라인 키: 남긴 자국을 한꺼번에 터뜨린다 (자국이 없으면 아무 일 없음)
func burst() -> void:
	for g in _marks:
		if is_instance_valid(g):
			g.animation_finished.connect(g.queue_free)
			g.play(&"burst")
	_marks.clear()


# 마무리 전에 연출이 지워지면(전투를 떠남 등) 남은 자국도 같이 지운다
func _exit_tree() -> void:
	for g in _marks:
		if is_instance_valid(g):
			g.queue_free()
	_marks.clear()
