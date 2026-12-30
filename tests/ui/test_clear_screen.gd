extends GutTest
# 정화했다: 보스까지 끝낸 뒤. 먹이 사람들 둘레에서부터 걷히며 의뢰의 그 장소가 드러나고, 다 걷히면 "사무소로".

const SCENE := preload("res://Scenes/ui/room_screen/clear_screen.tscn")
const SHRINE := "res://requests/산 신사의 끊긴 종소리.tres"

func before_each():
	StageRun.end_run()
	StageRun.start_run(3)
	ScreenTransition.busy = true

func after_each():
	ScreenTransition.busy = false
	GameSettings.ink_motion = true
	StageRun.finished_codes = PackedStringArray()
	StageRun.end_run()

func _screen(request: RequestData = null) -> ClearScreen:
	StageRun.current_request = request
	var s: ClearScreen = SCENE.instantiate()
	add_child_autofree(s)
	return s

func _finish_opening(s: ClearScreen) -> void:
	s.get_node("%Player").advance(10.0)


func test_ink_opens_then_the_words_then_the_button():
	var s := _screen(load(SHRINE))
	assert_true(s.get_node("%Ink").visible)
	assert_false(s.get_node("%Title").visible)
	assert_false(s.get_node("%OfficeButton").visible)
	_finish_opening(s)
	assert_false(s.get_node("%Ink").visible)
	assert_true(s.get_node("%Title").visible)
	assert_eq(s.get_node("%Title").text, "UI_ROOM_CLEAR")
	assert_true(s.get_node("%OfficeButton").visible)
	assert_true(s.get_node("%OfficeButton").has_focus(), "엔터로도 돌아간다")

func test_shorter_without_ink_motion():
	var long: float = _screen().get_node("%Player").current_animation_length
	GameSettings.ink_motion = false
	assert_lt(_screen().get_node("%Player").current_animation_length, long / 2.0)

func test_line_belongs_to_the_request():
	assert_eq(_screen(load(SHRINE)).get_node("%Line").text, "산 신사의 종이 다시 울린다")

# 끝낸 뒤의 한 줄을 안 적은 의뢰는 장소 이름으로, 장소도 없으면 이름 없이
func test_line_without_text():
	var req := RequestData.new()
	req.region_loc = {"ko": "북서부 · 산 신사"}
	assert_eq(_screen(req).get_node("%Line").text, "산 신사의 색이 돌아왔다")
	assert_eq(_screen().get_node("%Line").text, tr("UI_ROOM_CLEAR_LINE_PLAIN"))

func test_every_request_has_its_line():
	for req in RequestData.load_all("res://requests"):
		assert_ne(req.loc_cleared(), "", req.code)

func test_stands_in_the_place_of_the_request():
	var req: RequestData = load("res://requests/하수도에서 올라온 검은 것.tres")
	assert_eq(_screen(req).get_node("%Place").get_child(0).scene_file_path, req.background.resource_path)

# 전투가 아니므로 격자는 안 보이고, 비 오는 의뢰였어도 갠 낮이다
func test_place_is_a_clear_day_without_the_grid():
	var place: Node = _screen(load(SHRINE)).get_node("%Place")
	var boards := place.find_children("*", "BattleBoard", true, false)
	assert_eq(boards.size(), 2)
	for b in boards:
		assert_false(b.is_visible_in_tree())
	assert_eq(place.find_children("*", "Rain", true, false)[0].amount, 0.0)
	assert_between(place.find_children("*", "BattleMood", true, false)[0].time_of_day, 9.0, 16.0)

func test_living_party_without_hp():
	StageRun.party[0].hp = 0
	StageRun.party[0].alive = false
	var s := _screen()
	var people: Array = s.get_node("%Party").people()
	assert_eq(people.map(func(p): return p.unit), StageRun.living_party())
	for p: PartyFigure in people:
		assert_false(p.get_node("%Tag").visible)

func test_button_ends_the_request():
	var req: RequestData = load(SHRINE)
	for n in StageRun.progress.nodes:
		if n.kind == StageNode.Kind.BOSS:
			n.cleared = true
	var s := _screen(req)
	_finish_opening(s)
	s.get_node("%OfficeButton").pressed.emit()
	assert_false(StageRun.is_active())
	assert_true(StageRun.has_finished(req))
