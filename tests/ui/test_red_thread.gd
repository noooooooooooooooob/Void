extends GutTest
# 핀과 핀을 잇는 붉은 실: 두 끝에 묶이고 가운데가 처진다. 점(3px) 단위로 그린다.

const SCRIPT := preload("res://Scripts/ui/red_thread.gd")


func _thread(from: Vector2, to: Vector2, sag: float) -> RedThread:
	var t: RedThread = SCRIPT.new()
	add_child_autofree(t)
	t.from = from
	t.to = to
	t.sag = sag
	return t


func test_goes_from_one_end_to_the_other():
	var t := _thread(Vector2(30, 60), Vector2(330, 90), 30.0)
	var steps := t.steps()
	assert_eq(steps[0].position, Vector2(30, 60))
	assert_eq(steps[-1].position.x, 330.0)
	for i in range(1, steps.size()):
		assert_eq(steps[i].position.x - steps[i - 1].position.x, 3.0, "한 도트씩")


func test_hangs_down_in_the_middle():
	var t := _thread(Vector2(0, 0), Vector2(300, 0), 42.0)
	var lowest := 0.0
	for s in t.steps():
		lowest = maxf(lowest, s.end.y)
	assert_almost_eq(lowest, 45.0, 3.0)


func test_no_gaps_when_steep():
	var steps := _thread(Vector2(0, 0), Vector2(60, 300), 0.0).steps()
	for i in range(1, steps.size()):
		assert_true(steps[i].grow(0.5).intersects(steps[i - 1]) or steps[i].position.y <= steps[i - 1].end.y, "끊어지지 않는다")
