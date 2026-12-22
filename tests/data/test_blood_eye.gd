extends GutTest
# 홍연 2단계 혈안 (2026-12-05): 실제 .tres 를 패시브로 걸고 전투에서 코인·레벨·효과를 확인한다.
# 설계: docs/superpowers/specs/2026-12-05-hongyeon-blood-eye-design.md

const A := BattleTypes.Side.ALLY
const E := BattleTypes.Side.ENEMY
const Ev := BattleTypes.Event
const St := BattleTypes.Stat

var EYE: StatusData = load("res://statuses/data/blood_eye.tres")
var BLEED: StatusData = load("res://statuses/data/blood.tres")
var FRENZY: StatusData = load("res://statuses/data/frenzy.tres")
var SCRATCH: CardData = load("res://cards/data/홍연/할퀴기.tres")

var hy: BattleUnit
var foe: BattleUnit       # 적 맨 앞 (3,1)
var foe_back: BattleUnit  # 그 뒤 (2,1) — 할퀴기 두 번째 대상
var battle: Battle

func before_each():
	hy = Fixture.unit(A, Vector2i(3, 1), {"attack": 100, "defense": 50, "max_hp": 100, "max_sp": 3, "crit_rate": 0})
	hy.data.passives.assign([EYE])
	foe = Fixture.unit(E, Vector2i(3, 1), {"max_hp": 1000})
	foe_back = Fixture.unit(E, Vector2i(2, 1), {"max_hp": 1000})
	battle = _new_battle()

func _new_battle() -> Battle:
	var units: Array[BattleUnit] = [hy, foe, foe_back]
	var b := Battle.new(units, 3)
	b.start_battle()
	return b

func _eye() -> StatusInstance:
	return hy.get_status("blood_eye")

func _coins() -> int:
	return hy.stacks_of("blood_eye")

func _play(c: CardData) -> bool:
	hy.hand.append(c)
	hy.sp = 10
	return battle.play_card(hy, c)

## 코인을 채워 차례를 시작하는 것을 반복해 레벨 n 까지 올린다 (코인 0 으로 끝남)
func _reach(n: int) -> void:
	var need := [0, 3, 4, 5, 6]
	while _eye().level < n:
		battle.change_stacks(hy, "blood_eye", need[_eye().level + 1] - _coins())
		battle.begin_turn(hy)
		battle.end_turn(hy)


func test_starts_level0_with_mimong():
	assert_eq([_eye().level, _coins()], [0, 0])
	assert_not_null(hy.get_status("mimong"))
	assert_eq(hy.get_stat(St.MOVE), hy.data.move - 1)
	assert_eq(_eye().notes.size(), 5)
	assert_eq(_eye().highlighted_note, 0)

func test_card_hp_hit_gives_coin_per_hit():
	assert_true(_play(SCRATCH))
	assert_eq(_coins(), 2)

func test_fully_blocked_hit_gives_no_coin():
	foe.block = 999
	foe_back.block = 999
	assert_true(_play(SCRATCH))
	assert_eq(_coins(), 0)

func test_taking_hp_damage_gives_coin():
	battle.apply_damage(foe, hy, 10)
	assert_eq(_coins(), 1)

func test_own_bleed_tick_gives_coin():
	battle.apply_status(foe, BLEED, 3, hy)
	battle.events.emit(BattleEvent.make(Ev.DRAW_PHASE, foe))
	assert_eq(_coins(), 1)

func test_counter_damage_gives_no_card_coin():
	battle.apply_damage(hy, foe, 10, Fixture.status("counter"))
	assert_eq(_coins(), 0)

func test_frenzy_doubles_coin():
	battle.apply_status(hy, FRENZY, 1, hy)
	battle.apply_damage(hy, foe, 10, SCRATCH)
	assert_eq(_coins(), 2)

func test_level_up_on_draw_phase():
	battle.change_stacks(hy, "blood_eye", 3)
	battle.begin_turn(hy)
	assert_eq([_eye().level, _coins(), _eye().highlighted_note], [1, 0, 1])
	assert_null(hy.get_status("mimong"))
	assert_not_null(hy.get_status("bangae"))
	assert_eq(hy.get_stat(St.ATTACK), 110)
	assert_eq(hy.get_stat(St.MOVE), hy.data.move)

func test_mimong_blocks_at_turn_end():
	battle.begin_turn(hy)
	battle.end_turn(hy)
	assert_eq(hy.block, 25)

func test_no_coins_at_level4():
	_reach(4)
	battle.apply_damage(hy, foe, 10, SCRATCH)
	battle.apply_damage(foe, hy, 10)
	assert_eq(_coins(), 0)

func test_hyeoran_hp_loss_starts_next_turn():
	_reach(3)
	var hp := hy.hp
	battle.change_stacks(hy, "blood_eye", 6)
	battle.begin_turn(hy)
	assert_eq(_eye().level, 4)
	assert_eq(hy.hp, hp)
	battle.end_turn(hy)
	battle.begin_turn(hy)
	assert_eq(hy.hp, hp - 5)

func test_level4_actions_next_round():
	_reach(4)
	assert_eq(hy.get_stat(St.ACTIONS), hy.data.actions_per_round + 1)
	battle.start_round()
	assert_eq(battle.turn_order.remaining_units().count(hy), hy.data.actions_per_round + 1)

func test_chunghyeol_vs_bleeding_target():
	_reach(3)
	assert_eq(battle.damage_after_modifiers(hy, foe, 100), 100)
	battle.apply_status(foe, BLEED, 2, hy)
	assert_eq(battle.damage_after_modifiers(hy, foe, 100), 120)
	assert_eq(hy.get_stat(St.MOVE), hy.data.move + 1)

func test_second_battle_resets_blood_eye():
	_reach(2)
	battle = _new_battle()
	assert_eq([_eye().level, _coins(), _eye().highlighted_note], [0, 0, 0])
	assert_not_null(hy.get_status("mimong"))
	assert_null(hy.get_status("bangae"))
	assert_null(hy.get_status("gaean"))
	assert_eq(hy.get_stat(St.ATTACK), 100)

func test_level_statuses_are_hidden():
	for id in ["mimong", "bangae", "gaean", "chunghyeol", "hyeoran"]:
		var st: StatusData = load("res://statuses/data/%s.tres" % id)
		assert_true(st.hidden, id)
		assert_eq(st.tag, BattleTypes.StatusTag.PASSIVE, id)

func test_hongyeon_unit_passives():
	var u: UnitData = load("res://entities/units/hongyeon/hongyeon.tres")
	assert_eq(u.passives.map(func(s): return s.id), ["blood_lust", "nap", "blood_eye"])
	assert_eq(u.deck.map(func(c): return c.loc_name()), ["타격", "타격", "방어", "방어", "할퀴기", "덮치기"])
