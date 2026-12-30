extends GutTest
# 컷신 버튼 줄·기록 창, 그리고 컷신 씬 3개에 버튼이 연결돼 있는지.

const CONTROLS := "res://Scenes/ui/cutscene_controls/cutscene_controls.tscn"
const SCENES := ["res://Scenes/cutscenes/scene_01_orphanage.tscn", "res://Scenes/cutscenes/scene_02_first_office.tscn",
	"res://Scenes/cutscenes/scene_03_train.tscn"]

func after_each() -> void:
	get_tree().paused = false

func test_buttons_emit_signals_and_never_take_focus() -> void:
	var c: CutsceneControls = add_child_autofree(load(CONTROLS).instantiate())
	watch_signals(c)
	for pair in [["%HideButton", "hide_pressed"], ["%LogButton", "log_pressed"], ["%SkipButton", "skip_pressed"]]:
		c.get_node(pair[0]).pressed.emit()
		assert_signal_emit_count(c, pair[1], 1)
	c.get_node("%AutoButton").button_pressed = true
	assert_signal_emitted_with_parameters(c, "auto_toggled", [true])
	# 포커스를 가지면 스페이스가 대사 대신 버튼을 누른다
	for b in ["%HideButton", "%AutoButton", "%LogButton", "%SkipButton", "%LogCloseButton"]:
		assert_eq(c.get_node(b).focus_mode, Control.FOCUS_NONE, b)

func test_log_shows_lines_pauses_and_resumes() -> void:
	var c: CutsceneControls = add_child_autofree(load(CONTROLS).instantiate())
	var lines: Array[Dictionary] = [{"name": "A", "text": "one"}, {"name": "B", "text": "two"}]
	c.open_log(lines)
	assert_true(c.is_log_open())
	assert_true(get_tree().paused)
	assert_eq(c.get_node("%LogList").get_child_count(), 2)
	assert_eq(c.get_node("%LogList").get_child(1).get_node("%LineText").text, "two")
	c.close_log()
	assert_false(get_tree().paused)
	c.open_log(lines)
	assert_eq(c.get_node("%LogList").get_child_count(), 2, "다시 열어도 줄이 겹치지 않음")
	await wait_process_frames(3)

func test_removing_controls_with_log_open_unpauses() -> void:
	var c: CutsceneControls = load(CONTROLS).instantiate()
	add_child(c)
	var lines: Array[Dictionary] = []
	c.open_log(lines)
	await wait_process_frames(3)
	remove_child(c)
	assert_false(get_tree().paused)
	c.free()

func test_every_cutscene_has_working_controls() -> void:
	for path in SCENES:
		var cs: Cutscene = load(path).instantiate()
		cs.next_scene = ""
		add_child_autofree(cs)  # 신호를 감시하는 씬을 바로 free 하면 GUT 가 가끔 멈춘다
		var c: CutsceneControls = cs.get_node("%Controls")
		c.get_node("%AutoButton").button_pressed = true
		assert_true(cs.is_auto(), path)
		c.get_node("%HideButton").pressed.emit()
		assert_true(cs.is_ui_hidden(), path)
		assert_false(c.get_node("%Bar").visible, path)
		watch_signals(cs)
		c.get_node("%SkipButton").pressed.emit()
		assert_signal_emit_count(cs, "finished", 1)

func test_every_cutscene_is_centred_and_framed_in_ink() -> void:
	for path in SCENES:
		var cs: Node = load(path).instantiate()
		assert_eq(cs.get_node("Camera").position, Vector2(960, 540), path)
		assert_lt(cs.get_node("Frame").layer, cs.get_node("%BubbleLayer").layer, "말풍선은 먹 위에")
		cs.free()
