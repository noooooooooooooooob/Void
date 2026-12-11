extends GutTest
# 개전 키워드 (홍연 1단계 2026-12-04): 섞은 뒤 덱 맨 위로

const A := BattleTypes.Side.ALLY

var me: BattleUnit
var battle: Battle

func _plain(n: String) -> CardData:
	var c := CardData.new()
	c.name_loc = {"ko": n}
	return c

func _opening(n: String) -> CardData:
	var c := _plain(n)
	c.keywords = PackedStringArray(["kw_open"])
	return c

func _setup(deck: Array, seed := 1) -> void:
	var data := UnitData.new()
	data.deck.assign(deck)
	me = BattleUnit.new(data, A, Vector2i(0, 0))
	var units: Array[BattleUnit] = [me]
	battle = Battle.new(units, seed)
	var kw := KeywordData.new()
	kw.id = "kw_open"
	kw.rules = [DeckTopRule.new()] as Array[KeywordRule]
	battle.keyword_cache["kw_open"] = kw


func test_deck_top_card_first_after_prepare():
	var open := _opening("개전")
	for s in [1, 2, 3, 4, 5, 6, 7, 8]:
		_setup([_plain("a"), _plain("b"), _plain("c"), open, _plain("d"), _plain("e")], s)
		battle.deck_rules.prepare(me)
		assert_same(me.deck[0], open, "seed %d" % s)

func test_two_deck_top_cards_keep_relative_order():
	var o1 := _opening("개전1")
	var o2 := _opening("개전2")
	for s in [1, 2, 3, 4, 5]:
		_setup([_plain("a"), o1, _plain("b"), o2, _plain("c")], s)
		battle.deck_rules.prepare(me)
		assert_true(me.deck.slice(0, 2).has(o1) and me.deck.slice(0, 2).has(o2), "seed %d" % s)
		assert_eq(me.deck.size(), 5)

func test_deck_top_after_reshuffle():
	var open := _opening("개전")
	_setup([])
	me.deck.clear()
	me.discard.assign([_plain("a"), _plain("b"), open, _plain("c")])
	battle.draw(me, 1)
	assert_same(me.hand[0], open)

func test_reshuffle_without_deck_top_card_ok():
	var open := _opening("개전")
	_setup([])
	me.deck.clear()
	me.hand.assign([open])
	me.discard.assign([_plain("a"), _plain("b")])
	battle.draw(me, 2)
	assert_eq(me.hand.size(), 3)
	assert_eq(me.deck.size(), 0)

func test_keyword_lookup_shared_by_battle():
	_setup([])
	assert_eq(battle.keyword("kw_open").id, "kw_open")
