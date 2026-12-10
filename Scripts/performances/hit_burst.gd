@tool
class_name HitBurst
extends Node2D
## 피격 불똥 (2026-12-09): 맞은 자리에서 얇은 흰 충격파 고리(Ring)가 빠르게 퍼져 사라지고,
## 대상 뒤쪽(공격 방향)으로 흰 불똥(Sparks)이 한 번 튄다. 둘 다 끝나면 스스로 지워진다.
## 고리 크기·시간은 씬 AnimationPlayer 의 "ring" 애니메이션 키(Ring:scale·Ring:modulate), 모양은 Ring 의 원형 그라데이션 텍스처에서 고친다.
## 공통 피격 이펙트(BattleScreen.hit_effect)로 쓴다 — 전투 화면이 대상 캐릭터 그림 가운데에 띄우고 set_direction 으로 방향을 준다.
## 불똥 수·속도·퍼짐·멈춤(damping)·색은 씬의 Sparks(CPUParticles2D) 인스펙터에서 고친다. Sparks 는 (0, 0) 에 둔다 (자리는 전투 화면이 정함).
## Sparks 의 direction 은 방향을 못 받았을 때(행위자 = 대상 등) 쓰는 기본 방향.
## 에디터에서 이 씬을 열어 편집할 때는 터지지 않는다 (연출 화면 독의 미리보기에서는 터진다).

## 고리 애니메이션 이름 (씬 AnimationPlayer)
const RING_ANIM := &"ring"

@onready var _sparks: CPUParticles2D = $Sparks
@onready var _player: AnimationPlayer = $AnimationPlayer

var _dir := Vector2.ZERO  # 받은 공격 방향 (길이 1). 0 이면 씬의 기본 방향
var _left := 2  # 아직 안 끝난 것 수 (불똥·고리). 0 이 되면 지워짐


func _ready() -> void:
	if Engine.is_editor_hint() and _in_edited_scene():
		return
	_apply_direction()
	# 불똥과 고리가 둘 다 끝나면 지운다
	_sparks.finished.connect(_one_done)
	_player.animation_finished.connect(func(_a: StringName) -> void: _one_done())
	_sparks.restart()
	_player.play(RING_ANIM)


func _one_done() -> void:
	_left -= 1
	if _left <= 0:
		queue_free()


## 불똥이 튈 방향 (화면 기준, 행위자 → 대상). 띄우기 전이든 뒤든 불러도 된다. 0 이면 씬의 기본 방향 그대로
func set_direction(dir: Vector2) -> void:
	_dir = dir.normalized() if dir.length() > 0.001 else Vector2.ZERO
	if is_node_ready():
		_apply_direction()


func _apply_direction() -> void:
	if _dir != Vector2.ZERO:
		_sparks.direction = _dir


## 에디터에서 지금 편집 중인 씬 안의 노드인지 (연출 화면 독의 미리보기는 아님)
func _in_edited_scene() -> bool:
	var root := get_tree().edited_scene_root
	return root != null and (root == self or root.is_ancestor_of(self))

