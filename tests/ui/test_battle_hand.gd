extends GutTest
# 손패: 평소엔 이름과 큰 숫자만 보이는 작은 카드가 아래에 걸쳐 있고, 마우스를 올린 카드만 펼쳐진다.
# 못 쓰는 카드에 올리면 까닭이, 쓸 수 있는 카드에 올리면 그 카드가 거는 상태의 뜻이 뜬다

const SCREEN := preload("res://Scenes/ui/battle_screen/battle_screen.tscn")
const A := BattleTypes.Side.ALLY

func _hit() -> DamageEffect:
	var d := DamageEffect.new()
	d.percent = 100
	return d

func _card(name: String, attack_type: String, effects: Array) -> CardData:
	var c := CardData.new()
	c.name_loc = {"ko": name}
	c.description_loc = {"ko": "설명"}
	c.attack_type = attack_type
	c.sp = 1
	c.effects.assign(effects)
	return c

func _unit(name: String, speed: int, deck: Array) -> UnitData:
	var d := UnitData.new()
	d.name_loc = {"ko": name}
	d.speed_min = speed
	d.speed_max = speed
	d.attack = 10
	d.deck.assign(deck)
	return d

func _slot(u: UnitData, cell: Vector2i) -> BattleSlot:
	var s := BattleSlot.new()
	s.unit = u
	s.cell = cell
	return s

func _screen(copies := 5) -> BattleScreen:
	var bleed := ApplyStatusEffect.new()
	bleed.status = StatusData.find("bleed")
	bleed.stacks = 3
	var deck := []
	for i in copies:
		deck.append(_card("사격%d" % i, "ranged", [_hit(), bleed]))
	var d := BattleData.new()
	d.allies.assign([_slot(_unit("홍연", 10, deck), Vector2i(3, 1))])
	d.enemies.assign([_slot(_unit("적", 1, [_card("타격", "melee", [_hit()])]), Vector2i(3, 1))])
	var s: BattleScreen = SCREEN.instantiate()
	s.battle_data = d
	s.enemy_delay = 0.0
	s.draw_fly_time = 0.0
	add_child_autofree(s)
	s._update_hand_lift(10.0, -1, _on_hand(s))
	return s

# 손패 위의 마우스 (조준하지 않는 자리)
func _on_hand(s: BattleScreen) -> Vector2:
	return _hand(s).global_position + Vector2(500, 150)

# 전투 장면 위의 마우스 (카드를 끌어 올려 조준하는 자리)
func _on_field(s: BattleScreen) -> Vector2:
	return _hand(s).global_position + Vector2(500, -300)

func _hand(s: BattleScreen) -> Control:
	return s.get_node("%Hand")

func _view(s: BattleScreen, i: int) -> CardView:
	return _hand(s).get_child(i)


# --- 자리와 모습 ---

func test_cards_are_small_and_sit_low():
	var s := _screen()
	for v: CardView in _hand(s).get_children():
		assert_true(v.compact)
		assert_false(v.selected)
		assert_almost_eq(v.position.y, _hand(s).size.y - v.size.y + s.hand_sink, 0.5)
	assert_gt(_view(s, 0).get_global_rect().end.y, s.get_viewport_rect().size.y, "아래쪽은 화면 밖")

func test_hand_stays_in_the_middle_of_wide_windows():
	var hand := _hand(_screen())
	assert_eq([hand.anchor_left, hand.anchor_right], [0.5, 0.5])

func test_hovered_card_opens_and_the_rest_stay_small():
	var s := _screen()
	s._update_hand_lift(10.0, 2, _on_hand(s))
	var v := _view(s, 2)
	assert_false(v.compact)
	assert_true(v.selected)
	assert_almost_eq(v.position.y + v.size.y, _hand(s).size.y, 0.5, "설명까지 화면 안에")
	assert_true(_view(s, 1).compact)
	assert_gt(v.z_index, _view(s, 3).z_index, "옆 카드 위에 보인다")
	assert_eq(s.opened_card(), 2)
	s._update_hand_lift(10.0, 3, _on_hand(s))
	assert_true(v.compact, "옆으로 옮기면 접힌다")
	assert_eq(s.opened_card(), 3)
	s._update_hand_lift(10.0, -1, _on_hand(s))
	assert_eq(s.opened_card(), -1)

func test_opening_rises_gradually():
	var s := _screen()
	s._update_hand_lift(0.016, 1, _on_hand(s))
	var v := _view(s, 1)
	var goal := _hand(s).size.y - v.size.y
	assert_gt(v.position.y, goal)
	assert_lte(v.position.y, goal + s.hand_rise)

func test_opened_cards_at_both_ends_stay_on_screen():
	var s := _screen(10)
	for i in [0, _hand(s).get_child_count() - 1]:
		s._update_hand_lift(10.0, i, _on_hand(s))
		var r := _view(s, i).get_global_rect()
		assert_gte(r.position.x, 0.0)
		assert_lte(r.end.x, s.get_viewport_rect().size.x)

func test_selected_card_is_open_on_the_hand_and_small_while_aiming():
	var s := _screen()
	assert_true(s.select_card(1))
	s._update_hand_lift(10.0, -1, _on_hand(s))
	assert_eq(s.opened_card(), 1)
	s._update_hand_lift(10.0, -1, _on_field(s))
	assert_eq(s.opened_card(), -1, "겨누는 동안은 장면을 가리지 않게 접는다")
	assert_true(_view(s, 1).compact)
	assert_true(_view(s, 1).selected, "고른 카드의 테두리는 남는다")
	assert_false(_view(s, 0).selected)


# --- 마우스 아래의 카드 ---

func test_gap_between_cards_belongs_to_the_left_card():
	var s := _screen()
	var r := _view(s, 0).get_global_rect()
	assert_eq(s._hand_index_under(Vector2(r.end.x + 3, r.position.y + 20)), 0)
	assert_eq(s._hand_index_under(Vector2(r.position.x + 5, r.position.y - 60)), -1, "카드보다 위의 빈 곳")

func test_opened_card_wins_over_its_neighbour():
	var s := _screen()
	s._update_hand_lift(10.0, 1, _on_hand(s))
	var big := _view(s, 1).get_global_rect()
	var next := _view(s, 2).get_global_rect()
	assert_gt(big.end.x, next.position.x, "겹침 확인용")
	assert_eq(s._hand_index_under(Vector2(big.end.x - 3, next.position.y + 30)), 1)
	assert_eq(s._hand_index_under(Vector2(big.end.x + 12, next.position.y + 30)), 2)
	assert_eq(s._hand_index_under(big.position + Vector2(20, 20)), 1, "펼친 카드의 위쪽")
	assert_eq(s._clicked_index(_view(s, 2), Vector2(big.end.x - 3, next.position.y + 30)), 1, "누르는 것도 보이는 카드")

func test_click_without_a_known_mouse_uses_the_card_itself():
	var s := _screen()
	assert_eq(s._clicked_index(_view(s, 3), Vector2(0, 0)), 3)


# --- 못 쓰는 까닭과 쪽지 ---

func test_unusable_card_tells_why():
	var s := _screen()
	s.session.active.sp = 0
	s.refresh()
	s._update_hand_lift(10.0, 2, _on_hand(s))
	var why: Control = s.get_node("%HandReason")
	assert_true(why.visible)
	assert_eq(s.get_node("%HandReason").text, tr("UI_CARD_WHY_SP"))
	var card := _view(s, 2).get_global_rect()
	assert_lt(why.get_global_rect().end.y, card.position.y + 1.0)
	assert_almost_eq(why.get_global_rect().get_center().x, card.get_center().x, 2.0)
	assert_false(_view(s, 2).get_node("%Tips").visible, "까닭을 알려 줄 때는 쪽지를 띄우지 않는다")
	s._update_hand_lift(10.0, -1, _on_hand(s))
	assert_false(why.visible)

func test_usable_card_explains_its_statuses():
	var s := _screen()
	s._update_hand_lift(10.0, 2, _on_hand(s))
	assert_false(s.get_node("%HandReason").visible)
	assert_true(_view(s, 2).get_node("%Tips").visible)
	s._update_hand_lift(10.0, 0, _on_hand(s))
	assert_false(_view(s, 2).get_node("%Tips").visible)
	assert_true(_view(s, 0).get_node("%Tips").visible)

# --- 묘지로 ---

func test_played_card_flies_small():
	var s := _screen()
	s._update_hand_lift(10.0, 0, _on_hand(s))
	var v := _view(s, 0)
	assert_true(s.select_card(0))
	assert_true(s.click_unit(s.session.battle.living(BattleTypes.Side.ENEMY)[0]))
	assert_true(v.compact)
	assert_false(v.selected)
	assert_false(v.get_node("%Tips").visible)
	assert_eq(v.z_index, 0)
