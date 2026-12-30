extends GutTest
# 한 사람의 덱 보기 (2026-12-30): 시작 덱 → 사용 가능한 카드 → 아직 잠긴 카드. 겹친 카드의 장수, 크게 펼치기, 카드가 없는 사람, 굴리기.

const SCENE := preload("res://Scenes/ui/office_screen/deck_view.tscn")
const HONGYEON := preload("res://entities/units/hongyeon/hongyeon.tres")
const Rank := UnitGrade.Rank


func _card(id: String, grade := Rank.TRAINEE, deck_id := "d1") -> CardData:
	var c := CardData.new()
	c.id = id
	c.name_loc = {"ko": id}
	c.description_loc = {"ko": "설명 " + id}
	c.deck_id = deck_id
	c.unlock_grade = grade
	return c


func _unit(deck: Array, grade := Rank.FIFTH) -> UnitData:
	var u := UnitData.new()
	u.name_loc = {"ko": "홍길동"}
	u.grade = grade
	u.deck.assign(deck)
	return u


func _view(u: UnitData, pool: Array[CardData]) -> DeckView:
	var v: DeckView = SCENE.instantiate()
	add_child_autofree(v)
	v.show_deck(u, pool)
	return v


func _names(section: Control) -> Array:
	return section.get_node("%Cards").get_children().map(func(c): return c.card.loc_name())


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	return e


func test_start_deck_is_grouped_with_counts():
	var hit := _card("타격", Rank.TRAINEE, "")
	var claw := _card("할퀴기")
	var v := _view(_unit([hit, claw, hit]), [])
	var start := v.get_node("%Start")
	assert_eq(_names(start), ["타격", "할퀴기"])
	assert_eq(start.get_node("%Count").text, "3장", "같은 카드도 장수대로")
	var cards := start.get_node("%Cards").get_children()
	assert_eq(cards.map(func(c): return c.count), [2, 1])
	assert_true(cards[0].get_node("%CountTag").visible)
	assert_eq(cards[0].get_node("%CountText").text, "×2")
	assert_false(cards[1].get_node("%CountTag").visible)
	assert_true(cards[0].get_node("%More").visible, "뒤에 한 장 더 겹쳐 보인다")


func test_open_and_locked_cards_are_apart():
	var claw := _card("할퀴기")
	var v := _view(_unit([claw]), [claw, _card("덮치기"), _card("광란", Rank.THIRD), _card("상처", Rank.FOURTH)])
	assert_eq(_names(v.get_node("%Open")), ["덮치기"])
	assert_eq(_names(v.get_node("%Locked")), ["상처", "광란"])
	assert_eq(v.get_node("%Open/%Count").text, "1장")
	var first: LockedCard = v.get_node("%Locked/%Cards").get_child(0)
	assert_eq(first.get_node("%Name").text, "상처")
	assert_eq(first.get_node("%When").text, "4급에 해금")


func test_nothing_locked_hides_that_part():
	var claw := _card("할퀴기")
	var v := _view(_unit([claw]), [claw])
	assert_false(v.get_node("%Locked").visible)
	assert_true(v.get_node("%Open").visible)
	assert_true(v.get_node("%Open/%Empty").visible, "더 쓸 카드가 없다고 알려 준다")
	assert_eq(v.get_node("%Open/%Count").text, "")


func test_title_and_grade():
	var v := _view(_unit([_card("할퀴기")]), [])
	assert_eq(v.get_node("%Title").text, "홍길동의 덱")
	assert_eq(v.get_node("%GradeNow").text, "지금 5급")


func test_person_without_cards():
	var v := _view(_unit([]), [])
	assert_true(v.get_node("%NoCards").is_visible_in_tree())
	assert_false(v.get_node("%Scroll").visible)
	v.show_deck(_unit([_card("할퀴기")]), [])
	assert_false(v.get_node("%NoCards").visible)
	assert_true(v.get_node("%Scroll").visible)


func test_hovered_card_opens_inside_the_board():
	var deck := []
	for i in 14:
		deck.append(_card("카드%02d" % i))
	var v := _view(_unit(deck), [])
	await wait_physics_frames(2)
	var big: CardView = v.get_node("%OpenCard")
	assert_false(big.is_visible_in_tree())
	for c: DeckCard in v.get_node("%Start/%Cards").get_children():
		c.mouse_entered.emit()
		assert_true(big.is_visible_in_tree())
		assert_eq(big.card, c.card)
		assert_false(big.compact, "설명까지 보인다")
		var area: Rect2 = v.get_node("%Content").get_global_rect().grow(-30)
		assert_true(area.encloses(big.get_global_rect()), "%s 이 보드 안" % c.card.loc_name())
		c.mouse_exited.emit()
		assert_false(big.is_visible_in_tree())


func test_locked_cards_do_not_open():
	var claw := _card("할퀴기")
	var v := _view(_unit([claw]), [_card("광란", Rank.THIRD)])
	v.get_node("%Locked/%Cards").get_child(0).mouse_entered.emit()
	assert_false(v.get_node("%OpenCard").is_visible_in_tree())


func test_showing_another_person_starts_from_the_top():
	var deck := []
	for i in 40:
		deck.append(_card("카드%02d" % i))
	var v := _view(_unit(deck), [])
	await wait_physics_frames(3)
	var s: ScrollContainer = v.get_node("%Scroll")
	v._unhandled_input(_key(KEY_S))
	assert_gt(s.scroll_vertical, 0)
	v._unhandled_input(_key(KEY_UP))
	assert_eq(s.scroll_vertical, 0)
	v._unhandled_input(_key(KEY_S))
	v.show_deck(_unit([_card("할퀴기")]), [])
	assert_eq(s.scroll_vertical, 0)
	assert_eq(_names(v.get_node("%Start")), ["할퀴기"], "앞 사람의 카드가 남지 않는다")


func test_real_hongyeon():
	var v := _view(HONGYEON, CardPool.load_all())
	assert_eq(_names(v.get_node("%Start")), ["타격", "방어", "할퀴기", "덮치기"])
	assert_eq(v.get_node("%Locked/%Cards").get_child_count(), 5)
	assert_eq(v.get_node("%Start/%Cards").get_child(0).get_node("%Card").number_texts(), ["100%"])


func test_sample_cards_of_the_editor_are_gone():
	var v: DeckView = SCENE.instantiate()
	add_child_autofree(v)
	for s in ["%Start", "%Open", "%Locked"]:
		assert_eq(v.get_node(s + "/%Cards").get_child_count(), 0, s)
