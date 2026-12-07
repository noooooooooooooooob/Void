extends GutTest

const A := BattleTypes.Side.ALLY
const E := BattleTypes.Side.ENEMY
const Ev := BattleTypes.Event

var hero: BattleUnit
var foe: BattleUnit
var battle: Battle
var drawn := []

func _card(name: String, attack_type := "melee", percent := 10.0) -> CardData:
	var c := CardData.new()
	c.name_ko = name
	c.attack_type = attack_type
	c.sp = 1
	var d := DamageEffect.new()
	d.percent = percent
	c.effects.assign([d])
	return c

func _setup(foe_deck: Array, boss := false, foe_row := 0, foe_stats := {}) -> void:
	hero = Fixture.unit(A, Vector2i(3, 0))
	var stats := {"attack": 100, "is_boss": boss}
	stats.merge(foe_stats)
	foe = Fixture.unit(E, Vector2i(3, foe_row), stats)
	foe.data.deck.assign(foe_deck)
	var units: Array[BattleUnit] = [hero, foe]
	battle = Battle.new(units, 5)
	drawn = []
	battle.events.subscribe(Ev.CARD_DRAWN, func(e): drawn.append(e.card))
	battle.start_battle()


func _intent_names(u: BattleUnit) -> Array:
	return u.intents.map(func(i): return i.card.name_ko)


# --- Task 1: 라운드 시작 예고 ---

func test_round_start_makes_one_intent_per_action():
	_setup([_card("A"), _card("B"), _card("C")], false, 0, {"actions_per_round": 2})
	assert_eq(foe.speed_rolls.size(), 2)
	assert_eq(foe.intents.size(), 2)
	assert_true(foe.hand.is_empty())

func test_intent_card_leaves_deck():
	_setup([_card("A"), _card("B")])
	var c: CardData = foe.intents[0].card
	assert_eq(foe.deck.size(), 1)
	assert_false(foe.deck.has(c))
	assert_false(foe.hand.has(c))
	assert_false(foe.discard.has(c))

func test_intent_draw_reshuffles_empty_deck():
	_setup([_card("A")])
	foe.intents.clear()
	var c := _card("B")
	foe.deck.clear()
	foe.discard.assign([c])
	battle.start_round()
	assert_eq(_intent_names(foe), ["B"])
	assert_true(foe.discard.is_empty())

func test_boss_intent_follows_order():
	_setup([_card("A"), _card("B")], true)
	assert_eq(_intent_names(foe), ["A"])
	assert_eq(foe.boss_index, 1)

func test_ranged_intent_remembers_target():
	_setup([_card("가시", "ranged")])
	assert_eq(foe.intents[0].target, hero)

func test_melee_intent_has_no_stored_target():
	_setup([_card("할퀴기")])
	assert_null(foe.intents[0].target)

func test_card_drawn_emitted_on_intent():
	_setup([_card("A"), _card("B"), _card("C")], false, 0, {"actions_per_round": 2})
	assert_eq(drawn.size(), 2)

func test_leftover_intents_discarded_on_new_round():
	_setup([_card("A"), _card("B")])
	var old: CardData = foe.intents[0].card
	battle.start_round()
	assert_true(foe.discard.has(old))
	assert_eq(foe.intents.size(), 1)
	assert_ne(foe.intents[0].card, old)

func test_intents_cleared_on_death():
	_setup([_card("A")])
	battle.apply_damage(hero, foe, 9999)
	assert_false(foe.alive)
	assert_true(foe.intents.is_empty())

func test_allies_have_no_intents():
	_setup([_card("A")])
	assert_true(hero.intents.is_empty())
