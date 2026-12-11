extends GutTest

const A := BattleTypes.Side.ALLY
const E := BattleTypes.Side.ENEMY
const Ev := BattleTypes.Event

var hero: BattleUnit
var foe: BattleUnit
var battle: Battle
var played := []
var turn_ends := []

func _card(name: String, attack_type := "melee", percent := 10.0) -> CardData:
	var c := CardData.new()
	c.name_loc = {"ko": name}
	c.attack_type = attack_type
	c.sp = 1
	var d := DamageEffect.new()
	d.percent = percent
	c.effects.assign([d])
	return c

func _setup(foe_deck: Array, boss := false, foe_row := 0) -> void:
	hero = Fixture.unit(A, Vector2i(3, 0))
	foe = Fixture.unit(E, Vector2i(3, foe_row), {"attack": 100, "is_boss": boss})
	foe.data.deck.assign(foe_deck)
	var units: Array[BattleUnit] = [hero, foe]
	battle = Battle.new(units, 5)
	played = []
	turn_ends = []
	battle.events.subscribe(Ev.AFTER_CARD_PLAYED, func(e): played.append(e.card.loc_name()))
	battle.events.subscribe(Ev.TURN_END, func(e): turn_ends.append(e.actor))
	battle.start_battle()


func test_enemy_plays_drawn_card():
	_setup([_card("할퀴기")])
	battle.run_enemy_turn(foe)
	assert_eq(hero.hp, 90)
	assert_eq(foe.hand.size(), 0)
	assert_eq(played, ["할퀴기"])
	assert_eq(turn_ends, [foe])
	assert_eq(foe.discard.map(func(c): return c.loc_name()), ["할퀴기"])

func test_enemy_cancels_when_no_target():
	# 예고한 근접 카드의 대상이 없으면 행동 취소 — 다른 카드를 더 뽑지 않는다 (2026-12-08 예고 규칙)
	_setup([_card("할퀴기"), _card("가시", "ranged")], false, 2)
	foe.intents[0].card = foe.data.deck[0]  # 예고를 근접으로 고정
	foe.deck.assign([foe.data.deck[1]])
	battle.run_enemy_turn(foe)
	assert_eq(played, [])
	assert_eq(hero.hp, 100)
	assert_eq(foe.deck.size(), 1)
	assert_true(foe.discard.has(foe.data.deck[0]))
	assert_eq(turn_ends, [foe])

func test_enemy_uses_intents_in_order():
	_setup([_card("A"), _card("B")])
	foe.intents.assign([EnemyIntent.new(foe.data.deck[0]), EnemyIntent.new(foe.data.deck[1])])
	battle.run_enemy_turn(foe)
	battle.run_enemy_turn(foe)
	assert_eq(played, ["A", "B"])

func test_ranged_hits_repicked_target():
	_setup([_card("가시", "ranged")], false, 2)
	var other := Fixture.unit(A, Vector2i(3, 1))
	var units: Array[BattleUnit] = [hero, other, foe]
	battle = Battle.new(units, 5)
	battle.events.subscribe(Ev.AFTER_CARD_PLAYED, func(e): played.append(e.card.loc_name()))
	battle.start_battle()
	foe.intents[0].target = hero
	battle.apply_damage(null, hero, 9999)
	battle.run_enemy_turn(foe)
	assert_eq(other.hp, 90)

func test_enemy_ignores_card_replacement():
	# 예고한 카드를 그대로 쓴다 — 적에게는 카드 대체를 적용하지 않는다 (설계 2026-12-08)
	var orig := _card("할퀴기")
	_setup([orig])
	var st := Fixture.status("swap")
	st.replacements = {orig: _card("물기")}
	battle.apply_status(foe, st, 1, foe)
	battle.run_enemy_turn(foe)
	assert_eq(played, ["할퀴기"])

func test_enemy_ranged_targets_a_living_hero():
	_setup([_card("가시", "ranged")], false, 2)
	battle.run_enemy_turn(foe)
	assert_eq(hero.hp, 90)

func test_enemy_self_card_targets_itself():
	var c := CardData.new()
	c.name_loc = {"ko": "웅크리기"}
	c.attack_type = "self"
	var b := BlockEffect.new()
	b.use_flat = true
	b.flat = 5
	c.effects.assign([b])
	_setup([c])
	battle.run_enemy_turn(foe)
	assert_eq(foe.block, 5)

func test_boss_follows_sequence():
	_setup([_card("A"), _card("B")], true)
	for i in 3:
		battle.run_enemy_turn(foe)
		battle.start_round()
	assert_eq(played, ["A", "B", "A"])

func test_boss_unplayable_cancels_and_keeps_order():
	var melee := _card("A", "melee")
	var ranged := _card("B", "ranged")
	_setup([melee, ranged], true, 2)  # 근접 A 는 대상 없음 → 취소, 다음 라운드에 순서상 B
	battle.run_enemy_turn(foe)
	assert_eq(played, [])
	battle.start_round()
	battle.run_enemy_turn(foe)
	assert_eq(played, ["B"])

func test_boss_deck_not_shuffled_or_drawn():
	_setup([_card("A"), _card("B"), _card("C")], true)
	battle.begin_turn(foe)
	assert_eq(foe.hand.map(func(c): return c.loc_name()), ["A"])

func test_enemy_killed_by_bleed_does_nothing():
	_setup([_card("할퀴기")])
	foe.hp = 2
	var d := DamageEffect.new()
	d.use_flat = true
	d.flat = 1
	d.multiplier = StackCountValue.new("bleed")
	d.target = BattleTypes.Target.OWNER
	var t := StatusTrigger.new()
	t.event = Ev.DRAW_PHASE
	t.filter = BattleTypes.Filter.OWNER_IS_ACTOR
	t.effects.assign([d])
	var bleed := Fixture.status("bleed")
	bleed.triggers.assign([t])
	battle.apply_status(foe, bleed, 5, hero)
	battle.run_enemy_turn(foe)
	assert_false(foe.alive)
	assert_eq(hero.hp, 100)
	assert_eq(played, [])


func _heroes_with_aggro(aggros: Array) -> Array[BattleUnit]:
	var hs: Array[BattleUnit] = []
	for i in aggros.size():
		hs.append(Fixture.unit(A, Vector2i(0, i), {"aggro": aggros[i]}))
	return hs

func _ranged_battle(hs: Array[BattleUnit]) -> void:
	foe = Fixture.unit(E, Vector2i(3, 0))
	var units: Array[BattleUnit] = []
	units.append_array(hs)
	units.append(foe)
	battle = Battle.new(units, 11)

func test_ranged_target_never_zero_aggro_when_others_have_aggro():
	var hs := _heroes_with_aggro([0, 0, 100])
	_ranged_battle(hs)
	for i in 50:
		assert_same(battle.enemy_ai.pick_ranged_target(foe), hs[2])

func test_ranged_target_weighted_by_aggro():
	var hs := _heroes_with_aggro([100, 300])
	_ranged_battle(hs)
	var counts := {hs[0]: 0, hs[1]: 0}
	for i in 2000:
		counts[battle.enemy_ai.pick_ranged_target(foe)] += 1
	var ratio := float(counts[hs[1]]) / 2000.0
	assert_between(ratio, 0.70, 0.80)  # 기대값 0.75

func test_ranged_target_uniform_when_all_aggro_zero():
	var hs := _heroes_with_aggro([0, 0])
	_ranged_battle(hs)
	var seen := {}
	for i in 200:
		seen[battle.enemy_ai.pick_ranged_target(foe)] = true
	assert_eq(seen.size(), 2)

func test_ranged_target_ignores_dead():
	var hs := _heroes_with_aggro([999, 1])
	hs[0].alive = false
	_ranged_battle(hs)
	for i in 20:
		assert_same(battle.enemy_ai.pick_ranged_target(foe), hs[1])



func test_enemy_ranged_skips_stealthed_hero():
	_setup([])
	var other := Fixture.unit(A, Vector2i(3, 1))
	var units: Array[BattleUnit] = [hero, other, foe]
	battle = Battle.new(units, 3)
	var st := Fixture.status("stealth")
	st.stealth = true
	battle.apply_status(hero, st, 1, hero)
	for i in 20:
		assert_same(battle.enemy_ai.pick_ranged_target(foe), other)
