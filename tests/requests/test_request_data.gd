extends GutTest
# 의뢰 데이터: 카드 제목·장 줄, 게시판 정렬, 필터, 고를 수 있는지.

func _req(code: String, kind := RequestData.Kind.REPEAT, chapter := 0, urgent := false, locked := false) -> RequestData:
	var r := RequestData.new()
	r.code = code
	r.title_loc = {"ko": "제목 " + code}
	r.kind = kind
	r.chapter = chapter
	r.urgent = urgent
	r.locked = locked
	return r

func _codes(list: Array[RequestData]) -> Array:
	var out := []
	for r in list:
		out.append(r.code)
	return out

func test_card_title_has_chapter_only_for_main():
	var main := _req("A", RequestData.Kind.MAIN, 3)
	main.title_loc = {"ko": "하수도에서 올라온 검은 것"}
	assert_eq(main.card_title(), tr("UI_REQ_CARD_TITLE").format({"chapter": 3, "title": "하수도에서 올라온 검은 것"}))
	var rep := _req("B")
	rep.title_loc = {"ko": "남부 항구 창고 청소"}
	assert_eq(rep.card_title(), "남부 항구 창고 청소")

func test_chapter_line():
	assert_eq(_req("A", RequestData.Kind.MAIN, 3).chapter_line(), "CHAPTER 03  —  MAIN STORY")
	assert_eq(_req("B").chapter_line(), "REPEATABLE  —  SIDE REQUEST")

func test_selectable_unless_locked():
	assert_true(_req("A").is_selectable())
	assert_false(_req("B", RequestData.Kind.MAIN, 4, false, true).is_selectable())

func test_matches_filter():
	var main := _req("A", RequestData.Kind.MAIN, 3)
	var rep := _req("B")
	assert_true(main.matches(RequestData.Filter.ALL))
	assert_true(main.matches(RequestData.Filter.MAIN))
	assert_false(main.matches(RequestData.Filter.REPEAT))
	assert_true(rep.matches(RequestData.Filter.REPEAT))
	assert_false(rep.matches(RequestData.Filter.MAIN))

func test_sort_locked_last_urgent_first_main_before_repeat_then_code():
	var list: Array[RequestData] = [
		_req("REQ-0301"),
		_req("REQ-0400", RequestData.Kind.MAIN, 4, false, true),
		_req("REQ-0298"),
		_req("REQ-0350", RequestData.Kind.MAIN, 5),
		_req("REQ-0312", RequestData.Kind.MAIN, 3, true),
		_req("REQ-0320", RequestData.Kind.MAIN, 2),
	]
	var sorted := RequestData.sort_for_board(list)
	assert_eq(_codes(sorted), ["REQ-0312", "REQ-0320", "REQ-0350", "REQ-0298", "REQ-0301", "REQ-0400"])
	assert_eq(list.size(), 6, "원본 배열은 그대로")

func test_filtered_keeps_order():
	var list: Array[RequestData] = [_req("A", RequestData.Kind.MAIN, 1), _req("B"), _req("C")]
	assert_eq(_codes(RequestData.filtered(list, RequestData.Filter.REPEAT)), ["B", "C"])
	assert_eq(_codes(RequestData.filtered(list, RequestData.Filter.ALL)), ["A", "B", "C"])

func test_difficulty_clamped():
	var r := _req("A")
	r.difficulty = 7
	assert_eq(r.difficulty, 3)
	r.difficulty = 0
	assert_eq(r.difficulty, 1)

func test_load_all_from_dir():
	var list := RequestData.load_all("res://requests")
	assert_eq(list.size(), 8, "예시 의뢰 8개 (배경마다 하나)")
	assert_eq(list[0].code, "REQ-0312", "긴급 3장이 맨 앞")
	assert_true(list[list.size() - 1].locked, "잠긴 4장이 맨 뒤")

func test_example_requests_are_scattered_on_the_map():
	var seen := {}
	for r in RequestData.load_all("res://requests"):
		assert_false(seen.has(r.map_position), r.code + " 핀 자리가 겹침")
		seen[r.map_position] = true

func test_side_kind_filter_and_chapter_line():
	var side := _req("S", RequestData.Kind.SIDE)
	assert_true(side.matches(RequestData.Filter.SIDE))
	assert_false(side.matches(RequestData.Filter.REPEAT))
	assert_eq(side.chapter_line(), "ONE-OFF  —  SIDE REQUEST")

func test_default_sort_accepted_first_then_main_side_repeat():
	var list: Array[RequestData] = [_req("R1"), _req("S1", RequestData.Kind.SIDE), _req("M1", RequestData.Kind.MAIN, 1), _req("R2")]
	assert_eq(_codes(RequestData.sort_for_board(list)), ["M1", "S1", "R1", "R2"])
	assert_eq(_codes(RequestData.sort_for_board(list, PackedStringArray(["R2"]))), ["R2", "M1", "S1", "R1"])

func test_sort_by_difficulty_and_title_keep_accepted_first():
	var a := _req("A"); a.difficulty = 1; a.title_loc = {"ko": "다"}
	var b := _req("B"); b.difficulty = 3; b.title_loc = {"ko": "가"}
	var c := _req("C"); c.difficulty = 2; c.title_loc = {"ko": "나"}
	var list: Array[RequestData] = [a, b, c]
	assert_eq(_codes(RequestData.sort_for_board(list, PackedStringArray(), RequestData.Sort.DIFFICULTY)), ["B", "C", "A"])
	assert_eq(_codes(RequestData.sort_for_board(list, PackedStringArray(), RequestData.Sort.TITLE)), ["B", "C", "A"])
	assert_eq(_codes(RequestData.sort_for_board(list, PackedStringArray(["A"]), RequestData.Sort.DIFFICULTY)), ["A", "B", "C"])

func test_filtered_by_accepted_view():
	var list: Array[RequestData] = [_req("A"), _req("B"), _req("C")]
	var on := PackedStringArray(["B"])
	assert_eq(_codes(RequestData.filtered(list, RequestData.Filter.ALL, RequestData.Show.ACCEPTED, on)), ["B"])
	assert_eq(_codes(RequestData.filtered(list, RequestData.Filter.ALL, RequestData.Show.NOT_ACCEPTED, on)), ["A", "C"])

func test_title_sort_uses_locale():
	var saved := TranslationServer.get_locale()
	var a := _req("A"); a.title_loc = {"ko": "가", "en": "Zeta"}
	var b := _req("B"); b.title_loc = {"ko": "나", "en": "Alpha"}
	var list: Array[RequestData] = [a, b]
	TranslationServer.set_locale("ko")
	assert_eq(_codes(RequestData.sort_for_board(list, PackedStringArray(), RequestData.Sort.TITLE)), ["A", "B"])
	TranslationServer.set_locale("en")
	assert_eq(_codes(RequestData.sort_for_board(list, PackedStringArray(), RequestData.Sort.TITLE)), ["B", "A"])
	TranslationServer.set_locale(saved)


# 지역 글의 마지막 토막 = 장소 이름 ("북서부 · 산 신사" → "산 신사"). 쓰러졌을 때의 글에 쓴다 (2026-12-30)
func test_loc_place_is_last_part_of_region() -> void:
	var r := RequestData.new()
	r.region_loc = {"ko": "북서부 · 산 신사"}
	assert_eq(r.loc_place(), "산 신사")
	r.region_loc = {"ko": "균열"}
	assert_eq(r.loc_place(), "균열")
	r.region_loc = {}
	assert_eq(r.loc_place(), "")


# 의뢰서의 종류 줄 (2026-12-30): 본편은 장 번호까지, 지역이 없으면 종류만
func test_kind_line():
	var r := _req("A", RequestData.Kind.MAIN, 3)
	r.region_loc = {"ko": "북서부 · 산 신사"}
	assert_eq(r.kind_line(), "본편 3장 · 북서부 · 산 신사")
	assert_eq(_req("B").kind_line(), "반복")
	assert_eq(_req("S", RequestData.Kind.SIDE).kind_line(), "사이드")
	assert_eq(_req("M", RequestData.Kind.MAIN).kind_line(), "본편", "장 번호가 없는 본편")


# 보상 글: 쪽지에는 첫 토막만, 의뢰서에는 첫 숫자를 굵게
func test_reward_pieces():
	var r := _req("A")
	r.reward_text_loc = {"ko": "자금 1,320 · 카드 팩 ×1", "en": "Funds 1,320 · Card pack ×1"}
	assert_eq(r.money_text(), "자금 1,320")
	assert_eq(r.reward_markup(), "자금 [b]1,320[/b] · 카드 팩 ×1")
	r.reward_text_loc = {}
	assert_eq(r.money_text(), "")
	assert_eq(r.reward_markup(), "")
