@tool
class_name BloodBurst
extends Node2D
## 피 튀기기 파티클 (2026-12-27). 자식 CPUParticles2D 들을 한 번씩 뿜고, 다 끝나면 스스로 지워진다. 덧난 상처 연출에서 쓴다.
## 쓰는 법은 연기(SmokePuff)·눈빛(EyeGlare)과 같다: 연출 씬 루트 아래에 Scenes/performances/blood_burst.tscn 을 놓고 자리를 잡은 뒤,
## AnimationPlayer 에 이 노드를 가리키는 Call Method 트랙을 만들고 puff 키를 찍는다.
## 키가 불리면 이 자리(전역 변환 그대로)에 복제본을 연출 씬 바깥(행위자 앞)에 띄운다 — 연출이 끝나도 끝까지 튄다.
## 피의 양·속도·방향·퍼짐·중력·색은 씬의 Jets(길게 뿜는 줄기)·Drops(사방으로 튀는 방울) 인스펙터에서 고친다.
## 반짝임(Scenes/performances/glint_burst.tscn = 빛무리 Halo + 십자별 Stars)도 이 스크립트를 쓴다.
## 무작위라 매번 다르게 튄다. 그래서 연출 화면 독에서는 ▶ 로 키를 지날 때만 보이고 막대를 끌 때는 안 보인다.

var _left := 0  # 복제본에서 아직 안 끝난 파티클 수. 0 이 되면 지워짐


## 타임라인 키: 지금 자리에서 피를 한 번 뿜는다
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
	var g := duplicate() as BloodBurst
	layer.add_child(g)
	layer.move_child(g, perf.get_index() + 1)  # 연출(행위자)보다 앞에
	g.global_transform = global_transform
	g._burst()


## 자식 파티클을 모두 처음부터 한 번 뿜고, 마지막 것이 끝나면 지운다
func _burst() -> void:
	for c in get_children():
		var p := c as CPUParticles2D
		if p == null:
			continue
		_left += 1
		p.finished.connect(_one_done)
		p.restart()


func _one_done() -> void:
	_left -= 1
	if _left <= 0:
		queue_free()
