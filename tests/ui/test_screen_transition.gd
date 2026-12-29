extends GutTest
# 화면 전환 (autoload ScreenTransition): 먹이 덮고 → 화면이 바뀌고 → 걷힌다. 헤드리스에서는 바로 바뀐다.

const SCENE := "res://Scenes/ui/screen_transition/screen_transition.tscn"

var _t: Node


func _scene(name_: String) -> PackedScene:
	var n := Node2D.new()
	n.name = name_
	var p := PackedScene.new()
	p.pack(n)
	n.free()
	return p


func before_each() -> void:
	_t = load(SCENE).instantiate()
	add_child_autofree(_t)


func after_each() -> void:
	if get_tree().current_scene:
		get_tree().unload_current_scene()
	get_tree().root.gui_disable_input = false
	GameSettings.ink_motion = true


func _now() -> String:
	return String(get_tree().current_scene.name) if get_tree().current_scene else ""


func test_is_an_autoload_above_everything() -> void:
	assert_true(get_tree().root.has_node("ScreenTransition"))
	assert_true(get_tree().root.get_node("ScreenTransition") is CanvasLayer)
	assert_gt(_t.layer, 50, "설정 창·컷신 버튼보다 위")
	assert_eq(_t.process_mode, Node.PROCESS_MODE_ALWAYS, "일시정지 중에도 끝난다")


func test_headless_is_instant() -> void:
	assert_true(_t.instant)
	_t.go(_scene("A"))
	await wait_process_frames(3)
	assert_eq(_now(), "A")
	assert_false(_t.busy)
	assert_false(_t.get_node("%Ink").visible)


func test_go_file_changes_scene() -> void:
	_t.go_file("res://Scenes/ui/battle_screen/weather_icon.tscn")
	await wait_process_frames(3)
	assert_eq(_now(), "WeatherIcon")


func test_closes_changes_then_opens() -> void:
	_t.instant = false
	var order := []
	_t.closed.connect(func(): order.append("closed " + _now()))
	_t.opened.connect(func(): order.append("opened " + _now()))
	get_tree().change_scene_to_packed(_scene("Old"))
	await wait_process_frames(3)
	_t.go(_scene("New"))
	assert_true(_t.busy)
	await wait_process_frames(2)
	assert_eq(_now(), "Old", "덮이기 전에는 그대로")
	assert_true(_t.get_node("%Ink").visible)
	assert_true(get_tree().root.gui_disable_input, "전환 중에는 입력을 막는다")
	assert_eq(get_tree().current_scene.process_mode, Node.PROCESS_MODE_DISABLED, "덮이는 동안 옛 화면은 멈춘다")
	await wait_for_signal(_t.opened, 3)
	assert_eq(order, ["closed Old", "opened New"])
	assert_false(_t.busy)
	assert_false(_t.get_node("%Ink").visible)
	assert_false(get_tree().root.gui_disable_input)


func test_second_request_while_closing_is_ignored() -> void:
	_t.instant = false
	_t.go(_scene("First"))
	_t.go(_scene("Second"))
	await wait_for_signal(_t.opened, 3)
	await wait_process_frames(3)
	assert_eq(_now(), "First")
	assert_false(_t.busy)


func test_request_while_opening_runs_after() -> void:
	# 새 화면이 준비되자마자 다른 화면으로 넘기는 경우
	_t.instant = false
	_t.go(_scene("First"))
	await wait_for_signal(_t.closed, 3)
	await wait_process_frames(4)
	assert_eq(_now(), "First")
	_t.go(_scene("Second"))
	await wait_for_signal(_t.opened, 3)
	await wait_for_signal(_t.opened, 3)
	assert_eq(_now(), "Second")


func test_missing_file_uncovers_again() -> void:
	_t.instant = false
	get_tree().change_scene_to_packed(_scene("Old"))
	await wait_process_frames(3)
	_t.go_file("res://없는_씬.tscn")
	await wait_for_signal(_t.opened, 3)
	assert_eq(_now(), "Old")
	assert_ne(get_tree().current_scene.process_mode, Node.PROCESS_MODE_DISABLED)
	assert_false(_t.busy)
	assert_engine_error_count(2)
	assert_push_error_count(1)


func test_works_while_paused() -> void:
	_t.instant = false
	get_tree().paused = true
	_t.go(_scene("A"))
	await wait_for_signal(_t.opened, 3)
	get_tree().paused = false
	assert_eq(_now(), "A")


func test_plain_fade_when_ink_motion_is_off() -> void:
	GameSettings.ink_motion = false
	_t.instant = false
	_t.go(_scene("A"))
	await wait_process_frames(2)
	assert_eq(_t.get_node("%AnimationPlayer").current_animation, "close_plain")
	await wait_for_signal(_t.opened, 3)
	assert_eq(_now(), "A")


# --- 화면을 옮기지 않고 덮인 사이에 모습만 바꾸기 (전투 → 보상, 2026-12-30) ---

func test_swap_changes_in_place_while_covered() -> void:
	_t.instant = false
	get_tree().change_scene_to_packed(_scene("Same"))
	await wait_process_frames(3)
	var seen := []
	_t.swap(func(): seen.append(_t.get_node("%Ink").visible))
	assert_eq(seen, [], "덮이기 전에는 아직")
	await wait_for_signal(_t.closed, 3)
	await wait_process_frames(1)
	assert_eq(seen, [true])
	assert_ne(get_tree().current_scene.process_mode, Node.PROCESS_MODE_DISABLED, "바꾼 뒤에는 화면이 다시 움직인다")
	await wait_for_signal(_t.opened, 3)
	assert_eq(_now(), "Same")
	assert_false(_t.busy)
	assert_false(get_tree().root.gui_disable_input)


func test_swap_is_immediate_when_instant() -> void:
	var seen := []
	_t.swap(func(): seen.append(1))
	assert_eq(seen, [1], "테스트에서는 그 자리에서 바뀐다")
	assert_false(_t.busy)
