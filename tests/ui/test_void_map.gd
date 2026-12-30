extends GutTest
# 공허 지도 (보드에 꽂힌 지도와 장소 쪽지, 2026-12-30): 수락한 의뢰의 등불, 못 가는 곳과 정화한 곳, 탭, 글쇠, 장소 쪽지, 진입.

const SCENE := preload("res://Scenes/ui/office_screen/void_map.tscn")
const RUN_SCRIPT := preload("res://Scripts/stage/stage_run.gd")
const HONGYEON := preload("res://entities/units/hongyeon/hongyeon.tres")
const SERIAN := preload("res://entities/units/serian/serian.tres")

var run: Node


func _req(code: String, pos := Vector2(0.5, 0.5), outskirts := false, locked := false) -> RequestData:
	var r := RequestData.new()
	r.code = code
	r.title_loc = {"ko": "제목 " + code}
	r.region_loc = {"ko": "남부 · 장소 " + code}
	r.reward_text_loc = {"ko": "자금 320 · 카드 팩 ×1"}
	r.unlock_hint_loc = {"ko": "3장 완료 후 해금"}
	r.map_position = pos
	r.outskirts = outskirts
	r.locked = locked
	r.difficulty = 2
	return r


func _map(list: Array[RequestData]) -> VoidMap:
	var m: VoidMap = SCENE.instantiate()
	add_child_autofree(m)
	run = autofree(RUN_SCRIPT.new())
	m.set_run(run)
	m.set_requests(list)
	return m


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	return e


# 지도에 놓인 장소 가운데 이 의뢰의 것
func _place(m: VoidMap, r: RequestData) -> MapPlace:
	for p in m.places:
		if p.request == r:
			return p
	return null


# --- 보드 ---

func test_is_a_board_with_two_maps():
	var m := _map([])
	assert_true(m is OfficePanel)
	assert_eq(m.get_node("%Title").text, "UI_OFFICE_MENU_VOID_MAP")
	assert_false(m.get_node("%Note").visible)
	assert_eq(m.get_node("%Tabs").get_child_count(), 2)
	assert_true(m.get_node("%Head").is_ancestor_of(m.get_node("%Tabs")))


func test_nothing_to_go_to():
	var m := _map([_req("A"), _req("B")])
	assert_eq(m.pins.size(), 0)
	assert_true(m.get_node("%Nothing").visible)
	assert_false(m.get_node("%Place").visible)
	assert_false(m.get_node("%Thread").visible)
	assert_false(m.get_node("%EnterButton").visible)
	assert_true(m.get_node("%BoardButton").visible)
	m.enter()  # 아무 일 없음
	assert_false(run.is_active())
	watch_signals(m)
	m.get_node("%BoardButton").pressed.emit()
	assert_signal_emitted(m, "board_requested")


func test_accepting_lights_a_lamp_and_selects_it():
	var a := _req("A", Vector2(0.2, 0.3))
	var m := _map([a, _req("B")])
	run.set_accepted(a, true)
	assert_eq(m.pins, [a])
	assert_same(m.selected, a)
	assert_eq(_place(m, a).state, MapPlace.State.ACCEPTED)
	assert_true(_place(m, a).selected)
	assert_true(m.get_node("%Place").visible)
	assert_false(m.get_node("%Nothing").visible)
	assert_true(m.get_node("%EnterButton").visible)
	assert_false(m.get_node("%BoardButton").visible)


# 모든 장소가 지도에 있지만 갈 수 있는 곳은 수락한 곳뿐이다. 못 가는 곳을 누르면 이유를 알려 준다
func test_other_places_are_drowned_in_ink_and_say_why():
	var a := _req("A", Vector2(0.2, 0.3))
	var b := _req("B", Vector2(0.7, 0.3))
	var c := _req("C", Vector2(0.7, 0.7), false, true)
	var m := _map([a, b, c])
	run.set_accepted(a, true)
	assert_eq(m.places.size(), 3)
	assert_eq(_place(m, b).state, MapPlace.State.UNKNOWN)
	assert_eq(_place(m, c).state, MapPlace.State.LOCKED)
	_place(m, b).pressed.emit()
	assert_same(m.selected, a, "수락하지 않은 곳은 고를 수 없다")
	assert_eq(m.get_node("%Toast/%Text").text, tr("UI_MAP_ACCEPT_FIRST"))
	_place(m, c).pressed.emit()
	assert_eq(m.get_node("%Toast/%Text").text, "3장 완료 후 해금")


# 끝낸 의뢰의 장소는 먹이 걷히고 체크가 붙는다. 다시 수락하면 등불로 돌아간다
func test_cleansed_place():
	var a := _req("A")
	var m := _map([a])
	run.finished_codes = PackedStringArray(["A"])
	m.refresh()
	assert_eq(_place(m, a).state, MapPlace.State.CLEANSED)
	assert_eq(_place(m, a).tooltip_text, "UI_MAP_CLEANSED")
	assert_eq(m.pins.size(), 0)
	run.set_accepted(a, true)
	assert_eq(_place(m, a).state, MapPlace.State.ACCEPTED)


# 지도 그림의 셰이더에 장소마다 (자리, 번지는 크기, 먹 1 / 색 2) 를 넘긴다
func test_ink_and_colour_follow_the_places():
	var a := _req("A", Vector2(0.25, 0.5))
	var b := _req("B", Vector2(0.5, 0.5))
	var c := _req("C", Vector2(0.75, 0.5), false, true)
	var m := _map([a, b, c])
	run.finished_codes = PackedStringArray(["B"])
	run.set_accepted(a, true)
	var spots: PackedVector4Array = m.get_node("%MapArea/MapPaper").material.get_shader_parameter("spots")
	assert_eq(spots[0].w, 1.0)
	assert_eq(Vector2(spots[0].x, spots[0].y), _place(m, a).point, "먹의 가운데 = 장소")
	assert_eq(spots[1].w, 2.0, "정화한 곳은 색")
	assert_eq(spots[2].w, 1.0)
	assert_gt(spots[2].z, spots[0].z, "잠긴 곳의 먹이 더 넓다")
	assert_eq(spots[3].w, 0.0, "남는 칸은 비운다")


# --- 지도 두 장 ---

func test_tabs_count_accepted_requests():
	var a := _req("A", Vector2(0.3, 0.3), true)
	var b := _req("B", Vector2(0.6, 0.6), true)
	var c := _req("C")
	var m := _map([a, b, c])
	run.set_accepted(a, true)
	run.set_accepted(b, true)
	assert_eq(m.get_node("%Tabs").get_children().map(func(t): return t.text), ["근교 2", "데카폴리스 시내 0"])
	assert_true(m.outskirts)
	assert_eq(m.places.size(), 2, "이 지도의 장소만")
	m.get_node("%Tabs").picked.emit(1)
	assert_false(m.outskirts)
	assert_null(m.selected, "이 지도에는 갈 곳이 없다")
	assert_true(m.get_node("%Nothing").visible)
	assert_eq(m.get_node("%NothingHint").text, "UI_MAP_NO_LOCAL_HINT")
	m.get_node("%Tabs").picked.emit(0)
	assert_same(m.selected, a)


func test_keys_go_round_accepted_requests_on_both_maps():
	var a := _req("A", Vector2(0.3, 0.3), true)
	var b := _req("B")
	var c := _req("C")
	var m := _map([a, b, c])
	run.set_accepted(a, true)
	run.set_accepted(c, true)
	assert_same(m.selected, c, "다른 지도의 의뢰를 막 수락하면 그 지도로 넘어간다")
	m.focus(a)
	m._unhandled_input(_key(KEY_S))
	assert_same(m.selected, c)
	assert_false(m.outskirts, "다른 지도의 의뢰로 넘어가면 지도도 바뀐다")
	m._unhandled_input(_key(KEY_D))
	assert_same(m.selected, a, "끝에서 처음으로")
	m._unhandled_input(_key(KEY_A))
	assert_same(m.selected, c)
	m._unhandled_input(_key(KEY_W))
	assert_same(m.selected, a)


func test_focus_selects_only_accepted():
	var list: Array[RequestData] = [_req("A"), _req("B", Vector2(0.4, 0.4), true)]
	var m := _map(list)
	run.set_accepted(list[0], true)
	m.focus(list[1])
	assert_eq(m.selected.code, "A", "수락 안 한 의뢰는 고르지 않음")
	run.set_accepted(list[1], true)
	m.focus(list[1])
	assert_same(m.selected, list[1])
	assert_true(m.outskirts)


func test_clicking_a_lamp_selects_it():
	var list: Array[RequestData] = [_req("A", Vector2(0.2, 0.2)), _req("B", Vector2(0.7, 0.7))]
	var m := _map(list)
	run.set_accepted(list[0], true)
	run.set_accepted(list[1], true)
	_place(m, list[1]).pressed.emit()
	assert_same(m.selected, list[1])
	assert_false(_place(m, list[0]).selected)


# 닫힌 보드는 글쇠를 받지 않는다
func test_hidden_map_ignores_keys():
	var list: Array[RequestData] = [_req("A"), _req("B")]
	var m := _map(list)
	run.set_accepted(list[0], true)
	run.set_accepted(list[1], true)
	m.close()
	m._unhandled_input(_key(KEY_S))
	assert_same(m.selected, list[0])
	m._unhandled_input(_key(KEY_E))
	assert_false(run.is_active())


# --- 장소 쪽지 ---

func test_place_sheet():
	var a := _req("A")
	a.weathers = [load("res://weather/rain.tres")]
	for unit in [HONGYEON, SERIAN]:
		var slot := BattleSlot.new()
		slot.unit = unit
		a.party.append(slot)
	var m := _map([a])
	run.set_accepted(a, true)
	assert_eq(m.get_node("%PlaceName").text.replace("\n", " "), "장소 A")
	assert_eq(m.get_node("%RequestTitle").text, "제목 A")
	assert_eq(m.get_node("%Difficulty").value, 2.0)
	assert_eq(m.get_node("%Weather").names(), ["비"])
	assert_string_contains(m.get_node("%Reward").text, "[b]320[/b]")
	var faces: Array = m.get_node("%Faces").get_children().filter(func(f): return f.visible)
	assert_eq(faces.map(func(f): return f.data), [HONGYEON, SERIAN])
	assert_eq(faces[0].tooltip_text, HONGYEON.loc_name())


# 붉은 실이 쪽지의 핀에서 고른 장소까지 이어진다
func test_thread_leads_to_the_selected_place():
	var list: Array[RequestData] = [_req("A", Vector2(0.2, 0.2)), _req("B", Vector2(0.7, 0.7))]
	var m := _map(list)
	run.set_accepted(list[0], true)
	run.set_accepted(list[1], true)
	for r in list:
		m.select(r)
		var thread: RedThread = m.get_node("%Thread")
		var end: Vector2 = thread.get_global_transform() * thread.to
		var point: Vector2 = m.get_node("%MapArea").get_global_transform() * _place(m, r).point
		assert_almost_eq(end.x, point.x, 6.0)
		assert_lt(end.y, point.y, "등불의 위쪽에 묶인다")


# --- 놓이는 자리 ---

func test_places_on_the_same_spot_do_not_overlap():
	var list: Array[RequestData] = [_req("A"), _req("B")]
	var m := _map(list)
	run.set_accepted(list[0], true)
	run.set_accepted(list[1], true)
	await wait_physics_frames(2)
	assert_false(m.places[0].marks_rect().intersects(m.places[1].marks_rect()))


# 이름이 길어도 지도 밖으로 나가지 않는다
func test_long_names_stay_on_the_map():
	var a := _req("A", Vector2(0.95, 0.5))
	a.region_loc = {"ko": "서부 · 아주 멀고도 먼 이름이 긴 곳"}
	var b := _req("B", Vector2(0.05, 0.5))
	b.region_loc = {"ko": "동부 · 아주 멀고도 먼 이름이 긴 곳"}
	var m := _map([a, b])
	run.set_accepted(a, true)
	await wait_physics_frames(2)
	var area := Rect2(Vector2.ZERO, m.get_node("%MapArea").size)
	for p in m.places:
		assert_true(area.encloses(p.marks_rect()), "%s 가 %s 안" % [p.marks_rect(), area])


# --- 진입 ---

func test_enter_starts_request():
	var a := _req("A")
	var m := _map([a])
	run.set_accepted(a, true)
	m.get_node("%EnterButton").pressed.emit()
	assert_true(run.is_active())
	assert_same(run.current_request, a)


# 첫 원정은 게시판에 없는 의뢰라, 수락하기 전에는 지도에도 없다
func test_first_expedition_is_hidden_until_accepted():
	var first: RequestData = StageRun.first_request()
	var m: VoidMap = SCENE.instantiate()
	add_child_autofree(m)
	var known := func() -> bool: return m.places.any(func(p): return p.request.code == first.code)
	m.show_area(true)
	assert_false(known.call())
	StageRun.set_accepted(first, true)
	var shown: bool = known.call()
	var photo: Texture2D = m.get_node("%Photo").picture
	StageRun.set_accepted(first, false)
	assert_true(shown)
	assert_not_null(photo, "첫 원정에도 사진이 있다")
