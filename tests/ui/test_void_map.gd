extends GutTest
# 공허 지도 (2026-12-03): 수락한 의뢰만 핀, 선택·키 이동, 정보 글, 진입, 빈 안내, 겹친 핀 내리기.

const SCENE := "res://Scenes/ui/office_screen/void_map.tscn"
const RUN_SCRIPT := preload("res://Scripts/stage/stage_run.gd")

var run: Node

func _req(code: String, pos := Vector2(0.5, 0.5)) -> RequestData:
	var r := RequestData.new()
	r.code = code
	r.title_loc = {"ko": "제목 " + code}
	r.title_loc = {"ko": "제목 " + code}
	r.region_loc = {"ko": "지역 " + code}
	r.map_position = pos
	return r

func _map(list: Array[RequestData]) -> VoidMap:
	var m: VoidMap = load(SCENE).instantiate()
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

func test_empty_hint_when_nothing_accepted():
	var m := _map([_req("A"), _req("B")])
	assert_eq(m.pins.size(), 0)
	assert_true(m.get_node("%EmptyHint").visible)
	assert_false(m.get_node("%Info").visible)
	m.enter()  # 아무 일 없음

func test_accepting_adds_pin_and_selects_it():
	var list: Array[RequestData] = [_req("A", Vector2(0.2, 0.3)), _req("B")]
	var m := _map(list)
	run.set_accepted(list[0], true)
	assert_eq(m.pins, [list[0]])
	assert_eq(m._pin_nodes.size(), 1)
	assert_eq(m._pin_nodes[0].text, "제목 A")
	assert_eq(m.selected, list[0])
	assert_eq(m.get_node("%InfoRegion").text, "지역 A")
	assert_false(m.get_node("%EmptyHint").visible)
	assert_false(m.get_node("%PinTemplate").visible)

func test_keys_and_focus_select_pins():
	var list: Array[RequestData] = [_req("A"), _req("B"), _req("C")]
	var m := _map(list)
	run.set_accepted(list[0], true)
	run.set_accepted(list[2], true)
	assert_eq(m.selected.code, "A")
	m._unhandled_input(_key(KEY_S))
	assert_eq(m.selected.code, "C")
	m.focus(list[1])
	assert_eq(m.selected.code, "C", "수락 안 한 의뢰는 고르지 않음")
	m.focus(list[0])
	assert_eq(m.selected.code, "A")

func test_enter_starts_request():
	var list: Array[RequestData] = [_req("A")]
	var m := _map(list)
	run.set_accepted(list[0], true)
	m.get_node("%EnterButton").pressed.emit()
	assert_true(run.is_active())
	assert_eq(run.current_request, list[0])

func test_pins_on_same_spot_do_not_overlap():
	var list: Array[RequestData] = [_req("A"), _req("B")]
	var m := _map(list)
	run.set_accepted(list[0], true)
	run.set_accepted(list[1], true)
	assert_false(m._pin_nodes[0].get_rect().intersects(m._pin_nodes[1].get_rect()))
