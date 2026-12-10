@tool
class_name SmokePuff
extends AnimatedSprite2D
## 연출 씬에 직접 놓는 연기 한 번 (2026-12-09, Art/vfx/smoke.png).
## 쓰는 법: 연출 씬 루트 아래에 Scenes/performances/smoke_puff.tscn 을 끌어다 놓고 2D 화면에서 자리를 잡는다
## (원점 = 연기 바닥 가운데, 발밑에 맞춤). 좌우반전은 인스펙터 Flip H.
## 크기: 노드 scale 을 그 씬의 Actor scale 과 같게 두면 캐릭터와 같은 픽셀 크기 (홍연 1.4). 에디터에 보이는 크기 = 게임 크기.
## 연기를 띄울 시각에는 AnimationPlayer 에 이 노드를 가리키는 Call Method 트랙을 만들고 puff 키를 찍는다. 한 노드에 키를 여러 번 찍어도 된다.
## 위치는 다른 이펙트처럼 Home·Target 기준으로 실제 칸 자리에 맞춰진다 (루트 직계 자식일 때 — CardPerformance 규약).
## 편집 중인 씬에서는 자리 잡기용으로 보이고(보일 장은 인스펙터 Frame), 게임·연출 화면 독에서는 키 시각에만 보인다.
## 키가 불리면 이 자리에 복제본을 연출 씬 바깥(연출 씬의 부모 층, 행위자 앞)에 만들어 재생한다 —
## 연출이 끝나 지워져도 연기는 끝까지 재생되고 스스로 사라진다.

## 타임라인 Call Method 키 이름 (연출 화면 독이 이 이름의 키를 찾는다)
const METHOD := &"puff"

## 이동 거리가 이보다 짧으면 puff 키가 불려도 재생하지 않는다 (연출 좌표 px, 0 = 항상 재생).
## 거리 = 실제 행위자 자리 → 기준 대상 자리 (CardPerformance.stage_distance). 순간이동 충격파처럼 멀리 갈 때만 보일 이펙트에 쓴다.
## 참고 (홍연 1.4배 연출 기준, 시험 전투): 붙은 적 168~208, 적 둘째 열 330~400
@export var min_travel := 0.0

var _is_copy := false  # puff 가 만든 재생용 복제본인지 (복제본은 숨기지 않음)


func _ready() -> void:
	if _is_copy:
		return
	# 편집 중인 씬: 자리 잡기용으로 그대로 보임. 게임·독 복제본: 키 전엔 숨김
	if Engine.is_editor_hint() and _in_edited_scene():
		return
	visible = false


## 타임라인 키: 지금 자리(전역 변환·반전 그대로)에서 연기를 한 번 재생한다
func puff() -> void:
	# 연출 씬 루트 (Actor 아래 등 더 깊이 놓아도 루트 바깥에 만든다)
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
	# 가까이 가는 연출이면 건너뜀 (min_travel 0 = 항상)
	if min_travel > 0.0 and perf is CardPerformance and (perf as CardPerformance).stage_distance() < min_travel:
		return
	var g := duplicate() as SmokePuff
	g._is_copy = true
	layer.add_child(g)
	layer.move_child(g, perf.get_index() + 1)  # 연출(행위자)보다 앞에
	g.global_transform = global_transform
	g.visible = true
	g.frame = 0
	g.animation_finished.connect(g.queue_free)
	g.play()


## 에디터에서 지금 편집 중인 씬 안의 노드인지 (연출 화면 독의 복제본은 아님)
func _in_edited_scene() -> bool:
	var root := get_tree().edited_scene_root
	return root != null and (root == self or root.is_ancestor_of(self))
