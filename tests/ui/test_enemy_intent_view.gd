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
		assert_eq(_row(u).get_child_count(), u.intents.size(), u.data.display_name)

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
		assert_true(s._tokens[t]._highlight, t.data.display_name)
	s.hide_intent()
	assert_false(card.visible)
	for t in s.session.battle.intent_targets(u, intent):
		assert_false(s._tokens[t]._highlight)

func test_icon_hover_signal_reaches_screen():
	var u := _enemy()
	var icon: IntentIcon = _row(u).get_child(0)
	icon.mouse_entered.emit()
	assert_true(s.get_node("%IntentCard").visible)
	icon.mouse_exited.emit()
	assert_false(s.get_node("%IntentCard").visible)
