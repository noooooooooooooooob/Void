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
	c.name_loc = {"ko": name}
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
	return u.intents.map(func(i): return i.card.loc_name())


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


# --- Task 2: 지금 대상 ---

func _two_heroes(foe_deck: Array) -> BattleUnit:
	_setup(foe_deck)
	var other := Fixture.unit(A, Vector2i(3, 1))
	var units: Array[BattleUnit] = [hero, other, foe]
	battle = Battle.new(units, 5)
	battle.start_battle()
	return other

func _stealth(u: BattleUnit) -> void:
	var st := Fixture.status("stealth")
	st.stealth = true
	battle.apply_status(u, st, 1, u)

func test_ranged_target_stays_while_valid():
	_two_heroes([_card("가시", "ranged")])
	var intent: EnemyIntent = foe.intents[0]
	var first: BattleUnit = battle.intent_origin(foe, intent)
	for i in 10:
		assert_same(battle.intent_origin(foe, intent), first)

func test_ranged_target_repicked_when_stealthed():
	var other := _two_heroes([_card("가시", "ranged")])
	var intent: EnemyIntent = foe.intents[0]
	var first: BattleUnit = battle.intent_origin(foe, intent)
	var second := other if first == hero else hero
	_stealth(first)
	assert_same(battle.intent_origin(foe, intent), second)
	assert_same(intent.target, second)

func test_ranged_target_repicked_when_dead():
	var other := _two_heroes([_card("가시", "ranged")])
	var intent: EnemyIntent = foe.intents[0]
	var first: BattleUnit = battle.intent_origin(foe, intent)
	var second := other if first == hero else hero
	battle.apply_damage(null, first, 9999)
	assert_same(battle.intent_origin(foe, intent), second)

func test_melee_origin_is_live():
	var other := _two_heroes([_card("할퀴기")])
	var intent: EnemyIntent = foe.intents[0]
	assert_same(battle.intent_origin(foe, intent), hero)
	battle.force_move(hero, Vector2i(2, 2))
	assert_null(battle.intent_origin(foe, intent))
	battle.force_move(other, Vector2i(1, 0))
	assert_same(battle.intent_origin(foe, intent), other)

func test_self_origin_is_self():
	var c := _card("웅크리기", "self")
	_setup([c])
	assert_same(battle.intent_origin(foe, foe.intents[0]), foe)

func test_intent_targets_include_area():
	var c := _card("가시", "ranged")
	c.area.assign([Vector2i(0, 0), Vector2i(0, 1)])
	var other := _two_heroes([c])
	var intent: EnemyIntent = foe.intents[0]
	intent.target = hero
	var ts: Array = battle.intent_targets(foe, intent)
	assert_eq(ts.size(), 2)
	assert_true(ts.has(hero) and ts.has(other))

func test_intent_targets_empty_without_origin():
	_setup([_card("할퀴기")], false, 2)
	assert_eq(battle.intent_targets(foe, foe.intents[0]), [])


# --- Task 3: 아이콘 종류 ---

func _card_with(effects: Array) -> CardData:
	var c := CardData.new()
	c.effects.assign(effects)
	return c

func test_kind_attack_when_damage():
	assert_eq(EnemyIntent.kind_of(_card_with([BlockEffect.new(), DamageEffect.new()])), EnemyIntent.Kind.ATTACK)

func test_kind_attack_inside_repeat_and_conditional():
	var r := RepeatEffect.new()
	r.effects.assign([DamageEffect.new()])
	assert_eq(EnemyIntent.kind_of(_card_with([r])), EnemyIntent.Kind.ATTACK)
	var cond := ConditionalEffect.new()
	cond.effects.assign([DamageEffect.new()])
	assert_eq(EnemyIntent.kind_of(_card_with([cond])), EnemyIntent.Kind.ATTACK)

func test_kind_defend_when_only_block():
	assert_eq(EnemyIntent.kind_of(_card_with([BlockEffect.new()])), EnemyIntent.Kind.DEFEND)

func test_kind_move_when_pull():
	assert_eq(EnemyIntent.kind_of(_card_with([PullEffect.new()])), EnemyIntent.Kind.MOVE)

func test_kind_other_for_heal_or_empty():
	assert_eq(EnemyIntent.kind_of(_card_with([HealEffect.new()])), EnemyIntent.Kind.OTHER)
	assert_eq(EnemyIntent.kind_of(_card_with([])), EnemyIntent.Kind.OTHER)
	assert_eq(EnemyIntent.kind_of(null), EnemyIntent.Kind.OTHER)


# --- 최종 리뷰: 화면이 대상을 볼 때 전투 난수를 쓰지 않는다 ---

func test_target_repicked_when_status_changes_without_asking():
	var other := _two_heroes([_card("가시", "ranged")])
	var intent: EnemyIntent = foe.intents[0]
	var first := intent.target
	_stealth(first)
	assert_same(intent.target, other if first == hero else hero)

func test_target_repicked_on_death_without_asking():
	var other := _two_heroes([_card("가시", "ranged")])
	var intent: EnemyIntent = foe.intents[0]
	var first := intent.target
	battle.apply_damage(null, first, 9999)
	assert_same(intent.target, other if first == hero else hero)

func test_intent_origin_does_not_use_battle_rng():
	_setup([_card("가시", "ranged")])
	var units: Array[BattleUnit] = [hero, Fixture.unit(A, Vector2i(3, 1)), Fixture.unit(A, Vector2i(3, 2)), foe]
	battle = Battle.new(units, 5)
	battle.start_battle()
	var intent: EnemyIntent = foe.intents[0]
	intent.target.alive = false  # 이벤트 없이 무효로 만듦 (화면이 이 상태에서 물어도 난수를 쓰면 안 됨)
	var state := battle.rng.state
	battle.intent_origin(foe, intent)
	assert_eq(battle.rng.state, state)
