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
	var card: CardView = s.get_node("%IntentCard")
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
