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
