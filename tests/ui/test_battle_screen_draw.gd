extends GutTest
# 전투 화면 드로우 연출: 덱 뭉치에서 뒷면으로 날아와 뒤집힘, 손패 카드 노드 유지 (설계 2026-12-09-card-draw-animation-design.md)

const A := BattleTypes.Side.ALLY

func _card(name: String, attack_type: String) -> CardData:
	var c := CardData.new()
	c.name_loc = {"ko": name}
	c.attack_type = attack_type
	c.sp = 1
	var b := BlockEffect.new()
	b.percent = 100
	b.target = BattleTypes.Target.SELF
	c.effects.assign([b])
	return c

func _unit_data(name: String, speed: int, deck: Array) -> UnitData:
	var d := UnitData.new()
	d.name_loc = {"ko": name}
	d.speed_min = speed
	d.speed_max = speed
	d.max_sp = 10
	d.deck.assign(deck)
	return d

func _slot(u: UnitData, cell: Vector2i) -> BattleSlot:
	var s := BattleSlot.new()
	s.unit = u
	s.cell = cell
	return s

# 첫 아군 (속도 10): 방어 카드 7장 중 5장 손패. 둘째 아군 (속도 9). 적 하나 (속도 1)
func _data(twin: CardData = null) -> BattleData:
	var deck: Array = []
	for i in 7:
		deck.append(_card("방어%d" % i, "self"))
	if twin:
		deck = [twin, twin, _card("막기", "self")]
	var d := BattleData.new()
	d.allies.assign([_slot(_unit_data("홍연", 10, deck), Vector2i(3, 1)),
		_slot(_unit_data("브람", 9, [_card("버티기", "self")]), Vector2i(3, 0))])
	d.enemies.assign([_slot(_unit_data("적", 1, [_card("웅크리기", "self")]), Vector2i(3, 1))])
	return d

func _screen(data := _data()) -> BattleScreen:
	var s: BattleScreen = load("res://Scenes/ui/battle_screen/battle_screen.tscn").instantiate()
	s.battle_data = data
	s.enemy_delay = 0.0
	s.shield_effect = null  # 쉴드 막이 끝나길 기다리지 않고 바로 결과를 본다 (쉴드는 test_battle_screen_shield.gd)
	add_child_autofree(s)
	return s

func _views(s: BattleScreen) -> Array:
	return s.get_node("%Hand").get_children()


func test_turn_start_cards_fly_face_down():
	var s := _screen()
	var views := _views(s)
	assert_eq(views.size(), s.session.active.hand.size())
	var last: CardView = views[-1]
	assert_true(s.is_card_flying(views.size() - 1))
	assert_true(last.is_face_down())

func test_cards_land_face_up_within_a_second():
	var s := _screen()
	await wait_seconds(1.0)
	var views := _views(s)
	var hand: Control = s.get_node("%Hand")
	var xs := HandLayout.xs(views.size(), views[0].size.x, hand.size.x, BattleScreen.HAND_GAP)
	for i in views.size():
		assert_false(s.is_card_flying(i), "카드 %d" % i)
		assert_false(views[i].is_face_down())
		# 한 점(3px) 자리에 맞춰 놓으므로 계산보다 조금 옆일 수 있다
		assert_almost_eq(views[i].position.x, xs[i], 1.6)
		assert_almost_eq(fposmod(views[i].position.x, 3.0), 0.0, 0.01, "카드 %d" % i)

func test_flying_card_ignores_mouse():
	var s := _screen()
	await wait_frames(1)
	var last: Control = _views(s)[-1]
	assert_true(s.is_card_flying(_views(s).size() - 1))
	assert_eq(s._hand_index_under(last.get_global_rect().get_center()), -1)

func test_deck_count_counts_unlaunched():
	var s := _screen()
	var deck := s.session.active.deck.size()
	assert_gt(s.deck_count_shown(), deck)
	await wait_seconds(1.0)
	assert_eq(s.deck_count_shown(), deck)

func test_playing_a_card_keeps_other_nodes():
	var s := _screen()
	await wait_seconds(1.0)
	var before := _views(s)
	assert_true(s.session.play(s.session.active.hand[0]))
	var after := _views(s)
	assert_eq(after.size(), before.size() - 1)
	for i in after.size():
		assert_same(after[i], before[i + 1])
		assert_false(s.is_card_flying(i))

func test_duplicate_card_play_keeps_twin():
	var twin := _card("방어", "self")
	var s := _screen(_data(twin))
	await wait_seconds(1.0)
	var hand := s.session.active.hand
	var first := hand.find(twin)
	var twin_views := _views(s).filter(func(v): return v.get_meta("hand_card") == twin)
	assert_eq(twin_views.size(), 2)
	assert_true(s.session.play(hand[first]))
	var left := _views(s).filter(func(v): return v.get_meta("hand_card") == twin)
	assert_eq(left.size(), 1)
	assert_true(twin_views.has(left[0]), "남은 한 장은 원래 노드 (새로 날아온 게 아님)")
	assert_false(s.is_card_flying(left[0].get_index()))

func test_new_owner_replaces_all_nodes():
	var s := _screen()
	await wait_seconds(1.0)
	var before := _views(s)
	s.session.end_player_turn()  # 다음 = 브람
	await wait_frames(1)
	assert_eq(s.session.active.data.loc_name(), "브람")
	var after := _views(s)
	for v in after:
		assert_false(before.has(v))
	assert_true(s.is_card_flying(0))

func test_closing_while_flying_is_safe():
	var s := _screen()
	await wait_frames(1)
	s.queue_free()
	await wait_frames(5)
	assert_true(true)

# 리뷰 지적 1: 적 차례에도 덱 뭉치는 첫 아군의 덱을 보여 준다 (빈 뭉치로 깜빡이지 않음)
func test_deck_pile_keeps_showing_on_enemy_turn():
	var s := _screen()
	await wait_seconds(1.0)
	var hero := s.session.active
	s.session.end_player_turn()  # 브람
	s.session.end_player_turn()  # 적 차례 (enemy_delay 0 = 대기)
	await wait_frames(1)
	assert_true(s.session.is_enemy_turn())
	assert_eq(s.get_node("%DeckPile").count, hero.deck.size())
	assert_gt(hero.deck.size(), 0)

# 리뷰 지적 2: 손패가 겹치면 마우스 아래 맨 위(나중) 카드가 골라진다 — 클릭이 가는 카드와 같게
func test_overlapping_hand_picks_topmost_card():
	var s := _screen()
	s.draw_fly_time = 0.0
	await wait_seconds(1.0)
	var hero := s.session.active
	for i in 5:
		hero.hand.append(_card("추가%d" % i, "self"))
	s.refresh()
	s._update_hand_lift(10.0, -1)
	var views := _views(s)
	assert_eq(views.size(), 10)
	var r: Rect2 = views[5].get_global_rect()
	assert_lt(views[4].get_global_rect().end.x, r.position.x + 1.0 + views[4].size.x, "겹침 확인용")
	var p := r.position + Vector2(5, r.size.y * 0.5)
	assert_true(views[4].get_global_rect().has_point(p), "4번과 5번이 겹친 자리")
	assert_eq(s._hand_index_under(p), 5)


# --- 묘지로 가는 연출 (2026-12-10, 사용자 결정 A: 카드를 놓는 즉시) ---

func _landed_screen() -> BattleScreen:
	var s := _screen()
	s.draw_fly_time = 0.0
	return s

func test_played_card_flies_to_discard_pile():
	var s := _landed_screen()
	await wait_frames(2)
	var hero := s.session.active
	var n := _views(s).size()
	assert_true(s.select_card(0))
	assert_true(s.select_card(0))  # 자신 카드 다시 누름 = 사용
	assert_eq(_views(s).size(), n - 1, "손패에서 바로 빠짐")
	assert_eq(s.cards_flying_to_pile(), 1)
	assert_eq(hero.discard.size(), 1)
	assert_eq(s.get_node("%DiscardPile").count, 0, "도착 전엔 안 셈")
	await wait_seconds(1.0)
	assert_eq(s.cards_flying_to_pile(), 0)
	assert_eq(s.get_node("%DiscardPile").count, 1)

func test_turn_end_hand_flies_to_discard():
	var s := _landed_screen()
	await wait_frames(2)
	var n := _views(s).size()
	s.press_end_turn()
	await wait_frames(1)
	assert_eq(s.cards_flying_to_pile(), n)
	await wait_seconds(1.0)
	assert_eq(s.cards_flying_to_pile(), 0)

func test_exiled_card_fades_in_place():
	var s := _landed_screen()
	await wait_frames(2)
	var hero := s.session.active
	var v: CardView = _views(s)[0]
	var card: CardData = v.get_meta("hand_card")
	hero.hand.erase(card)
	hero.exiled.append(card)
	s.refresh()
	assert_eq(s.cards_flying_to_pile(), 0, "제외 카드는 묘지로 안 감")
	assert_true(is_instance_valid(v) and v.get_parent() != s.get_node("%Hand"))
	await wait_seconds(1.0)
	assert_false(is_instance_valid(v), "흐려진 뒤 사라짐")

func test_playing_one_of_twins_leaves_hand_at_once():
	var twin := _card("방어", "self")
	var s := _screen(_data(twin))
	s.draw_fly_time = 0.0
	await wait_seconds(1.0)
	var i := s.session.active.hand.find(twin)
	var n := _views(s).size()
	assert_true(s.select_card(i))
	assert_true(s.select_card(i))
	assert_eq(s.cards_flying_to_pile(), 1, "같은 카드가 손패에 하나 더 있어도 쓴 장은 바로 묘지로")
	assert_eq(_views(s).size(), n - 1)
