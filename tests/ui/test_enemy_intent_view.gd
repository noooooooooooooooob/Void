extends GutTest
# 적 행동 예고 화면: 적 머리 위 아이콘(예고 하나에 하나), 호버하면 카드 정보 + 대상 강조 (2026-12-08)

const SCREEN := "res://Scenes/ui/battle_screen/battle_screen.tscn"

var s: Node

func before_each():
	s = load(SCREEN).instantiate()
	s.enemy_delay = 0.0
	add_child_autofree(s)

func _enemy() -> BattleUnit:
	for u in s.session.battle.living(BattleTypes.Side.ENEMY):
		if not u.intents.is_empty():
			return u
	return null

func _row(u: BattleUnit) -> Container:
	return s._tokens[u].get_node("%IntentRow")

func test_enemy_token_shows_one_icon_per_intent():
	for u in s.session.battle.units:
		assert_eq(_row(u).get_child_count(), u.intents.size(), u.data.loc_name())

func test_icon_texture_follows_kind():
	var u := _enemy()
	var icon: IntentIcon = _row(u).get_child(0)
	assert_eq(icon.texture, icon.icons[EnemyIntent.kind_of(u.intents[0].card)])

func test_hover_shows_card_and_highlights_targets():
	var u := _enemy()
	var intent: EnemyIntent = u.intents[0]
	s.show_intent(u, intent)
	var card: EnemyCard = s.get_node("%IntentCard")
	assert_true(card.visible)
	assert_eq(card.card, intent.card)
	for t in s.session.battle.intent_targets(u, intent):
		assert_eq(s._tokens[t].outline_color(), s.aim_ally_color if t.side == BattleTypes.Side.ALLY else s.aim_enemy_color, t.data.loc_name())
	s.hide_intent()
	assert_false(card.visible)
	for t in s.session.battle.intent_targets(u, intent):
		assert_eq(s._tokens[t].outline_color(), Color.TRANSPARENT)

func test_icon_hover_signal_reaches_screen():
	var u := _enemy()
	var icon: IntentIcon = _row(u).get_child(0)
	icon.mouse_entered.emit()
	assert_true(s.get_node("%IntentCard").visible)
	icon.mouse_exited.emit()
	assert_false(s.get_node("%IntentCard").visible)

func _ranged_card() -> CardData:
	var c := CardData.new()
	c.name_loc = {"ko": "가시"}
	c.attack_type = "ranged"
	c.effects.assign([DamageEffect.new()])
	return c

func test_hover_draws_arrow_to_target():
	var u := _enemy()
	var hero: BattleUnit = s.session.battle.living(BattleTypes.Side.ALLY)[0]
	var intent := EnemyIntent.new(_ranged_card(), hero)
	u.intents[0] = intent
	s.show_intent(u, intent)
	var arrow: TargetArrow = s.get_node("%TargetArrow")
	assert_true(arrow.visible)
	s.hide_intent()
	assert_false(arrow.visible)

func test_no_arrow_when_targeting_self():
	var u := _enemy()
	var c := CardData.new()
	c.attack_type = "self"
	c.effects.assign([BlockEffect.new()])
	var intent := EnemyIntent.new(c)
	u.intents[0] = intent
	s.show_intent(u, intent)
	assert_false(s.get_node("%TargetArrow").visible)

# 호버 중인 아이콘이 지워질 때 Godot 은 그 자리에서 mouse_exited 를 보내고, 그게 다시 화면 전체를 그려
# 아이콘을 지우는 중에 또 지우려 했다 (remove_child 실패 → while 이 끝나지 않아 멈춤, 2026-12-08 로그)
func test_removing_hovered_icon_does_not_reenter():
	var u := _enemy()
	var icon: IntentIcon = _row(u).get_child(0)
	icon.mouse_entered.emit()
	icon.tree_exiting.connect(func(): icon.mouse_exited.emit())
	u.intents.clear()
	s.refresh()
	assert_eq(_row(u).get_child_count(), 0)
	assert_false(s.get_node("%IntentCard").visible)

# 예고 아이콘은 배경 어둠(CanvasModulate)·조명을 안 받음 — 줄이 UNSHADED, 아이콘은 줄 재질을 씀 (2026-12-22)
func test_icons_ignore_darkness():
	var u := _enemy()
	var row := _row(u)
	var mat := row.material as CanvasItemMaterial
	assert_not_null(mat)
	assert_eq(mat.light_mode, CanvasItemMaterial.LIGHT_MODE_UNSHADED)
	for icon in row.get_children():
		assert_true((icon as CanvasItem).use_parent_material)


# --- 적의 카드 (이름·숫자·하는 일) ---

func test_card_does_not_cover_the_enemy():
	var u := _enemy()
	s.show_intent(u, u.intents[0])
	var card: EnemyCard = s.get_node("%IntentCard")
	var r := card.get_global_rect()
	assert_false(r.intersects(_row(u).get_global_rect()), "머리 위 할 일 딱지도 가리지 않는다")
	assert_false(r.has_point(s._tokens[u].sprite_center()), "그 적도 가리지 않는다")
	assert_gte(r.position.y, 0.0)
	assert_lte(r.end.x, s.get_node("%EnemyPanel").get_global_rect().position.x, "옆의 유닛 줄을 가리지 않는다")

func test_card_says_name_number_and_text():
	var u := _enemy()
	var intent: EnemyIntent = u.intents[0]
	s.show_intent(u, intent)
	var card: EnemyCard = s.get_node("%IntentCard")
	assert_eq(card.get_node("%Name").text, intent.card.loc_name())
	assert_eq(int(card.number_text()), s.session.intent_preview(u, intent))
	assert_eq(card.get_node("%Text").text, intent.card.loc_description())

func test_longer_text_makes_the_enemy_card_taller():
	var u := _enemy()
	var c := _ranged_card()
	c.description_loc = {"ko": "짧다"}
	var intent := EnemyIntent.new(c, s.session.battle.living(BattleTypes.Side.ALLY)[0])
	u.intents[0] = intent
	s.show_intent(u, intent)
	var card: EnemyCard = s.get_node("%IntentCard")
	var h := card.size.y
	c.description_loc = {"ko": "가나다라 ".repeat(8)}
	s.show_intent(u, intent)
	assert_gt(card.size.y, h)


# --- 뒷줄이 화면 위쪽인 배경: 카드가 들어갈 자리 ---

## 적 u 를 화면 위쪽으로 옮겨 할 일 딱지 위에 room px 만 남긴다
func _raise(u: BattleUnit, room: float) -> void:
	s._tokens[u].global_position.y += room - s._intent_area(u).position.y

func _alone(u: BattleUnit) -> void:
	for e in s.session.battle.living(BattleTypes.Side.ENEMY):
		if e != u:
			s._tokens[e].global_position.y = 5000.0

func _short_intent(u: BattleUnit) -> EnemyIntent:
	var c := _ranged_card()
	c.description_loc = {"ko": "짧다"}
	u.intents[0] = EnemyIntent.new(c, s.session.battle.living(BattleTypes.Side.ALLY)[0])
	s.refresh()
	return u.intents[0]

func test_card_leaves_out_its_picture_when_the_room_is_low():
	var u := _enemy()
	var intent := _short_intent(u)
	_alone(u)
	var card: EnemyCard = s.get_node("%IntentCard")
	_raise(u, 600.0)
	s.show_intent(u, intent)
	assert_true(card.with_picture)
	_raise(u, 290.0)
	s.show_intent(u, intent)
	assert_false(card.with_picture)
	assert_lte(card.get_global_rect().end.y, s._intent_area(u).position.y, "그래도 머리 위")
	assert_gte(card.global_position.y, 87.0, "위쪽 정보 줄 아래")

func test_card_goes_beside_the_enemy_when_nothing_fits_above():
	var u := _enemy()
	var intent := _short_intent(u)
	_alone(u)
	_raise(u, 150.0)
	s.show_intent(u, intent)
	var r: Rect2 = s.get_node("%IntentCard").get_global_rect()
	assert_false(r.intersects(s._intent_area(u)))
	assert_gte(r.position.y, 87.0)

func test_card_beside_does_not_cover_the_unit_it_hits():
	var u := _enemy()
	var intent := _short_intent(u)
	var target: BattleUnit = intent.target
	_alone(u)
	_raise(u, 150.0)
	# 맞을 아군을 적의 바로 왼쪽과 오른쪽에 두어 본다
	for side in [-1.0, 1.0]:
		var area: Rect2 = s._intent_area(u)
		s._tokens[target].global_position += area.get_center() + Vector2(side * 260.0, 0) - s._tokens[target].body_rect().get_center()
		s.show_intent(u, intent)
		var r: Rect2 = s.get_node("%IntentCard").get_global_rect()
		if side > 0.0 or r.position.x > area.position.x:
			assert_false(r.intersects(s._tokens[target].body_rect()), str(side))

func test_card_stays_clear_of_the_guide_text():
	var u := _enemy()
	var intent := _short_intent(u)
	_alone(u)
	var hints: Control = s.get_node("%FirstHints")
	hints.visible = true
	await wait_physics_frames(2)
	_raise(u, 370.0)
	s._tokens[u].global_position.x += 960.0 - s._intent_area(u).get_center().x
	s.show_intent(u, intent)
	hints.visible = true
	s._place_intent_card()
	var r: Rect2 = s.get_node("%IntentCard").get_global_rect()
	for l: Control in hints.get_children():
		if l.visible:
			assert_false(r.intersects(l.get_global_rect()), l.name)
