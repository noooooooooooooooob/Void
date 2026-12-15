extends GutTest
# 방 화면: 이벤트(A/B), 휴식(다음), 의뢰 성공(처음으로)마다 보이는 글자와 버튼. (상점은 상점 화면 — test_shop_screen.gd)

const SCENE := "res://Scenes/ui/room_screen/room_screen.tscn"
const K := StageNode.Kind

func before_each():
	StageRun.end_run()
	StageRun.start_run(3)

func after_each():
	StageRun.end_run()

func _node(kind: StageNode.Kind) -> StageNode:
	for n in StageRun.progress.nodes:
		if n.kind == kind:
			return n
	return null

func _room() -> RoomScreen:
	var r: RoomScreen = load(SCENE).instantiate()
	add_child_autofree(r)
	return r

func test_event_shows_two_choices():
	StageRun.progress.entering = _node(K.EVENT)
	var r := _room()
	assert_eq(r.get_node("%TitleLabel").text, tr("UI_ROOM_EVENT"))
	assert_true(r.get_node("%ChoiceA").visible)
	assert_true(r.get_node("%ChoiceB").visible)
	assert_false(r.get_node("%NextButton").visible)
	assert_string_contains(r.get_node("%ChoiceA").text, "6")
	assert_string_contains(r.get_node("%ChoiceA").text, "30")
	assert_false(r.get_node("%ChoiceB").text.contains("{"))

func test_rest_shows_only_next():
	StageRun.progress.entering = _node(K.REST)
	var r := _room()
	assert_eq(r.get_node("%TitleLabel").text, tr("UI_ROOM_REST"))
	assert_string_contains(r.get_node("%BodyLabel").text, "30%")
	assert_false(r.get_node("%ChoiceA").visible)
	assert_false(r.get_node("%ChoiceB").visible)
	assert_true(r.get_node("%NextButton").visible)
	assert_eq(r.get_node("%NextButton").text, tr("UI_ROOM_NEXT"))
	assert_true(r.get_node("%NextButton").pressed.is_connected(r._on_next))

func test_clear_after_boss_goes_to_title():
	_node(K.BOSS).cleared = true
	var r := _room()
	assert_eq(r.get_node("%TitleLabel").text, tr("UI_ROOM_CLEAR"))
	assert_eq(r.get_node("%NextButton").text, tr("UI_ROOM_RESTART"))
