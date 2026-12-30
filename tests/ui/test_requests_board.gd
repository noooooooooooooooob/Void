extends GutTest
# 의뢰 게시판 (나무 보드에 꽂힌 쪽지, 2026-12-30): 처음 선택, 종류 탭·수락 보기·정렬, 잠긴 의뢰, 글쇠, 수락 도장, 끝낸 의뢰, 의뢰서 내용.

const SCENE := preload("res://Scenes/ui/office_screen/requests_board.tscn")
const RUN_SCRIPT := preload("res://Scripts/stage/stage_run.gd")

var run: Node


func _req(code: String, kind := RequestData.Kind.REPEAT, chapter := 0, urgent := false, locked := false) -> RequestData:
	var r := RequestData.new()
	r.code = code
	r.title_loc = {"ko": "제목 " + code}
	r.kind = kind
	r.chapter = chapter
	r.urgent = urgent
	r.locked = locked
	r.client_loc = {"ko": "의뢰인 " + code}
	r.quote_loc = {"ko": "“말 %s”" % code}
	r.region_loc = {"ko": "남부 · 항구"}
	r.reward_text_loc = {"ko": "자금 320 · 카드 팩 ×1"}
	r.unlock_hint_loc = {"ko": "3장 완료 후 해금"}
	r.objectives_loc = [{"ko": "목표 1"}, {"ko": "목표 2"}]
	return r


# 급한 본편 A, 반복 B·C, 잠긴 본편 D
func _list() -> Array[RequestData]:
	return [
		_req("C"),
		_req("D", RequestData.Kind.MAIN, 4, false, true),
		_req("A", RequestData.Kind.MAIN, 3, true),
		_req("B"),
	]


func _many(count: int) -> Array[RequestData]:
	var list: Array[RequestData] = []
	for i in count:
		list.append(_req("R%02d" % i))
	return list


func _board(list := _list()) -> RequestsBoard:
	var b: RequestsBoard = SCENE.instantiate()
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
	return list.map(func(r: RequestData): return r.code)


func _tab_texts(b: RequestsBoard) -> Array:
	return b.get_node("%Tabs").get_children().map(func(t: Button): return t.text)


# --- 보드 틀 ---

func test_board_is_an_office_panel_with_tags_beside_its_title():
	var b := _board()
	assert_true(b is OfficePanel)
	assert_eq(b.get_node("%Title").text, "UI_OFFICE_MENU_REQUESTS")
	assert_false(b.get_node("%Note").visible, "'준비 중' 쪽지는 없다")
	for part in ["%Tabs", "%ShowTag", "%SortTag"]:
		assert_true(b.get_node("%Head").is_ancestor_of(b.get_node(part)), "%s 는 이름판 옆 (제목이 길어져도 안 겹침)" % part)
	watch_signals(b)
	b.get_node("%CloseButton").pressed.emit()
	assert_signal_emitted(b, "close_requested")


func test_loads_sample_requests_from_folder():
	var b: RequestsBoard = SCENE.instantiate()
	add_child_autofree(b)
	assert_eq(b.requests.size(), 8)
	assert_eq(b.selected.code, "REQ-0312")
	for r in b.requests:
		assert_not_null(r.photo, r.code + " 의뢰서 사진")
		assert_not_null(r.note_photo, r.code + " 쪽지 사진")


# --- 쪽지 ---

func test_notes_in_board_order_and_first_selected():
	var b := _board()
	assert_eq(_codes(b.visible_requests()), ["A", "B", "C", "D"])
	assert_eq(b.selected.code, "A")
	assert_eq(b.notes.size(), 4)
	assert_true(b.notes[0].selected)
	assert_false(b.notes[1].selected)


func test_notes_hang_three_in_a_row_and_the_pattern_repeats():
	var b := _board(_many(20))
	assert_eq(b.notes.size(), 20)
	for i in 6:
		assert_almost_eq(b.notes[i].position.y, b.notes[i / 3 * 3].position.y, 15.0, "쪽지 %d 는 같은 줄" % i)
	assert_gt(b.notes[1].position.x, b.notes[0].position.x + b.notes[0].size.x)
	assert_eq(b.notes[9].position - b.notes[0].position, Vector2(0, b.row_height * 3), "넷째 줄부터는 첫 줄과 같은 자리")
	assert_eq(b.notes[19].position - b.notes[1].position, Vector2(0, b.row_height * 6))


func test_scroll_bar_only_when_the_notes_do_not_fit():
	var b := _board(_many(8))
	await wait_physics_frames(2)
	var bar: ScrollBar = b.get_node("%CardScroll").get_v_scroll_bar()
	assert_false(bar.visible, "여덟 장은 한눈에")
	assert_true(b.get_node("%Scrap").visible, "빈자리에는 누가 떼어 간 종잇조각")
	b.set_requests(_many(20))
	await wait_physics_frames(2)
	assert_true(bar.visible)
	assert_false(b.get_node("%Scrap").visible)


func test_note_click_selects():
	var b := _board()
	b.notes[2].pressed.emit()
	assert_eq(b.selected.code, "C")
	assert_true(b.notes[2].selected)
	assert_false(b.notes[0].selected)


func test_locked_note_cannot_be_picked():
	var b := _board()
	var note := b.notes[3]
	assert_true(note.disabled)
	b.select(b.requests[3])
	assert_eq(b.selected.code, "A")
	assert_true(note.get_node("%Locked").visible)
	assert_false(note.get_node("%Open").visible, "사진도 보상도 안 보인다")
	assert_eq(note.get_node("%LockedTitle").text.replace("\n", " "), "제목 D")
	assert_eq(note.get_node("%LockedHint").text, "3장 완료 후 해금")


func test_note_shows_photo_title_difficulty_and_money():
	var r := _req("M")
	r.title_loc = {"ko": "산 신사의 끊긴 종소리"}
	r.difficulty = 2
	r.note_photo = PlaceholderTexture2D.new()
	var note: RequestCard = _board([r] as Array[RequestData]).notes[0]
	assert_same(note.get_node("%Photo").picture, r.note_photo)
	assert_eq(note.get_node("%Title").text, "산 신사의\n끊긴 종소리", "두 줄이 고르게")
	assert_eq(note.get_node("%Difficulty").value, 2.0)
	assert_eq(note.get_node("%Money").text, "자금 320", "보상 글의 첫 토막")


func test_urgent_label_goes_away_once_accepted():
	var b := _board()
	assert_true(b.notes[0].get_node("%Urgent").visible)
	assert_false(b.notes[1].get_node("%Urgent").visible)
	b.accept()
	assert_false(b.notes[0].get_node("%Urgent").visible)


func test_note_outline_tells_selected_from_hovered():
	var b := _board()
	var note := b.notes[1]
	var paper: TextureRect = note.get_node("%Paper")
	var flat := paper.global_position.y
	assert_null(paper.material)
	note.mouse_entered.emit()
	assert_same(paper.material, note.hover_edge)
	assert_eq(paper.global_position.y, flat - UiInk.DOT, "올리면 한 점 떠오른다")
	note.pressed.emit()
	assert_same(paper.material, note.selected_edge)
	note.mouse_exited.emit()
	assert_same(paper.material, note.selected_edge)
	b.select(b.requests[2])
	assert_null(paper.material)
	b.notes[3].mouse_entered.emit()
	assert_null(b.notes[3].get_node("%Paper").material, "잠긴 쪽지는 반응하지 않는다")


# --- 탭·보기·정렬 ---

func test_tabs_show_counts_and_filter():
	var list := _list()
	list.append(_req("S", RequestData.Kind.SIDE))
	var b := _board(list)
	assert_eq(_tab_texts(b), ["전체 5", "본편 2", "사이드 1", "반복 2"])
	b.get_node("%Tabs").get_child(3).pressed.emit()
	assert_eq(_codes(b.visible_requests()), ["B", "C"])
	assert_eq(b.notes.size(), 2)
	assert_eq(b.selected.code, "B", "고른 의뢰가 걸러지면 첫 의뢰")
	b.get_node("%Tabs").get_child(2).pressed.emit()
	assert_eq(_codes(b.visible_requests()), ["S"])


func test_filter_keeps_selection_when_still_visible():
	var b := _board()
	b.select(b.requests[2])  # C
	b.set_filter(RequestData.Filter.REPEAT)
	assert_eq(b.selected.code, "C")


func test_show_tag_cycles_all_accepted_not_accepted():
	var b := _board()
	b.select(b.requests[1])  # B
	b.accept()
	var tag: Button = b.get_node("%ShowTag")
	assert_eq(tag.text, "보기: 모두")
	tag.pressed.emit()
	assert_eq(tag.text, "보기: 수락함")
	assert_eq(_codes(b.visible_requests()), ["B"])
	tag.pressed.emit()
	assert_eq(tag.text, "보기: 미수락")
	assert_eq(_codes(b.visible_requests()), ["A", "C", "D"])
	tag.pressed.emit()
	assert_eq(b.view, RequestData.Show.ALL)


func test_sort_tag_cycles():
	var b := _board()
	b.requests[2].difficulty = 3  # C
	var tag: Button = b.get_node("%SortTag")
	tag.pressed.emit()
	assert_eq(b.sort, RequestData.Sort.DIFFICULTY)
	assert_eq(tag.text, "정렬: 난이도")
	assert_eq(_codes(b.visible_requests())[0], "C")
	for i in 3:
		tag.pressed.emit()
	assert_eq(b.sort, RequestData.Sort.DEFAULT, "한 바퀴 돌면 기본")


func test_empty_view_says_so():
	var b := _board()
	assert_false(b.get_node("%EmptyHint").visible)
	b.set_view(RequestData.Show.ACCEPTED)
	assert_eq(b.notes.size(), 0)
	assert_null(b.selected)
	assert_true(b.get_node("%EmptyHint").visible)
	assert_false(b.get_node("%Detail").visible)
	for button in ["%AcceptButton", "%MapButton", "%CancelTag"]:
		assert_false(b.get_node(button).visible, button)


# --- 글쇠 ---

func test_arrow_keys_move_over_the_grid():
	var b := _board(_many(8))
	for step in [[KEY_RIGHT, "R01"], [KEY_DOWN, "R04"], [KEY_A, "R03"], [KEY_W, "R00"], [KEY_UP, "R00"], [KEY_LEFT, "R00"], [KEY_S, "R03"], [KEY_D, "R04"]]:
		b._unhandled_input(_key(step[0]))
		assert_eq(b.selected.code, step[1], OS.get_keycode_string(step[0]))


func test_keys_skip_locked_and_stop_at_the_end():
	var b := _board()  # A B C / D(잠김)
	b._unhandled_input(_key(KEY_S))
	assert_eq(b.selected.code, "A", "아래에는 잠긴 D 뿐")
	for i in 5:
		b._unhandled_input(_key(KEY_D))
	assert_eq(b.selected.code, "C")


func test_keys_scroll_to_the_selected_note():
	var b := _board(_many(20))
	await wait_physics_frames(2)
	for i in 5:
		b._unhandled_input(_key(KEY_S))
	await wait_physics_frames(2)
	assert_eq(b.selected.code, "R15")
	assert_gt(b.get_node("%CardScroll").scroll_vertical, 0)


func test_keys_ignored_when_hidden():
	var b := _board()
	b.visible = false
	b._unhandled_input(_key(KEY_D))
	assert_eq(b.selected.code, "A")


# --- 수락 ---

func test_enter_accepts_and_enter_again_goes_to_the_map():
	var b := _board()
	watch_signals(b)
	assert_true(b.get_node("%AcceptButton").visible)
	assert_false(b.get_node("%MapButton").visible)
	b._unhandled_input(_key(KEY_E))
	assert_eq(Array(run.accepted_codes), ["A"])
	assert_true(b.notes[0].get_node("%AcceptedStamp").visible, "쪽지의 도장")
	assert_false(b.notes[0].get_node("%Money").visible, "도장 자리의 보상 글은 비킨다")
	assert_true(b.get_node("%AcceptStamp").visible, "의뢰서의 큰 도장")
	assert_false(b.get_node("%AcceptButton").visible)
	assert_true(b.get_node("%MapButton").visible)
	assert_signal_not_emitted(b, "map_requested")
	b._unhandled_input(_key(KEY_E))
	assert_signal_emitted_with_parameters(b, "map_requested", [b.selected])


func test_cancel_tag_takes_the_stamp_back():
	var b := _board()
	assert_false(b.get_node("%CancelTag").visible)
	b.get_node("%AcceptButton").pressed.emit()
	assert_true(b.get_node("%CancelTag").visible)
	b.get_node("%CancelTag").pressed.emit()
	assert_eq(Array(run.accepted_codes), [])
	assert_false(b.notes[0].get_node("%AcceptedStamp").visible)
	assert_false(b.get_node("%AcceptStamp").visible)
	assert_true(b.get_node("%AcceptButton").visible)


# 누른 순간 쪽지가 자리를 바꾸면 무엇을 수락했는지 놓친다. 수락한 의뢰는 다음에 보드를 열 때 맨 앞으로 간다
func test_accepted_note_stays_until_the_board_opens_again():
	var b := _board()
	b.select(b.requests[2])  # C
	b.accept()
	assert_eq(_codes(b.visible_requests()), ["A", "B", "C", "D"])
	assert_true(b.notes[2].selected)
	b.close()
	b.open()
	assert_eq(_codes(b.visible_requests()), ["C", "A", "B", "D"])
	assert_eq(b.selected.code, "C", "고른 의뢰는 그대로")
	assert_true(b.notes[0].get_node("%AcceptedStamp").visible)


func test_board_opens_at_the_top():
	var b := _board(_many(20))
	await wait_physics_frames(2)
	b.select(b.visible_requests()[19])
	await wait_physics_frames(2)
	assert_gt(b.get_node("%CardScroll").scroll_vertical, 0)
	b.accept()
	b.close()
	b.open()
	await wait_physics_frames(2)
	assert_eq(b.get_node("%CardScroll").scroll_vertical, 0, "수락해서 맨 앞으로 온 쪽지가 보인다")


# --- 끝낸 의뢰 ---

func test_finished_request_is_stamped_and_can_be_taken_again():
	var b := _board()
	run.start_request(b.requests[1], 3)  # B
	run.finish_run()
	b.open()
	b.select(b.requests[1])
	var note := b.notes[1]
	assert_true(note.get_node("%DoneStamp").visible)
	assert_false(note.get_node("%Money").visible)
	assert_true(note.get_node("%Photo").washed, "사진이 바랜다")
	assert_true(b.get_node("%DoneStamp").visible)
	assert_eq(b.get_node("%AcceptButton").text, "UI_BOARD_AGAIN")
	for goal in b.get_node("%Goals").get_children():
		assert_true(goal.get_node("Box/Check").visible, "끝낸 의뢰의 목표에는 체크")
	b.accept()
	assert_true(note.get_node("%AcceptedStamp").visible, "다시 수락하면 수락 도장이 이긴다")
	assert_false(note.get_node("%DoneStamp").visible)


# --- 의뢰서 ---

func test_detail_shows_selected_request():
	var b := _board()
	assert_eq(b.get_node("%DetailTitle").text.replace("\n", " "), "제목 A")
	assert_eq(b.get_node("%KindLine").text, "본편 3장 · 남부 · 항구")
	assert_eq(b.get_node("%Number").text, "A")
	assert_eq(b.get_node("%Quote").get_parsed_text().replace("\u2060\u00a0", " ").replace("\u00a0", " "), "“말 A” - 의뢰인 A")
	assert_eq(b.get_node("%Reward").get_parsed_text(), "자금 320 · 카드 팩 ×1")
	assert_string_contains(b.get_node("%Reward").text, "[b]320[/b]")
	assert_true(b.get_node("%UrgentStamp").visible)
	assert_eq(_goal_texts(b), ["목표 1", "목표 2"])
	assert_false(b.get_node("%Goals").get_child(0).get_node("Box/Check").visible)
	b.select(b.requests[1])  # B
	assert_eq(b.get_node("%KindLine").text, "반복 · 남부 · 항구")
	assert_false(b.get_node("%UrgentStamp").visible)


func _goal_texts(b: RequestsBoard) -> Array:
	return b.get_node("%Goals").get_children().map(func(g: Node): return g.get_node("Text").text)


# 등급과 적 이름은 종이에 적지 않고 마우스를 올리면 알려 준다
func test_rank_and_enemies_are_tooltips():
	var r := _req("T")
	r.rank_loc = {"ko": "4급 이상"}
	r.enemies_loc = {"ko": "원령 무녀 · 종이 등롱 요괴"}
	var b := _board([r] as Array[RequestData])
	assert_eq(b.get_node("%Photo").tooltip_text, "원령 무녀 · 종이 등롱 요괴")
	assert_string_contains(b.get_node("%Difficulty").tooltip_text, "4급 이상")


# 날씨 줄 (2026-12-27): 나올 수 있는 날씨마다 기호와 이름, 없으면 "없음"
func test_detail_lists_weathers():
	var with := _req("W")
	with.weathers = [load("res://weather/clear.tres"), load("res://weather/rain.tres"), load("res://weather/fog.tres")]
	var without := _req("X")
	var b := _board([with, without] as Array[RequestData])
	b.select(with)
	var row: WeatherRow = b.get_node("%Weather")
	assert_eq(row.names(), ["맑음", "비", "안개"])
	assert_string_contains(row.get_child(1).tooltip_text, "비: 모든 유닛 공격력 −10%")
	b.select(without)
	assert_eq(row.names(), ["없음"])


# 의뢰인의 말이 길면 사진이 줄어서 목표까지 종이 안에 들어온다
func test_long_words_shrink_the_photo_and_stay_on_the_paper():
	var short := _req("S1")
	var long := _req("S2")
	long.quote_loc = {"ko": "“" + "밤마다 하수구에서 기름 같은 게 올라와요. ".repeat(4) + "”"}
	long.objectives_loc = [{"ko": "하수도 입구 조사"}, {"ko": "공허 균열 발견"}, {"ko": "핵 회수 및 정화"}, {"ko": "탈출 후 감독관에게 보고"}]
	var b := _board([short, long] as Array[RequestData])
	await wait_physics_frames(3)
	var photo: Control = b.get_node("%Photo")
	var tall := photo.size.y
	b.select(long)
	await wait_physics_frames(3)
	assert_lt(photo.size.y, tall)
	assert_gte(photo.size.y, 120.0, "사진이 없어지지는 않는다")
	var goals: Control = b.get_node("%Goals")
	assert_lte(goals.get_global_rect().end.y, b.get_node("%Sheet").get_global_rect().end.y - 24.0, "종이 아래 끝 안쪽")


# 번역 등으로 글이 종이보다 길어지면 의뢰서 안에서 굴린다 (버튼 위로 넘쳐 나오지 않게)
func test_too_long_words_scroll_inside_the_paper():
	var long := _req("S3")
	long.quote_loc = {"ko": "“" + "밤마다 하수구에서 기름 같은 게 올라와요. ".repeat(20) + "”"}
	var b := _board([long] as Array[RequestData])
	await wait_physics_frames(3)
	var scroll: ScrollContainer = b.get_node("%DetailScroll")
	assert_true(scroll.get_v_scroll_bar().visible)
	assert_lte(scroll.get_global_rect().end.y, b.get_node("%Sheet").get_global_rect().end.y)
	b.set_requests([_req("S4")] as Array[RequestData])
	await wait_physics_frames(3)
	assert_false(scroll.get_v_scroll_bar().visible, "짧으면 막대가 없다")


# 버튼 글이 길면 왼쪽으로 자란다 (보드 밖으로 나가지 않게)
func test_long_button_words_grow_to_the_left():
	var b := _board()
	await wait_physics_frames(2)
	for n in ["%AcceptButton", "%MapButton"]:
		var button: Button = b.get_node(n)
		var right := button.get_rect().end.x
		button.text = "아주 긴 말이 적힌 버튼은 어떻게 될까"
		await wait_physics_frames(2)
		assert_almost_eq(button.get_rect().end.x, right, 1.0, n)
