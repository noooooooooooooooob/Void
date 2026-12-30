extends GutTest
# 급과 열리는 카드 (2026-12-30): 급 이름, 열린 카드인지, 유닛의 열린·잠긴 카드, 실제 데이터(홍연·명부).

const ROSTER := preload("res://entities/roster.tres")
const HONGYEON := preload("res://entities/units/hongyeon/hongyeon.tres")
const Rank := UnitGrade.Rank


func _card(id: String, grade := Rank.TRAINEE) -> CardData:
	var c := CardData.new()
	c.id = id
	c.name_loc = {"ko": id}
	c.deck_id = "d1"
	c.unlock_grade = grade
	return c


func _unit(grade: Rank, deck: Array) -> UnitData:
	var u := UnitData.new()
	u.grade = grade
	u.deck.assign(deck)
	return u


func _names(cards: Array) -> Array:
	return cards.map(func(c): return c.loc_name())


func test_names_go_from_trainee_to_knight():
	var names := range(UnitGrade.Rank.size()).map(func(r): return UnitGrade.loc_name(r))
	assert_eq(names, ["수습", "5급", "4급", "3급", "2급", "1급", "기사"])


func test_card_opens_at_its_grade():
	var fourth := _card("a", Rank.FOURTH)
	assert_true(UnitGrade.is_open(_card("b"), _unit(Rank.TRAINEE, [])), "0 = 처음부터")
	assert_false(UnitGrade.is_open(fourth, _unit(Rank.FIFTH, [])))
	assert_true(UnitGrade.is_open(fourth, _unit(Rank.FOURTH, [])))
	assert_true(UnitGrade.is_open(fourth, _unit(Rank.KNIGHT, [])))


func test_open_and_locked_cards_leave_out_the_start_deck():
	var start := _card("start")
	var pool: Array[CardData] = [_card("late", Rank.KNIGHT), start, _card("soon", Rank.FOURTH), _card("now", Rank.FIFTH), _card("first")]
	var u := _unit(Rank.FIFTH, [start, start])
	assert_eq(_names(CardPool.open_cards(u, pool)), ["first", "now"], "열린 급 순서")
	assert_eq(_names(CardPool.locked_cards(u, pool)), ["soon", "late"], "먼저 열릴 것부터")


func test_hongyeon_shows_what_the_mockup_shows():
	var pool := CardPool.load_all()
	assert_eq(HONGYEON.grade, Rank.FIFTH)
	assert_eq_deep(_sorted(CardPool.open_cards(HONGYEON, pool)), ["사혈", "하품", "흡혈"])
	var locked := {}
	for c in CardPool.locked_cards(HONGYEON, pool):
		locked[c.loc_name()] = c.unlock_grade
	assert_eq_deep(locked, {"덧난 상처": Rank.FOURTH, "핏빛 표식": Rank.FOURTH, "광란": Rank.THIRD, "본능의 발톱": Rank.SECOND, "광기의 문턱": Rank.FIRST})


func _sorted(cards: Array) -> Array:
	var names := _names(cards)
	names.sort()
	return names


func test_nobody_starts_with_a_locked_card():
	for u: UnitData in ROSTER.units:
		for c in u.deck:
			assert_true(UnitGrade.is_open(c, u), "%s: %s" % [u.loc_name(), c.loc_name()])


func test_everyone_in_the_roster_has_a_name_and_photos():
	assert_eq(ROSTER.units.size(), 13)
	var seen := {}
	for u: UnitData in ROSTER.units:
		assert_ne(u.loc_name(), "")
		assert_not_null(u.photo, u.loc_name())
		assert_not_null(u.photo_small, u.loc_name())
		assert_false(seen.has(u.loc_name()), "두 번 나옴: " + u.loc_name())
		seen[u.loc_name()] = true


func test_roster_is_listed_from_the_highest_grade():
	var list := ROSTER.by_grade()
	assert_eq(list.size(), ROSTER.units.size())
	for i in range(1, list.size()):
		assert_true(list[i - 1].grade >= list[i].grade)
	assert_eq(list[0].loc_name(), "에드몽 소렐")
	assert_eq(list[-1].loc_name(), "주인공")
