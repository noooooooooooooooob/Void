class_name PerformanceQueue
extends Node
## 연출 대기열. battle_screen.tscn 의 PerformanceQueue 노드. 전투 화면이 PerformanceRecorder 에서 꺼낸 단계를 push 하면
## 하나씩 재생한다. (설계 docs/superpowers/specs/2026-11-14-card-performance-design.md 1·2·6장)
##
## - 연출 씬이 없는 단계(즉시 단계, 연출 없는 카드)는 push 한 그 호출 안에서 바로 step_results 를 낸다 → 지금과 똑같이 동작.
## - 연출 씬이 있는 카드 단계를 만나면 씬을 띄우고 재생한다. 끝날 때까지 is_busy() 가 true 이고, 뒤 단계는 기다린다.
## - 실제 숫자·로그·박스 갱신, 피격 반응은 전투 화면이 시그널을 받아서 한다. 이 노드는 순서와 자리 잡기·복귀만 맡는다.
## - 연출 씬의 Home 을 행위자 그림 자리에, Target 을 기준 대상 그림 자리에 맞춘다
##   (설계 docs/superpowers/specs/2026-11-19-performance-timeline-design.md 2·4장).

## 이 단계의 결과를 지금 보여 줄 때 (카드 단계면 show_results 키 또는 연출 끝, 나머지는 바로)
signal step_results(step: PerformanceStep)
## 연출의 hit 키마다 (피격 반응용). perf = 지금 재생 중인 연출 씬
signal hit(step: PerformanceStep, perf: CardPerformance)
## 연출의 zoom 키 (줌 펀치용)
signal zoom(step: PerformanceStep, strength: float, time: float)
## 연출의 impact 키 (임팩트 프레임, time 초 — 2026-12-07)
signal impact(step: PerformanceStep, time: float)
## 연출의 clear_weather 키 (지금 날씨의 모습을 time 초에 걸쳐 걷기 — 2026-12-28)
signal weather_clear(time: float)
## 바빴던 대기열이 다 비었을 때 (연출이나 기다릴 이펙트가 하나라도 있었을 때만)
signal drained()

## 연출이 끝난 뒤 원래 칸으로 돌아가는 기본 시간 (초). 연출 씬의 return_time 이 0 이상이면 그 값
@export var default_return_time := 0.2

## 연출 Actor 에 붙일 바닥 그림자 부품 (원래 그림은 연출 중 숨겨지므로 — 설계 2026-11-28-ground-shadow-design.md)
const SHADOW_SCENE := preload("res://Scenes/backgrounds/parts/ground_shadow.tscn")
## 석등 유닛 그림자 부품
const LANTERN_SHADOW_SCENE := preload("res://Scenes/backgrounds/parts/lantern_shadow.tscn")
## 연출 Actor 에 붙일 젖은 바닥 반사 부품 (설계 2026-12-22-wet-floor-reflection-design.md)
const REFLECTION_SCENE := preload("res://Scenes/backgrounds/parts/unit_reflection.tscn")

## 연출 씬을 올려 둘 레이어 (전투 화면이 _ready 에서 넣음)
var layer: Control
## BattleUnit → UnitToken 을 돌려주는 함수 (전투 화면이 _ready 에서 넣음). 없는 유닛이면 null
var token_of: Callable

var _steps: Array[PerformanceStep] = []  # 기다리는 단계들
var _busy := false                       # 연출 씬을 재생 중인지
var _step: PerformanceStep               # 재생 중인 단계
var _perf: CardPerformance               # 재생 중인 연출 씬
var _sprite: AnimatedSprite2D            # 연출 동안 숨긴 행위자 박스의 그림
var _sprite_was_visible := false
var _shown := false                      # 이 단계의 결과를 이미 보여 줬는지
var _holds := {}                         # 끝나기를 기다리는 이펙트들 (번호 → true)
var _next_hold := 0                      # 다음 hold 번호
var _left: Node2D                         # 앞 연출이 남긴 노드 (CardPerformance.stay)
## 지금 움직이는 복귀 tween (히트스톱 때 멈추려고 기억)
var return_tween: Tween


## 단계들을 대기열 뒤에 붙이고, 놀고 있으면 바로 처리를 시작한다.
func push(steps: Array[PerformanceStep]) -> void:
	_steps.append_array(steps)
	if not is_busy():
		_run()


## 연출 씬을 재생 중이거나 기다리는 이펙트가 있는지 (이 동안 전투 화면은 입력·적 행동·결과 창을 미룬다)
func is_busy() -> bool:
	return _busy or not _holds.is_empty()


## 연출 씬 밖의 이펙트(에너지 쉴드 등)가 끝날 때까지 바쁜 상태로 둔다 (2026-12-28). 돌려받은 번호로 release 한다
func hold() -> int:
	_next_hold += 1
	_holds[_next_hold] = true
	return _next_hold


## hold 를 푼다. 노드가 지워지는 도중에도 불리므로 실제 처리는 그 프레임 끝에 한다
func release(id: int) -> void:
	_release.call_deferred(id)


## node 가 지워질 때까지 기다린다
func hold_until_freed(node: Node) -> void:
	node.tree_exited.connect(release.bind(hold()))


## 기다림을 전부 버린다 (전투를 새로 시작할 때). 연출 중이 아니면 밀려 있던 지난 전투의 단계도 버린다
func drop_holds() -> void:
	_holds.clear()
	if not _busy:
		_steps.clear()


# 다 풀렸으면 밀린 단계를 이어서 처리하고, 할 일이 없으면 drained
func _release(id: int) -> void:
	if not _holds.erase(id) or not is_inside_tree() or is_busy():
		return
	_run()
	if not is_busy():
		drained.emit()


## 지금 재생 중인 연출 씬 (없으면 null)
func current_performance() -> CardPerformance:
	return _perf


## 단계가 재생할 연출 씬 — 카드 전용 연출, 없으면 행위자의 분류별 기본 연출 (CardPerformance.scene_for). 카드 단계가 아니면 null
static func scene_of(step: PerformanceStep) -> PackedScene:
	if step.kind != PerformanceStep.Kind.CARD:
		return null
	return CardPerformance.scene_for(step.card, step.actor.data if step.actor else null)


## 연출 씬이 나올 때까지 단계를 바로바로 처리한다. 연출 씬을 만나면 재생을 시작하고 멈춘다.
## 결과를 보여 주다 기다릴 이펙트가 생기면 뒤 단계는 그 이펙트가 끝난 뒤에 한다.
func _run() -> void:
	while not _steps.is_empty() and _holds.is_empty():
		var step: PerformanceStep = _steps.pop_front()
		if step.kind == PerformanceStep.Kind.CARD and scene_of(step):
			_start(step)
			return
		step_results.emit(step)


## 연출 씬 하나를 띄우고 재생한다 (설계 6장 1~3).
func _start(step: PerformanceStep) -> void:
	_busy = true
	_step = step
	_shown = false
	_perf = scene_of(step).instantiate()
	layer.add_child(_perf)
	# 1. Actor 가 행위자 박스의 그림과 같은 크기가 되게(루트 배율 = 그림 배율 ÷ Actor 배율 — 화면 크기로 짠 씬이면 1),
	#    Home 이 그림 자리에 오게 띄우고, 박스의 그림은 숨긴다
	var token: UnitToken = token_of.call(step.actor) if token_of.is_valid() else null
	_sprite = token.sprite() if token else null
	if _sprite:
		var s := PerformanceSpace.root_scale(_sprite.global_scale, _perf.actor_scale())
		_perf.global_scale = s
		_perf.global_position = PerformanceSpace.root_position(_sprite.global_position, _perf.home_position(), s)
		_sprite_was_visible = _sprite.visible
		_sprite.visible = false
		# 행위자 복사본도 진짜 그림과 같은 빛 층을 받게 (캐릭터 보조광은 2번 층만 비춤 — 전투 무드)
		var actor := _perf.get_node_or_null(^"%Actor") as CanvasItem
		if actor:
			actor.light_mask = _sprite.light_mask
	# 1-1. Actor 에 바닥 그림자 (연출 씬에 이미 있으면 그대로). 연출 씬과 같이 지워진다
	var actor_node := _perf.get_node_or_null(^"%Actor")
	if actor_node and not actor_node.get_children().any(func(n): return n is GroundShadow):
		actor_node.add_child(SHADOW_SCENE.instantiate())
	# 석등 그림자도 석등마다 하나씩
	if actor_node and not actor_node.get_children().any(func(n): return n is LanternShadow):
		for i in LanternShadow.COUNT:
			var lantern_shadow: LanternShadow = LANTERN_SHADOW_SCENE.instantiate()
			lantern_shadow.lamp_index = i
			actor_node.add_child(lantern_shadow)
	# 1-2. 젖은 바닥 반사도 같이. 그림자가 반사 위에 그려지게 맨 앞 순서로
	if actor_node and not actor_node.get_children().any(func(n): return n is UnitReflection):
		var reflection := REFLECTION_SCENE.instantiate()
		actor_node.add_child(reflection)
		actor_node.move_child(reflection, 0)
	# 2. Target 을 기준 대상 그림 자리에 (대상이 없거나 자신이면 에디터에서 짠 거리 그대로 — 설계 2장)
	var target: UnitToken = token_of.call(step.target) if step.target and step.target != step.actor and token_of.is_valid() else null
	if target and target.sprite():
		_perf.set_stage(_perf.home_position(), _perf.to_local(target.sprite().global_position))
	# 3. 타임라인 키 → 피격·결과·줌
	_perf.hit_reached.connect(func(): hit.emit(_step, _perf))
	_perf.results_requested.connect(_show_results)
	_perf.zoom_requested.connect(func(s, t): zoom.emit(_step, s, t))
	_perf.impact_requested.connect(func(t): impact.emit(_step, t))
	_perf.weather_clear_requested.connect(func(t): weather_clear.emit(t))
	_perf.done.connect(_on_done)
	# 행위자의 그림 묶음과 발광 그림 묶음 (발광은 연출 씬 Actor 아래 Emission 이 있을 때만 쓰임)
	var frames: SpriteFrames = step.actor.data.battle_frames if step.actor else null
	if token and token.stage_frames:
		frames = token.stage_frames
	_perf.missing_hp = step.missing_hp
	_perf.play(frames,
			step.actor.data.battle_emission_frames if step.actor else null, step.hits().size())


## show_results 키: 처음 한 번만 결과를 보여 준다
func _show_results() -> void:
	if _shown:
		return
	_shown = true
	step_results.emit(_step)


## perform 이 끝남: 결과를 아직 안 보여 줬으면 보여 주고, Actor 가 제자리가 아니면 돌아간 뒤 정리 (설계 4장 4~5)
func _on_done() -> void:
	_show_results()
	if _perf.actor_offset_from_home().length() < 0.5:
		_finish()
		return
	var t := _perf.return_time if _perf.return_time >= 0.0 else default_return_time
	# 원래(애니메이션 기준) 위치를 Home 으로 옮기면 자리 맞추기로 화면도 실제 행위자 자리로 간다
	return_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	return_tween.tween_method(_perf.set_actor_authored, _perf.get_actor_authored(), _perf.home_position(), maxf(t, 0.0))
	return_tween.finished.connect(_finish)


## 연출 씬을 지우고 그림을 다시 보인 뒤 다음 단계로. 다 비었으면 drained.
func _finish() -> void:
	if _sprite and is_instance_valid(_sprite):
		_sprite.visible = _sprite_was_visible
	_leave_behind()
	_perf.queue_free()
	_perf = null
	_sprite = null
	_step = null
	return_tween = null
	_busy = false
	_run()
	if not is_busy():
		drained.emit()


## 연출이 남긴 노드를 지운다 (전투를 새로 시작할 때, 다음 연출이 또 남길 때)
func clear_stay() -> void:
	if is_instance_valid(_left):
		_left.queue_free()
	_left = null


# 연출의 stay 노드를 연출 층 맨 뒤로 옮겨 남긴다 (화면 자리는 그대로)
func _leave_behind() -> void:
	var node := _perf.get_node_or_null(_perf.stay) as Node2D if _perf.stay else null
	if node == null:
		return
	clear_stay()
	_left = node
	node.reparent(layer)
	layer.move_child(node, 0)
	if node.has_method(&"linger"):
		node.call(&"linger")
