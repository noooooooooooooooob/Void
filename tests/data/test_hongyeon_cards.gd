extends GutTest
# 홍연 1단계 카드 데이터 (2026-12-04): 실제 .tres 를 불러 전투에서 써 보고 수치를 확인한다.
# 설계: docs/superpowers/specs/2026-12-04-hongyeon-cards-1-design.md

const A := BattleTypes.Side.ALLY
const E := BattleTypes.Side.ENEMY
const Ev := BattleTypes.Event
const DIR := "res://cards/data/홍연/"

var BLEED: StatusData = load("res://statuses/data/blood.tres")
var FRENZY: StatusData = load("res://statuses/data/frenzy.tres")

var hy: BattleUnit
var buddy: BattleUnit
var foe: BattleUnit       # 적 맨 앞 (3,1) — 근접 대상
var foe_back: BattleUnit  # 그 뒤 (2,1) — 화면에서 오른쪽
var foe_up: BattleUnit    # (3,0)
var foe_down: BattleUnit  # (3,2)
var battle: Battle

func before_each():
	hy = Fixture.unit(A, Vector2i(3, 1), {"attack": 100, "defense": 50, "max_hp": 100, "max_sp": 3, "crit_rate": 0})
	buddy = Fixture.unit(A, Vector2i(2, 0))
	foe = Fixture.unit(E, Vector2i(3, 1), {"max_hp": 1000})
	foe_back = Fixture.unit(E, Vector2i(2, 1), {"max_hp": 1000})
	foe_up = Fixture.unit(E, Vector2i(3, 0), {"max_hp": 1000})
	foe_down = Fixture.unit(E, Vector2i(3, 2), {"max_hp": 1000})
	var units: Array[BattleUnit] = [hy, buddy, foe, foe_back, foe_up, foe_down]
	battle = Battle.new(units, 3)

## 카드 파일 이름(기본 카드) 또는 그 upgrades[up]
func _card(file: String, up := -1) -> CardData:
	var c: CardData = load(DIR + file + ".tres")
	return c if up < 0 else c.upgrades[up]

## 손패에 넣고 SP 를 넉넉히 준 뒤 쓴다
func _play(c: CardData, origin: BattleUnit = null) -> bool:
	hy.hand.append(c)
	hy.sp = 10
	return battle.play_card(hy, c, origin)

func _bleed(u: BattleUnit, n: int) -> void:
	battle.apply_status(u, BLEED, n, hy)

func _frenzy() -> void:
	battle.apply_status(hy, FRENZY, 1, hy)

func _emit(type: int, who: BattleUnit) -> void:
	battle.events.emit(BattleEvent.make(type, who))


# --- 할퀴기 ---

func test_scratch():
	assert_true(_play(_card("할퀴기")))
	assert_eq([foe.hp, foe_back.hp, foe_up.hp], [940, 940, 1000])
	assert_eq([foe.stacks_of("bleed"), foe_back.stacks_of("bleed")], [3, 3])

func test_deep_scratch():
	assert_true(_play(_card("할퀴기", 0)))
	assert_eq([foe.hp, foe_back.hp], [950, 1000])
	assert_eq(foe.stacks_of("bleed"), 5)

func test_blood_spray():
	assert_true(_play(_card("할퀴기", 1)))
	for u in [foe, foe_back, foe_up, foe_down]:
		assert_eq(u.hp, 960)
		assert_eq(u.stacks_of("bleed"), 3)

func test_frenzied_scratch_without_frenzy():
	assert_true(_play(_card("할퀴기", 2)))
	assert_eq(foe.hp, 940)
	assert_eq(foe.stacks_of("bleed"), 3)

func test_frenzied_scratch_with_frenzy():
	_frenzy()
	assert_true(_play(_card("할퀴기", 2)))
	assert_eq(foe.hp, 1000 - 72 - 72)
	assert_eq(foe.stacks_of("bleed"), 6)


# --- 덧난 상처 ---

func test_festering():
	_bleed(foe, 4)
	assert_true(_play(_card("덧난 상처"), foe))
	assert_eq(foe.stacks_of("bleed"), 8)

func test_festering_without_bleed():
	assert_true(_play(_card("덧난 상처"), foe))
	assert_null(foe.get_status("bleed"))

func test_spreading():
	_bleed(foe, 4)
	_bleed(foe_up, 2)
	assert_true(_play(_card("덧난 상처", 1), foe))
	assert_eq([foe.stacks_of("bleed"), foe_up.stacks_of("bleed")], [8, 4])

func test_scab():
	_bleed(foe, 4)
	assert_true(_play(_card("덧난 상처", 2), foe))
	assert_eq(foe.stacks_of("bleed"), 8)
	assert_eq(hy.block, 4)


# --- 흡혈 ---

func test_drain():
	_bleed(foe, 6)
	hy.hp = 50
	assert_true(_play(_card("흡혈")))
	assert_eq(foe.hp, 940)
	assert_eq(hy.hp, 53)

func test_drain_small_bleed():
	_bleed(foe, 1)
	hy.hp = 50
	_play(_card("흡혈"))
	assert_eq(hy.hp, 51)  # 0.5 → 최소 1

func test_drain_no_bleed():
	hy.hp = 50
	_play(_card("흡혈"))
	assert_eq(hy.hp, 50)

func test_gorge():
	_bleed(foe, 6)
	hy.hp = 50
	_play(_card("흡혈", 0))
	assert_eq(hy.hp, 56)

func test_burst():
	_bleed(foe, 6)
	_play(_card("흡혈", 1))
	assert_eq(foe.hp, 1000 - 66)
	assert_eq(foe.stacks_of("bleed"), 6)

func test_boiling_blood():
	_bleed(foe, 6)
	_play(_card("흡혈", 2))
	assert_eq(hy.stacks_of("boiling_blood"), 3)
	_play(_card("할퀴기"))
	assert_eq(foe.hp, 1000 - 60 - 63)
	_emit(Ev.TURN_END, hy)
	assert_null(hy.get_status("boiling_blood"))


# --- 사혈 ---

func test_bloodletting():
	hy.hp = 50
	var c := _card("사혈")
	hy.hand.append(c)
	hy.sp = 0
	assert_true(battle.play_card(hy, c))
	assert_eq([hy.hp, hy.sp], [40, 1])

func test_bloodletting_needs_more_hp_than_cost():
	hy.hp = 10
	var c := _card("사혈")
	hy.hand.append(c)
	assert_eq(battle.can_play(hy, c), "cost")

func test_pour_blood():
	hy.hp = 50
	var c := _card("사혈", 0)
	hy.hand.append(c)
	hy.sp = 0
	assert_true(battle.play_card(hy, c))
	assert_eq([hy.hp, hy.sp], [45, 1])

func test_transfusion():
	assert_true(_play(_card("사혈", 2), buddy))
	assert_eq(hy.hp, 95)
	buddy.sp = 3
	_emit(Ev.DRAW_PHASE, buddy)
	assert_eq(buddy.sp, 4)
	buddy.sp = 3
	_emit(Ev.DRAW_PHASE, buddy)
	assert_eq(buddy.sp, 3)


# --- 광란 ---

func test_frenzy_card():
	_play(_card("광란"))
	assert_eq(foe.hp, 930)
	hy.hp = 65
	_play(_card("광란"))
	assert_eq(foe.hp, 930 - 91)

func test_rage():
	hy.hp = 65
	_play(_card("광란", 0))
	assert_eq(foe.hp, 1000 - 101)

func test_bloody_frenzy():
	_play(_card("광란", 1))
	assert_null(foe.get_status("bleed"))
	hy.hp = 65
	_play(_card("광란", 1))
	assert_eq(foe.hp, 1000 - 70 - 91)
	assert_eq(foe.stacks_of("bleed"), 3)

func test_hungry_frenzy():
	hy.hp = 65
	_play(_card("광란", 2))
	assert_eq(foe.hp, 1000 - 91)
	assert_eq(hy.hp, 65 + 22)


# --- 광기의 문턱 ---

func test_threshold_needs_frenzy():
	var c := _card("광기의 문턱")
	hy.hand.append(c)
	hy.sp = 10
	assert_eq(battle.can_play(hy, c), "condition")

func test_threshold():
	_frenzy()
	var c := _card("광기의 문턱")
	assert_true(_play(c))
	assert_true(hy.exiled.has(c))
	hy.sp = 3
	_emit(Ev.DRAW_PHASE, hy)
	assert_eq(hy.sp, 4)
	hy.sp = 3
	_emit(Ev.DRAW_PHASE, hy)
	assert_eq(hy.sp, 4)  # 전투 끝까지 유지

func test_threshold_stacks():
	var c := _card("광기의 문턱", 0)
	_play(c)
	_play(c)
	hy.sp = 3
	_emit(Ev.DRAW_PHASE, hy)
	assert_eq(hy.sp, 5)

func test_open_threshold_without_frenzy():
	var c := _card("광기의 문턱", 0)
	hy.hand.append(c)
	hy.sp = 10
	assert_eq(battle.can_play(hy, c), "")

func test_blood_threshold():
	_frenzy()
	assert_true(_play(_card("광기의 문턱", 1)))
	_emit(Ev.DRAW_PHASE, hy)
	for u in [foe, foe_back, foe_up, foe_down]:
		assert_eq(u.stacks_of("bleed"), 2)

func test_enduring_threshold():
	_frenzy()
	assert_true(_play(_card("광기의 문턱", 2)))
	_emit(Ev.DRAW_PHASE, hy)
	assert_eq(hy.block, 25)


# --- 키워드·유닛 ---

func test_opening_keyword_has_deck_top_rule():
	var kw: KeywordData = load("res://cards/keywords/개전.tres")
	assert_true(kw.rules.any(func(r): return r is DeckTopRule))

func test_hongyeon_unit():
	var u: UnitData = load("res://entities/units/hongyeon/hongyeon.tres")
	var names := u.deck.map(func(c): return c.loc_name() if c else "(없음)")
	assert_eq(names, ["타격", "타격", "방어", "방어", "할퀴기", "덮치기"])
	var ids := u.passives.map(func(s): return s.id)
	assert_true(ids.has("blood_lust") and ids.has("nap"))
