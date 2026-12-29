extends GutTest
# 의뢰 게시판 (메일함식, 2026-12-03): 처음 선택, 종류 탭·수락 보기·정렬, 잠김 건너뛰기, 키 이동, 수락 켜고 끄기, 지도 시그널, 자세히 글.

const SCENE := "res://Scenes/ui/office_screen/requests_board.tscn"

func _req(code: String, kind := RequestData.Kind.REPEAT, chapter := 0, urgent := false, locked := false) -> RequestData:
	var r := RequestData.new()
	r.code = code
	r.title_loc = {"ko": "제목 " + code}
	r.title_loc = {"ko": "제목 " + code}
	r.kind = kind
	r.chapter = chapter
	r.urgent = urgent
	r.locked = locked
	r.client_loc = {"ko": "의뢰인 " + code}
	r.objectives_loc = [{"ko": "목표 1"}, {"ko": "목표 2"}]
	return r

# 긴급 본편 A, 반복 B·C, 잠긴 본편 D
func _list() -> Array[RequestData]:
	return [
		_req("C"),
		_req("D", RequestData.Kind.MAIN, 4, false, true),
		_req("A", RequestData.Kind.MAIN, 3, true),
		_req("B"),
	]

const RUN_SCRIPT := preload("res://Scripts/stage/stage_run.gd")

var run: Node

func _board(list := _list()) -> RequestsBoard:
	var b: RequestsBoard = load(SCENE).instantiate()
	add_child_autofree(b)
	run = autofree(RUN_SCRIPT.new())
	b.set_run(run)
	b.set_requests(list)
	return b

func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	return e

func _codes(list: Array[RequestData]) -> Array:
	var out := []
	for r in list:
		out.append(r.code)
	return out

func test_loads_sample_requests_from_folder():
	var b: RequestsBoard = load(SCENE).instantiate()
	add_child_autofree(b)
	assert_eq(b.requests.size(), 8)
	assert_eq(b.selected.code, "REQ-0312")

func test_cards_in_board_order_and_first_selected():
	var b := _board()
	assert_eq(_codes(b.visible_requests()), ["A", "B", "C", "D"])
	assert_eq(b.selected.code, "A")
	assert_eq(b._cards.size(), 4)
	assert_true(b._cards[0].selected)
	assert_false(b._cards[1].selected)

func test_filter_repeat_shows_only_repeat_and_reselects():
	var b := _board()
	b.set_filter(RequestData.Filter.REPEAT)
	assert_eq(_codes(b.visible_requests()), ["B", "C"])
	assert_eq(b._cards.size(), 2)
	assert_eq(b.selected.code, "B")

func test_filter_keeps_selection_when_still_visible():
	var b := _board()
	b.select(b.requests[2])  # C
	b.set_filter(RequestData.Filter.REPEAT)
	assert_eq(b.selected.code, "C")

func test_chip_texts():
	var b := _board()
	var labels := []
	for chip in b.get_node("%Filters").get_children():
		labels.append(chip.get_child(0).text)
	assert_eq(labels, ["전체 4", "본편", "사이드", "반복"])

func test_locked_cannot_be_selected():
	var b := _board()
	b.select(b.requests[3])  # D (잠김)
	assert_eq(b.selected.code, "A")

func test_card_click_selects():
	var b := _board()
	b._cards[2].pressed.emit()
	assert_eq(b.selected.code, "C")
	assert_true(b._cards[2].selected)

func test_keys_move_and_skip_locked_and_stop_at_ends():
	var b := _board()
	b._unhandled_input(_key(KEY_S))
	assert_eq(b.selected.code, "B")
	b._unhandled_input(_key(KEY_DOWN))
	assert_eq(b.selected.code, "C")
	b._unhandled_input(_key(KEY_S))
	assert_eq(b.selected.code, "C", "잠긴 D 는 건너뛰고 끝에서 멈춤")
	b._unhandled_input(_key(KEY_W))
	assert_eq(b.selected.code, "B")
	b.move_selection(-1)
	b.move_selection(-1)
	assert_eq(b.selected.code, "A", "위 끝에서 멈춤")

func test_accept_key_toggles_accepted_mark():
	var b := _board()
	b._unhandled_input(_key(KEY_E))
	assert_eq(Array(run.accepted_codes), ["A"])
	assert_true(b._cards[0].get_node("%AcceptedTag").visible, "수락 꼬리표")
	assert_eq(b.get_node("%AcceptButton/Label").text, "수락 취소")
	b._unhandled_input(_key(KEY_E))
	assert_eq(Array(run.accepted_codes), [])
	assert_eq(b.get_node("%AcceptButton/Label").text, "의뢰 수락")

func test_accepted_come_first_and_stay_selected():
	var b := _board()
	b.select(b.requests[2])  # C
	b.accept()
	assert_eq(_codes(b.visible_requests()), ["C", "A", "B", "D"])
	assert_eq(b.selected.code, "C")
	assert_true(b._cards[0].get_node("%AcceptedBar").visible)
	assert_false(b._cards[1].get_node("%AcceptedBar").visible)

func _many() -> Array[RequestData]:
	var list: Array[RequestData] = []
	for i in 20:
		list.append(_req("R%02d" % i))
	return list

func test_accept_scrolls_to_accepted_card_at_top():
	# 수락하면 그 의뢰가 맨 앞으로 가므로 목록은 맨 위가 보여야 한다 (예전: 맨 아래로 굴러감)
	var b := _board(_many())
	var scroll: ScrollContainer = b.get_node("%CardScroll")
	await wait_frames(3)
	b.select(b.visible_requests()[15])
	await wait_frames(3)
	assert_gt(scroll.scroll_vertical, 0, "아래 의뢰를 고르면 내려감")
	b.accept()
	await wait_frames(3)
	assert_eq(b.visible_requests()[0].code, "R15")
	assert_eq(scroll.scroll_vertical, 0)

func test_accept_first_card_stays_at_top():
	var b := _board(_many())
	var scroll: ScrollContainer = b.get_node("%CardScroll")
	await wait_frames(3)
	b.accept()
	await wait_frames(3)
	assert_eq(scroll.scroll_vertical, 0)

func test_view_accepted_and_not_accepted():
	var b := _board()
	b.select(b.requests[1])  # B
	b.accept()
	b.set_view(RequestData.Show.ACCEPTED)
	assert_eq(_codes(b.visible_requests()), ["B"])
	b.set_view(RequestData.Show.NOT_ACCEPTED)
	assert_eq(_codes(b.visible_requests()), ["A", "C", "D"])
	var texts := []
	for btn in b.get_node("%ShowButtons").get_children():
		texts.append(btn.text)
	assert_eq(texts, ["모두 4", "수락함 1", "미수락 3"])
	assert_true(b.get_node("%ShowButtons").get_child(2).button_pressed)

func test_sort_button_cycles():
	var b := _board()
	b.requests[2].difficulty = 3  # C
	b.get_node("%SortButton").pressed.emit()
	assert_eq(b.sort, RequestData.Sort.DIFFICULTY)
	assert_eq(b.get_node("%SortButton").text, "정렬: 난이도  ▾")
	assert_eq(_codes(b.visible_requests())[0], "C")
	for i in 3:
		b.get_node("%SortButton").pressed.emit()
	assert_eq(b.sort, RequestData.Sort.DEFAULT, "한 바퀴 돌면 기본")

func test_side_filter():
	var side := _req("S", RequestData.Kind.SIDE)
	var list := _list()
	list.append(side)
	var b := _board(list)
	b.set_filter(RequestData.Filter.SIDE)
	assert_eq(_codes(b.visible_requests()), ["S"])
	assert_eq(b._cards[0].get_node("%ChipLabel").text, "사이드")

func test_cards_sit_in_scroll():
	var b := _board()
	assert_true(b.get_node("%CardScroll") is ScrollContainer)
	assert_true(b.get_node("%CardScroll").is_ancestor_of(b._cards[0]))

func test_map_button_sends_selected():
	var b := _board()
	watch_signals(b)
	b.get_node("%MapButton").pressed.emit()
	assert_signal_emitted_with_parameters(b, "map_requested", [b.selected])

func test_detail_shows_selected_request():
	var b := _board()
	assert_eq(b.get_node("%ChapterLine").text, "CHAPTER 03  —  MAIN STORY")
	assert_eq(b.get_node("%DetailTitle").text, "제목 A")
	assert_eq(b.get_node("%ClientKo").text, "의뢰인 A")
	assert_true(b.get_node("%Stamp").visible, "긴급 도장")
	assert_true(b.get_node("%PortraitHint").visible, "초상 없음 → 안내 글")
	assert_eq(b._objective_rows.size(), 2)
	assert_eq(b._objective_rows[1].get_node("Text").text, "목표 2")
	b.select(b.requests[1])  # B
	assert_eq(b.get_node("%ChapterLine").text, "REPEATABLE  —  SIDE REQUEST")
	assert_false(b.get_node("%Stamp").visible)
	assert_false(b.get_node("%ObjectiveTemplate").visible)

func test_keys_ignored_when_hidden():
	var b := _board()
	b.visible = false
	b._unhandled_input(_key(KEY_S))
	assert_eq(b.selected.code, "A")

func test_card_shapes():
	var b := _board()
	var urgent: RequestCard = b._cards[0]
	assert_eq(urgent.get_node("%ChipLabel").text, "긴급")
	assert_eq(urgent.get_node("%Title").text, "3장 · 제목 A")
	assert_true(urgent.get_node("%PlateSelected").visible)
	var rep: RequestCard = b._cards[1]
	assert_eq(rep.get_node("%ChipLabel").text, "반복")
	assert_true(rep.get_node("%Plate").visible)
	var locked: RequestCard = b._cards[3]
	assert_true(locked.get_node("%PlateLocked").visible)
	assert_false(locked.get_node("%Title").visible)
	assert_eq(locked.size.y, 92.0)

# 날씨 줄 (2026-12-27): 나올 수 있는 날씨 목록, 날씨가 없는 의뢰면 줄째로 숨김
func test_detail_lists_weathers():
	var with := _req("W")
	with.weathers = [load("res://weather/clear.tres"), load("res://weather/rain.tres"), load("res://weather/fog.tres")]
	var without := _req("X")
	var b := _board([with, without] as Array[RequestData])
	b.select(with)
	assert_eq(b.get_node("%Weather").text, "맑음 · 비 · 안개")
	assert_string_contains(b.get_node("%Weather").tooltip_text, "비: 모든 유닛 공격력 −10%")
	for n in ["%Weather", "%WeatherKey", "%WeatherLine"]:
		assert_true(b.get_node(n).visible, n)
	b.select(without)
	for n in ["%Weather", "%WeatherKey", "%WeatherLine"]:
		assert_false(b.get_node(n).visible, n)
