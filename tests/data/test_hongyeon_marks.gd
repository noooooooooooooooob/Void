extends GutTest
# 홍연 4단계 (2026-12-08): 실제 .tres 로 표식·덮치기 카드와 무리의 본능을 확인한다.
# 설계: docs/superpowers/specs/2026-12-08-hongyeon-marks-pounce-design.md

const A := BattleTypes.Side.ALLY
const E := BattleTypes.Side.ENEMY
const Ev := BattleTypes.Event

var HONGYEON: UnitData = load("res://entities/units/hongyeon/hongyeon.tres")

var hy: BattleUnit
var bram: BattleUnit      # 아군 (3,0)
var foe: BattleUnit       # 적 맨 앞 (3,1)
var foe_back: BattleUnit  # 그 뒤 (2,1)
var foe_top: BattleUnit   # 적 (3,0)
var battle: Battle

func before_each():
	hy = Fixture.unit(A, Vector2i(3, 1), {"attack": 100, "defense": 50, "max_hp": 100, "max_sp": 3, "crit_rate": 0})
	bram = Fixture.unit(A, Vector2i(3, 0), {"attack": 10, "max_hp": 100, "crit_rate": 0})
	foe = Fixture.unit(E, Vector2i(3, 1), {"max_hp": 1000, "crit_rate": 0})
	foe_back = Fixture.unit(E, Vector2i(2, 1), {"max_hp": 1000})
	foe_top = Fixture.unit(E, Vector2i(3, 0), {"max_hp": 1000})
	var units: Array[BattleUnit] = [hy, bram, foe, foe_back, foe_top]
	battle = Battle.new(units, 3)
	battle.start_battle()

func _card(ko_name: String) -> CardData:
	for c in CardPool.load_all("res://cards/data/홍연"):
		for card in [c] + Array(c.upgrades):
			if card.loc_name() == ko_name:
				return card
	return null

func _play(c: CardData, origin: BattleUnit = null, dash_to := BattleTypes.NO_CELL) -> bool:
	hy.hand.append(c)
	hy.sp = 10
	return battle.play_card(hy, c, origin, dash_to)

func _stacks(u: BattleUnit, id: String) -> int:
	var inst := u.get_status(id)
	return inst.stacks if inst else 0

## 카드 피해로 한 대 (출처 = 빈 카드)
func _hit(by: BattleUnit, t: BattleUnit, amount := 1) -> void:
	battle.apply_damage(by, t, amount, CardData.new())


# --- 핏빛 표식 계열 ---

func test_mark_bleeds_on_any_hit_three_per_round():
	assert_true(_play(_card("핏빛 표식"), foe_top))
	assert_eq(_stacks(foe_top, "mark_bleed"), 1)
	_hit(bram, foe_top)
	_hit(hy, foe_top)
	assert_eq(_stacks(foe_top, "bleed"), 2)
	_hit(bram, foe_top)
	_hit(bram, foe_top)
	assert_eq(_stacks(foe_top, "bleed"), 3)
	assert_same(foe_top.get_status("bleed").applier, hy)

func test_mark_gone_after_round():
	_play(_card("핏빛 표식"), foe_top)
	battle.events.emit(BattleEvent.make(Ev.ROUND_END))
	assert_null(foe_top.get_status("mark_bleed"))

func test_deep_mark_bleeds_two_and_keeps_higher():
	_play(_card("짙은 표식"), foe_top)
	_play(_card("핏빛 표식"), foe_top)
	assert_eq(_stacks(foe_top, "mark_bleed"), 2)
	_hit(bram, foe_top)
	assert_eq(_stacks(foe_top, "bleed"), 2)

func test_prey_mark_boosts_attacks_not_bleed():
	_play(_card("사냥감 표식"), foe_top)
	assert_not_null(foe_top.get_status("prey_mark"))
	var before := foe_top.hp
	battle.apply_damage(bram, foe_top, 10, CardData.new())
	assert_eq(before - foe_top.hp, 12)
	before = foe_top.hp
	battle.apply_damage(null, foe_top, 10, load("res://statuses/data/blood.tres"), hy)
	assert_eq(before - foe_top.hp, 10)

func test_blood_scent_card_moves_to_target_row_and_draws():
	hy.deck.assign([_card("할퀴기")])
	var hand_before := hy.hand.size()
	# 홍연 (3,1) → 대상 foe_top 행 0. (3,0) 은 브람 → 가장 가까운 (2,0)
	assert_true(_play(_card("피 냄새"), foe_top))
	assert_eq(hy.cell, Vector2i(2, 0))
	assert_eq(_stacks(foe_top, "mark_bleed"), 1)
	assert_eq(hy.hand.size(), hand_before + 1)


# --- 덮치기 계열 ---

func test_pounce_moves_and_hits():
	assert_true(_play(_card("덮치기"), null, Vector2i(2, 0)))
	assert_eq(hy.cell, Vector2i(2, 0))
	assert_eq(foe_top.hp, 1000 - 80)
	assert_eq(foe.hp, 1000)

func test_drive_pushes_or_bleeds():
	# 행 1: foe(3,1) 뒤에 foe_back(2,1) → 막힘 → 출혈 4
	assert_true(_play(_card("몰아세우기"), null, Vector2i(3, 1)))
	assert_eq(foe.cell, Vector2i(3, 1))
	assert_eq(_stacks(foe, "bleed"), 4)
	# 행 0: foe_top(3,0) 뒤 비어 있음 → 밀림
	assert_true(_play(_card("몰아세우기"), null, Vector2i(2, 0)))
	assert_eq(foe_top.cell, Vector2i(2, 0))
	assert_eq(_stacks(foe_top, "bleed"), 0)

func test_lunge_bonus_per_cell():
	# (3,1) → (2,2) 2칸 → 80% × 1.5 = 120. 행 2 에 적이 없으니 적 하나를 둔다
	var foe_low := Fixture.unit(E, Vector2i(3, 2), {"max_hp": 1000})
	var units: Array[BattleUnit] = [hy, bram, foe, foe_back, foe_top, foe_low]
	battle = Battle.new(units, 3)
	battle.start_battle()
	assert_true(_play(_card("달려들기"), null, Vector2i(2, 2)))
	assert_eq(foe_low.hp, 1000 - 120)

func test_pack_hunt_bonus_when_ally_hit_first():
	_hit(bram, foe)
	var before := foe.hp
	assert_true(_play(_card("무리 사냥"), null, Vector2i(3, 1)))
	assert_eq(before - foe.hp, 128)
	before = foe_top.hp
	assert_true(_play(_card("무리 사냥"), null, Vector2i(2, 0)))
	assert_eq(before - foe_top.hp, 80)


# --- 무리의 본능 ---

func test_pack_instinct_marks_on_ally_hit():
	var pack: InstinctData
	for d in HONGYEON.instincts:
		if d.id == "pack":
			pack = d
	assert_not_null(pack)
	battle.apply_status(hy, pack.status, pack.stacks, hy)
	_hit(bram, foe)
	assert_eq(_stacks(foe, "mark_bleed"), 1)
	assert_same(foe.get_status("mark_bleed").applier, hy)
	_hit(hy, foe_top)
	assert_null(foe_top.get_status("mark_bleed"))

func test_mark_gone_after_round_even_after_three_hits():
	_play(_card("핏빛 표식"), foe_top)
	for i in 3:
		_hit(bram, foe_top)
	battle.events.emit(BattleEvent.make(Ev.ROUND_END))
	assert_null(foe_top.get_status("mark_bleed"))
