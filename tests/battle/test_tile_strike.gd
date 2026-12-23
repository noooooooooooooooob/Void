extends GutTest
# 칸 공격(CardData.tile_strike)과 지목 공격 (설계 docs/superpowers/specs/2026-12-24-tile-strike-design.md)

const A := BattleTypes.Side.ALLY
const E := BattleTypes.Side.ENEMY

var hero: BattleUnit
var friend: BattleUnit
var foe: BattleUnit
var battle: Battle

func _shot(tile: bool, area: Array[Vector2i] = []) -> CardData:
	var c := CardData.new()
	c.name_loc = {"ko": "칸" if tile else "지목"}
	c.attack_type = "ranged"
	c.sp = 0
	c.tile_strike = tile
	c.area = area
	var d := DamageEffect.new()
	d.percent = 10.0
	c.effects.assign([d])
	return c

# 어그로로 언제나 hero 를 노리게 한다
func _setup(deck: Array, actions := 1) -> void:
	hero = Fixture.unit(A, Vector2i(3, 0), {"aggro": 100, "max_hp": 100})
	friend = Fixture.unit(A, Vector2i(0, 2), {"aggro": 0, "max_hp": 100})
	foe = Fixture.unit(E, Vector2i(3, 1), {"attack": 100, "actions_per_round": actions})
	foe.data.deck.assign(deck)
	var units: Array[BattleUnit] = [hero, friend, foe]
	battle = Battle.new(units, 5)
	battle.start_battle()

func test_tile_strike_stays_on_the_tile():
	_setup([_shot(true)])
	assert_true(foe.intents[0].is_tile_strike())
	assert_true(battle.force_move(hero, Vector2i(2, 0)))
	watch_signals(battle)
	battle.run_enemy_turn(foe)
	assert_eq(hero.hp, 100)
	assert_signal_emitted_with_parameters(battle, "strike_evaded", [foe, Vector2i(3, 0)])

func test_someone_else_on_the_tile_is_hit():
	_setup([_shot(true)])
	battle.force_move(hero, Vector2i(2, 0))
	assert_true(battle.force_move(friend, Vector2i(3, 0)))
	battle.run_enemy_turn(foe)
	assert_eq(hero.hp, 100)
	assert_lt(friend.hp, 100)

func test_targeted_shot_follows_the_unit():
	_setup([_shot(false)])
	assert_false(foe.intents[0].is_tile_strike())
	battle.force_move(hero, Vector2i(2, 0))
	battle.run_enemy_turn(foe)
	assert_lt(hero.hp, 100)

func test_one_enemy_mixes_both():
	_setup([_shot(true), _shot(false)], 2)
	assert_eq(foe.intents.size(), 2)
	assert_eq(foe.intents.filter(func(i): return i.is_tile_strike()).size(), 1)

func test_stealth_and_taunt_do_not_cancel_it():
	for taunt in [false, true]:
		_setup([_shot(true)])
		# 예고한 뒤에 은신하거나 다른 아군이 도발해도 칸은 그대로 맞는다
		var st := Fixture.status("t")
		st.set("taunts" if taunt else "stealth", true)
		battle.apply_status(friend if taunt else hero, st, 1, null)
		battle.run_enemy_turn(foe)
		assert_lt(hero.hp, 100, "taunt %s" % taunt)
		assert_eq(friend.hp, 100)

func test_area_is_clipped_to_the_grid():
	_setup([_shot(true, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)])])
	assert_eq(foe.intents[0].locked_tiles, [Vector2i(3, 0), Vector2i(3, 1)] as Array[Vector2i])

func test_area_without_center_spares_the_target():
	_setup([_shot(true, [Vector2i(-1, 0)])])
	assert_false(foe.intents[0].covers(Vector2i(3, 0)))
	assert_true(foe.intents[0].covers(Vector2i(2, 0)))
	battle.run_enemy_turn(foe)
	assert_eq(hero.hp, 100)

func test_no_draw_reward_without_dodge_rewards():
	_setup([_shot(true)])
	hero.move_left = 2
	hero.deck.assign([_shot(false)])
	var before := hero.hand.size()
	assert_false(battle.dodge_rewards)
	assert_true(battle.move_unit(hero, Vector2i(2, 0)))
	assert_eq(hero.hand.size(), before)
