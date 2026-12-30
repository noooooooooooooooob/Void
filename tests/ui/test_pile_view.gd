extends GutTest
# 전투의 덱·묘지·제외를 누르면 열리는 카드 목록 (PileView, 2026-12-30)

const SCREEN := "res://Scenes/ui/battle_screen/battle_screen.tscn"

var s: BattleScreen
var view: PileView
var hero: BattleUnit


func after_each():
	get_tree().paused = false


func _card(title: String, category := "attack") -> CardData:
	var c := CardData.new()
	c.name_loc = {"ko": title}
	c.category = category
	c.attack_type = "self"
	return c


func _open(into: Node = self) -> void:
	var d := BattleData.new()
	for i in 2:
		var u := UnitData.new()
		u.name_loc = {"ko": ["홍연", "적"][i]}
		u.max_hp = 100
		u.speed_min = 10 - i
		u.speed_max = 10 - i
		u.deck.assign([_card("타격"), _card("타격"), _card("방어", "skill"), _card("할퀴기"), _card("하품", "special"), _card("타격"), _card("타격")])
		var b := BattleSlot.new()
		b.unit = u
		b.cell = Vector2i(3, 1)
		(d.enemies if i else d.allies).append(b)
	s = load(SCREEN).instantiate()
	s.battle_data = d
	s.enemy_delay = 1000.0
	s.draw_fly_time = 0.0
	if into == self:
		add_child_autofree(s)
	else:
		into.add_child(s)
	view = s.get_node("%PileView")
	hero = s.session.battle.units[0]


func _press(pile: String) -> void:
	s.get_node(pile).get_node("%Button").pressed.emit()


func _names() -> Array:
	return view.cards().map(func(c): return [c.card.loc_name(), c.count])


func test_deck_pile_opens_the_cards_left_in_the_deck():
	_open()
	var a := _card("타격")
	var b := _card("방어", "skill")
	hero.deck.assign([b, a, b])
	assert_false(view.visible)
	_press("%DeckPile")
	assert_true(view.visible)
	assert_eq(_names(), [["타격", 1], ["방어", 2]], "분류 순서로 모아서 (뽑을 순서가 드러나지 않게)")
	assert_true(view.get_node("%Title").text.contains("홍연"))


func test_same_kinds_do_not_reveal_the_draw_order():
	_open()
	var a := _card("가")
	var b := _card("나")
	hero.deck.assign([b, a])
	_press("%DeckPile")
	var first := _names()
	view.close()
	hero.deck.assign([a, b])
	_press("%DeckPile")
	assert_eq(_names(), first)


func test_discard_pile_and_tabs():
	_open()
	hero.discard.assign([_card("하품", "special")])
	_press("%DiscardPile")
	assert_eq(_names(), [["하품", 1]])
	var tabs := view.get_node("%Tabs")
	assert_eq(tabs.selected, 1)
	assert_false(tabs.get_child(2).visible, "제외한 카드가 없으면 그 탭도 없다")
	tabs.get_child(0).pressed.emit()
	assert_eq(view.cards().size(), _kinds(hero.deck))


func _kinds(list: Array) -> int:
	var seen := {}
	for c in list:
		seen[c] = true
	return seen.size()


func test_exile_pile_opens_its_own_tab():
	_open()
	hero.exiled.assign([_card("눈뜨는 피", "special")])
	s.refresh()
	_press("%ExilePile")
	assert_eq(view.get_node("%Tabs").selected, 2)
	assert_eq(_names(), [["눈뜨는 피", 1]])


func test_empty_pile_says_so():
	_open()
	hero.discard.clear()
	_press("%DiscardPile")
	assert_true(view.get_node("%Empty").visible)
	assert_eq(view.get_node("%Empty").text, "UI_PILE_EMPTY_GRAVE")


func test_battle_waits_while_open_and_esc_closes():
	_open()
	_press("%DeckPile")
	assert_true(get_tree().paused)
	var e := InputEventAction.new()
	e.action = "ui_cancel"
	e.pressed = true
	view._unhandled_input(e)
	assert_false(view.visible)
	assert_false(get_tree().paused)


func test_right_click_closes():
	_open()
	_press("%DeckPile")
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_RIGHT
	e.pressed = true
	view._input(e)
	assert_false(view.visible)


func test_cards_show_calculated_numbers_like_the_hand():
	_open()
	var c := _card("베기")
	c.effects.assign([DamageEffect.new()])
	hero.deck.assign([c])
	_press("%DeckPile")
	var shown: CardView = view.cards()[0].get_node("%Deck/%Card")
	assert_false(str(shown.number_texts()).contains("%"), str(shown.number_texts()))


func test_looking_does_not_change_the_piles():
	_open()
	var before := hero.deck.duplicate()
	_press("%DeckPile")
	view.cards()[0].pressed.emit()
	assert_true(view.visible)
	assert_eq(hero.deck, before)


## 진짜 마우스가 단추에 닿는지 (다른 노드가 가로막지 않는지)
func test_real_mouse_reaches_the_pile():
	var window := SubViewport.new()
	window.size = Vector2i(1920, 1080)
	add_child_autofree(window)
	_open(window)
	await wait_physics_frames(3)
	var at: Vector2 = s.get_node("%DeckPile").get_global_rect().get_center()
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		window.push_input(e, true)
	assert_true(view.visible)
