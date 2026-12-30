extends GutTest
# 사원 명부 (사진 벽, 2026-12-30): 급 순서, 급 거르기, 많을 때 굴리기, 글쇠, 사람 종이의 내용, 덱 보기 열고 닫기.

const SCENE := preload("res://Scenes/ui/office_screen/roster.tscn")
const HONGYEON := preload("res://entities/units/hongyeon/hongyeon.tres")
const Rank := UnitGrade.Rank


func after_each():
	TranslationServer.set_locale("ko")


func _unit(name: String, grade := Rank.TRAINEE) -> UnitData:
	var u := UnitData.new()
	u.name_loc = {"ko": name}
	u.grade = grade
	return u


# 기사 가, 4급 나·다, 수습 라 (섞어 둔다)
func _four() -> Array[UnitData]:
	return [_unit("라"), _unit("나 하나", Rank.FOURTH), _unit("가", Rank.KNIGHT), _unit("다", Rank.FOURTH)]


func _many(count: int) -> Array[UnitData]:
	var list: Array[UnitData] = []
	for i in count:
		list.append(_unit("사원%02d" % i, Rank.FIFTH))
	return list


func _roster(list := _four()) -> Roster:
	var r: Roster = SCENE.instantiate()
	add_child_autofree(r)
	r.set_people(list)
	r.open()
	return r


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	return e


func _escape() -> InputEventAction:
	var e := InputEventAction.new()
	e.action = "ui_cancel"
	e.pressed = true
	return e


func _names(r: Roster) -> Array:
	return r.photos.map(func(p): return p.get_node("%Name").text)


func _tabs(r: Roster) -> Array:
	return r.get_node("%Tabs").get_children().map(func(t): return t.text)


func _sheet(r: Roster) -> PersonSheet:
	return r.get_node("%Person")


# --- 사진 벽 ---

func test_photos_hang_from_the_highest_grade():
	var r := _roster()
	assert_eq(_names(r), ["가", "나", "다", "라"], "이름의 첫마디만")
	assert_eq(r.photos[0].get_node("%Grade").text, "기사")
	assert_eq(r.photos.map(func(p): return p.is_visible_in_tree()), [true, true, true, true])


func test_shipped_roster_has_thirteen_people():
	var r: Roster = SCENE.instantiate()
	add_child_autofree(r)
	r.open()
	assert_eq(r.photos.size(), 13)
	assert_eq(_tabs(r), ["전체 13", "기사 1", "1급 1", "2급 2", "3급 3", "4급 2", "5급 3", "수습 1"])
	assert_not_null(r.photos[0].get_node("%Print").picture)


func test_first_person_is_picked_when_opened():
	var r := _roster()
	assert_eq(r.selected.loc_name(), "가")
	assert_true(r.photos[0].selected)
	assert_false(r.photos[1].selected)


func test_grade_tabs_filter_the_wall():
	var r := _roster()
	assert_eq(_tabs(r), ["전체 4", "기사 1", "1급 0", "2급 0", "3급 0", "4급 2", "5급 0", "수습 1"])
	r.get_node("%Tabs").picked.emit(5)
	assert_eq(_names(r), ["나", "다"])
	assert_eq(r.selected.loc_name(), "나 하나", "고른 사람이 걸러지면 첫 사람")
	r.get_node("%Tabs").picked.emit(0)
	assert_eq(r.photos.size(), 4)
	assert_eq(r.selected.loc_name(), "나 하나", "고른 사람은 그대로")


func test_empty_grade_says_so_and_keeps_the_person():
	var r := _roster()
	r.get_node("%Tabs").picked.emit(2)
	assert_eq(r.photos.size(), 0)
	assert_true(r.get_node("%EmptyHint").is_visible_in_tree())
	assert_eq(r.selected.loc_name(), "가")
	r.get_node("%Tabs").picked.emit(1)
	assert_false(r.get_node("%EmptyHint").visible)


func test_clicking_a_photo_shows_that_person():
	var r := _roster()
	r.photos[2].pressed.emit()
	assert_eq(r.selected.loc_name(), "다")
	assert_eq(_sheet(r).get_node("%PersonName").text, "다")
	assert_true(r.photos[2].selected)
	assert_false(r.photos[0].selected)


func test_photos_beyond_the_placed_ones_repeat_the_same_look():
	var r := _roster(_many(26))
	await wait_physics_frames(3)
	assert_eq(r.photos.size(), 26)
	var step := r.photos[5].position.y - r.photos[0].position.y
	assert_almost_eq(r.photos[25].position.y, r.photos[0].position.y + step * 5, .5, "다섯 장씩 여섯 줄")
	assert_eq(r.photos[0].position.x, r.photos[25].position.x)
	assert_not_null(r.photos[25].paper)


func test_wall_scrolls_to_the_picked_person():
	var r := _roster(_many(26))
	await wait_physics_frames(3)
	r.select(r.photos[25].unit)
	await wait_physics_frames(3)
	var wall: ScrollContainer = r.get_node("%Wall")
	assert_gt(wall.scroll_vertical, 0)
	var photo := r.photos[25].get_global_rect()
	assert_true(photo.end.y <= wall.get_global_rect().end.y + 1.0)
	r.select(r.photos[0].unit)
	await wait_physics_frames(2)
	assert_eq(wall.scroll_vertical, 0)


func test_fewer_people_after_many_hides_the_rest():
	var r := _roster(_many(26))
	r.set_people(_four())
	assert_eq(r.photos.size(), 4)
	assert_eq(r.get_node("%Photos").get_children().filter(func(p): return p.visible).size(), 4)


# --- 글쇠 ---

func test_direction_keys_walk_the_wall():
	var r := _roster(_many(12))
	r._unhandled_input(_key(KEY_D))
	assert_same(r.selected, r.photos[1].unit)
	r._unhandled_input(_key(KEY_S))
	assert_same(r.selected, r.photos[6].unit, "아래는 다섯 장 뒤")
	r._unhandled_input(_key(KEY_DOWN))
	assert_same(r.selected, r.photos[11].unit)
	r._unhandled_input(_key(KEY_DOWN))
	assert_same(r.selected, r.photos[11].unit, "더 없으면 그대로")
	r._unhandled_input(_key(KEY_UP))
	r._unhandled_input(_key(KEY_LEFT))
	assert_same(r.selected, r.photos[5].unit)


func test_hidden_roster_ignores_keys():
	var r := _roster()
	r.close()
	r._unhandled_input(_key(KEY_D))
	assert_eq(r.selected.loc_name(), "가")


# --- 사람 종이 ---

func test_sheet_shows_the_numbers_of_the_person():
	var u := _unit("홍길동", Rank.THIRD)
	u.intro_loc = {"ko": "한 줄 소개"}
	u.max_hp = 120
	u.attack = 15
	u.defense = 11
	u.max_sp = 4
	u.move = 3
	u.speed_min = 2
	u.speed_max = 9
	var r := _roster([u])
	var s := _sheet(r)
	assert_eq(s.get_node("%Intro").text, "한 줄 소개")
	assert_eq(s.get_node("%GradeStamp").word, "UI_GRADE_MARK_THIRD")
	var values := s.get_node("%Stats").get_children().map(func(row): return row.get_node("%Value").text)
	assert_eq(values, ["120", "15", "11", "4", "3", "2~9"])


func test_even_speed_is_one_number_and_no_intro_says_so():
	var u := _unit("가")
	u.speed_min = 5
	u.speed_max = 5
	var s := _sheet(_roster([u]))
	assert_eq(s.get_node("%Stats").get_child(5).get_node("%Value").text, "5")
	assert_eq(s.get_node("%Intro").text, tr("UI_ROSTER_NO_INTRO"))


func test_passives_are_listed_and_explained():
	var r := _roster([HONGYEON])
	var tags := _sheet(r).get_node("%Passives").get_children()
	assert_eq(tags.map(func(t): return t.get_node("%Name").text), HONGYEON.passives.map(func(p): return p.loc_name()))
	assert_false(_sheet(r).get_node("%NoPassive").visible)
	tags[0].mouse_entered.emit()
	assert_true(r.get_node("%Tip").visible)
	assert_eq(r.get_node("%Tip/%Title").text, HONGYEON.passives[0].loc_name())
	tags[0].mouse_exited.emit()
	assert_false(r.get_node("%Tip").visible)


func test_person_without_passives():
	var s := _sheet(_roster([_unit("가")]))
	assert_true(s.get_node("%NoPassive").visible)
	assert_eq(s.get_node("%Passives").get_child_count(), 0)


func test_equipment_slots_show_what_is_worn():
	var sword := EquipmentData.new()
	sword.name_loc = {"ko": "낡은 검"}
	sword.slot = "weapon"
	var u := _unit("가")
	u.equipment.assign([sword])
	var slots := _sheet(_roster([u])).get_node("%Equipment").get_children()
	assert_eq(slots.map(func(s): return s.text), ["낡은 검", "UI_EQUIP_ARMOR", "UI_EQUIP_ACCESSORY"])
	assert_eq(slots.map(func(s): return s.worn), [true, false, false])


func test_ladder_marks_the_grade():
	var r := _roster([_unit("가", Rank.SECOND)])
	assert_eq(_sheet(r).get_node("%Ladder").grade, Rank.SECOND)


func test_next_line_tells_how_many_cards_will_open():
	var r := _roster([HONGYEON, _unit("가", Rank.KNIGHT), _unit("나")])
	r.select(HONGYEON)
	assert_eq(_sheet(r).get_node("%NextLine").text, "4급이 되면 카드 2장이 열린다")
	r.select(r.people[0])
	assert_eq(_sheet(r).get_node("%NextLine").text, tr("UI_ROSTER_TOP_GRADE"))
	r.select(r.people[2])
	assert_eq(_sheet(r).get_node("%NextLine").text, tr("UI_ROSTER_NO_NEXT"))


# --- 긴 글 ---

func test_grades_fit_in_every_language():
	for locale in ["ko", "en"]:
		TranslationServer.set_locale(locale)
		var r := _roster([HONGYEON])
		await wait_physics_frames(3)
		var last: Control = r.get_node("%Tabs").get_child(-1)
		assert_lte(last.get_global_rect().end.x, r.get_node("%TabScroll").get_global_rect().end.x, "%s 탭" % locale)
		for row in _sheet(r).get_node("%Stats").get_children():
			var key: Label = row.get_node("%Key")
			assert_gte(key.size.x, key.get_theme_font("font").get_string_size(tr(key.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x, "%s %s" % [locale, tr(key.text)])
		var ladder: Control = _sheet(r).get_node("%Ladder")
		assert_lte(ladder.get_combined_minimum_size().x, ladder.get_parent().size.x, "%s 승급 줄" % locale)


func test_long_words_do_not_push_the_sheet():
	var r := _roster([HONGYEON])
	var sheet := _sheet(r)
	for i in Rank.size():
		sheet.get_node("%Ladder").get_child(i * 2).get_child(0).text = "아주 긴 급 이름"
	await wait_physics_frames(3)
	var paper: Rect2 = sheet.get_node("%Scroll").get_global_rect()
	assert_lte(sheet.get_node("%Stats").get_global_rect().end.x, paper.end.x, "능력치가 종이 안에")
	assert_lte(sheet.get_node("%Equipment").get_global_rect().end.x, paper.end.x, "장비가 종이 안에")


func test_long_tabs_do_not_cover_the_close_button():
	var r := _roster()
	for tab in r.get_node("%Tabs").get_children():
		tab.text = "아주 긴 탭 이름 26"
	await wait_physics_frames(3)
	var box: Control = r.get_node("%TabScroll")
	assert_true(box.clip_contents)
	assert_lte(box.get_global_rect().end.x, r.get_node("%CloseButton").get_global_rect().position.x)


# --- 덱 보기 ---

func test_button_and_enter_open_the_deck():
	var r := _roster()
	assert_false(r.get_node("%DeckView").visible)
	r.get_node("%DeckButton").pressed.emit()
	assert_true(r.get_node("%DeckView").visible)
	r.get_node("%DeckView").close_requested.emit()
	assert_false(r.get_node("%DeckView").visible)
	r._unhandled_input(_key(KEY_E))
	assert_true(r.get_node("%DeckView").visible)


func test_escape_closes_only_the_deck():
	var r := _roster()
	r.open_deck()
	r._unhandled_input(_escape())
	assert_false(r.get_node("%DeckView").visible)
	assert_true(r.visible)


func test_wall_does_not_move_behind_the_deck():
	var r := _roster()
	r.open_deck()
	r._unhandled_input(_key(KEY_D))
	assert_eq(r.selected.loc_name(), "가")


func test_reopened_roster_starts_at_the_wall():
	var r := _roster()
	r.open_deck()
	r.close()
	r.open()
	assert_false(r.get_node("%DeckView").visible)
