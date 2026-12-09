extends GutTest
# BattleHistory: 전투 하나의 카드 사용·피해 기록과 질문 (설계 2026-12-10-battle-history-design.md)

const A := BattleTypes.Side.ALLY
const E := BattleTypes.Side.ENEMY

var h: BattleHistory
var me: BattleUnit
var foe: BattleUnit

func before_each():
	h = BattleHistory.new()
	me = Fixture.unit(A, Vector2i(3, 1))
	foe = Fixture.unit(E, Vector2i(3, 1))

func _card(build := "none") -> CardData:
	var c := CardData.new()
	c.build = build
	return c


func test_build_counts_skip_none_and_other_units():
	h.record_card(me, _card("bleed"))
	h.record_card(me, _card("bleed"))
	h.record_card(me, _card())
	h.record_card(foe, _card("frenzy"))
	assert_eq(h.build_counts(me), {"bleed": 2})

func test_attackers_this_round_only_card_damage_with_actor():
	var other := Fixture.unit(A, Vector2i(2, 1))
	h.record_damage(me, foe, _card(), 5)
	h.record_damage(other, foe, null, 5)  # 출처가 카드가 아님
	h.record_damage(null, foe, _card(), 5)  # 행위자 없음
	h.record_damage(me, foe, _card(), 3)  # 겹침
	assert_eq(h.attackers_this_round(foe), [me] as Array[BattleUnit])
	assert_eq(h.attackers_this_round(me), [] as Array[BattleUnit])

func test_new_round_forgets_attackers_but_keeps_builds():
	h.record_damage(me, foe, _card(), 5)
	h.record_card(me, _card("bleed"))
	h.next_round()
	assert_eq(h.round, 1)
	assert_eq(h.attackers_this_round(foe), [] as Array[BattleUnit])
	assert_eq(h.build_counts(me), {"bleed": 1})

func test_clear():
	h.next_round()
	h.record_card(me, _card("bleed"))
	h.clear()
	assert_eq(h.round, 0)
	assert_eq(h.build_counts(me), {})

func test_battle_records_and_start_battle_clears():
	var b := Battle.new([me, foe] as Array[BattleUnit], 1)
	b.start_battle()
	var r := b.history.round
	assert_gt(r, 0, "start_battle 이 첫 라운드를 연다")
	b.apply_damage(me, foe, 5, _card())
	assert_eq(b.history.attackers_this_round(foe), [me] as Array[BattleUnit])
	b.start_round()
	assert_eq(b.history.round, r + 1)
	assert_eq(b.history.attackers_this_round(foe), [] as Array[BattleUnit])
	b.start_battle()
	assert_eq(b.history.round, 1)
