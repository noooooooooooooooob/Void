extends GutTest
# 연출이 끝나도 남는 노드 (CardPerformance.stay → PerformanceQueue)

class Lingerer extends Node2D:
	var lingered := false
	func linger() -> void:
		lingered = true

var q: PerformanceQueue

func before_each():
	q = PerformanceQueue.new()
	q.layer = add_child_autofree(Control.new())
	add_child_autofree(q)

func _scene(stays: bool) -> PackedScene:
	var p := CardPerformance.new()
	var a := AnimatedSprite2D.new()
	a.name = "Actor"
	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	var s := Node2D.new()
	s.set_script(Lingerer)
	s.name = "Left"
	s.position = Vector2(30, 40)
	for n in [a, ap, s]:
		p.add_child(n)
		n.owner = p
	a.unique_name_in_owner = true
	ap.unique_name_in_owner = true
	if stays:
		p.stay = NodePath("Left")
	var ps := PackedScene.new()
	ps.pack(p)
	p.free()
	return ps

func _play(stays: bool) -> void:
	var step := PerformanceStep.new()
	step.kind = PerformanceStep.Kind.CARD
	step.card = CardData.new()
	step.card.performance = _scene(stays)
	q.push([step] as Array[PerformanceStep])
	await wait_frames(4)

func _left() -> Array:
	return q.layer.get_children().filter(func(n): return n is Lingerer and not n.is_queued_for_deletion())

func test_stay_node_survives_and_lingers():
	await _play(true)
	assert_false(q.is_busy())
	assert_eq(_left().size(), 1)
	assert_true(_left()[0].lingered)
	assert_eq(_left()[0].global_position, Vector2(30, 40))

func test_nothing_left_without_stay():
	await _play(false)
	assert_eq(_left().size(), 0)

func test_second_replaces_first():
	await _play(true)
	await _play(true)
	assert_eq(_left().size(), 1)

func test_clear_stay():
	await _play(true)
	q.clear_stay()
	assert_eq(_left().size(), 0)

# 대상이 떨어져 있어도 (자리 맞추기가 걸려도) 남은 노드가 끝나는 순간 옆으로 튀지 않는다
func test_stay_node_does_not_jump_when_staged():
	var p: CardPerformance = _scene(true).instantiate()
	var home := Marker2D.new()
	home.name = "Home"
	p.add_child(home)
	var target := Marker2D.new()
	target.name = "Target"
	target.position = Vector2(260, 0)
	p.add_child(target)
	var lib := AnimationLibrary.new()
	var anim := Animation.new()
	anim.length = 0.05
	lib.add_animation(&"perform", anim)
	p.get_node("AnimationPlayer").add_animation_library(&"", lib)
	for n in [home, target]:
		n.owner = p
	var ps := PackedScene.new()
	ps.pack(p)
	p.free()
	var step := PerformanceStep.new()
	step.kind = PerformanceStep.Kind.CARD
	step.card = CardData.new()
	step.card.performance = ps
	q.push([step] as Array[PerformanceStep])
	var perf := q.current_performance()
	perf.position = Vector2(850, 700)
	perf.set_stage(Vector2.ZERO, Vector2(211, 0))
	await wait_for_signal(q.drained, 2.0)
	assert_eq(_left()[0].global_position, Vector2(880, 740))
