extends GutTest
# 산 신사 적 3마리의 시험용 덱: 근접 / 칸 공격 / 지목이 한 전투에 다 나온다 (설계 2026-12-24-tile-strike-design.md)

const UNITS := "res://entities/units/enemies/mountain_shrine/%s/%s.tres"
const CARDS := "res://cards/enemy/mountain_shrine/%s.tres"

func _names(unit: String) -> Array:
	var u: UnitData = load(UNITS % [unit, unit])
	return u.deck.map(func(c): return c.loc_name())

func test_decks():
	assert_eq(_names("cracked_komainu"), ["석상 물기", "석상 물기", "석상 물기", "방어"])
	assert_eq(_names("vengeful_miko"), ["저주 부적", "저주 부적", "원혼 물결", "방어"])
	assert_eq(_names("paper_lantern"), ["등불 쏘기", "등불 쏘기", "등불 쏘기", "방어"])

func test_cards():
	var expected := {
		"석상 물기": ["melee", false, []], "저주 부적": ["ranged", true, []],
		"원혼 물결": ["ranged", true, [Vector2i(0, 0), Vector2i(-1, 0)]], "등불 쏘기": ["ranged", false, []]}
	for name in expected:
		var c: CardData = load(CARDS % name)
		assert_eq(c.category, "enemy", name)
		assert_eq([c.attack_type, c.tile_strike, Array(c.area)], expected[name], name)
		assert_eq(EnemyIntent.kind_of(c), EnemyIntent.Kind.ATTACK, name)

func test_shared_cards_and_pool_are_untouched():
	assert_false((load("res://cards/data/common/사격.tres") as CardData).tile_strike)
	for c in CardPool.load_all():
		assert_ne(c.category, "enemy", c.loc_name())
