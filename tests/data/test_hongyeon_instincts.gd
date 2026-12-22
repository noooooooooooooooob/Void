extends GutTest
# 홍연 3단계 (2026-12-05): 실제 .tres 로 본능 10종·카드 빌드·발톱/하품/눈뜨는 피를 확인한다.
# 설계: docs/superpowers/specs/2026-12-05-hongyeon-instincts-design.md

const A := BattleTypes.Side.ALLY
const E := BattleTypes.Side.ENEMY
const Ev := BattleTypes.Event
const St := BattleTypes.Stat

const INSTINCTS := {
	"fang": "bleed", "blood_scent": "bleed", "fresh_blood": "bleed",
	"taste_of_blood": "frenzy", "wound_power": "frenzy", "enduring_beast": "frenzy", "undying_heart": "frenzy",
	"bristling": "survival", "night_prowl": "link", "hunger": "common",
	"pack": "link",
}
const BUILDS := {
	"할퀴기": "bleed", "깊은 할퀴기": "bleed", "피보라": "bleed", "광포한 할퀴기": "frenzy",
	"덮치기": "common", "몰아세우기": "bleed", "달려들기": "frenzy", "무리 사냥": "link",
	"덧난 상처": "bleed", "곪은 상처": "bleed", "번지는 상처": "bleed", "딱지": "survival",
	"핏빛 표식": "link", "짙은 표식": "bleed", "사냥감 표식": "link", "피 냄새": "link",
	"흡혈": "survival", "탐식": "survival", "피 터뜨리기": "bleed", "들끓는 피": "frenzy",
	"하품": "survival", "웅크린 잠": "survival", "피의 막": "bleed", "잠꼬대": "link",
	"본능의 발톱": "common", "피 묻은 발톱": "bleed", "미친 발톱": "frenzy", "날 선 발톱": "common",
	"사혈": "common", "피를 쏟다": "frenzy", "눈뜨는 피": "common", "수혈": "link",
	"광란": "frenzy", "광분": "frenzy", "피의 광란": "bleed", "굶주린 광란": "survival",
	"광기의 문턱": "frenzy", "열린 문턱": "frenzy", "피의 문턱": "bleed", "버티는 문턱": "survival",
}

var HONGYEON: UnitData = load("res://entities/units/hongyeon/hongyeon.tres")
var EYE: StatusData = load("res://statuses/data/blood_eye.tres")
var LUST: StatusData = load("res://statuses/data/blood_lust.tres")
var BLEED: StatusData = load("res://statuses/data/blood.tres")
var FRENZY: StatusData = load("res://statuses/data/frenzy.tres")

var hy: BattleUnit
var foe: BattleUnit       # 적 맨 앞 (3,1)
var foe_back: BattleUnit  # 그 뒤 (2,1)
var buddy: BattleUnit     # 아군 (3,0)
var battle: Battle

func before_each():
	hy = Fixture.unit(A, Vector2i(3, 1), {"attack": 100, "defense": 50, "max_hp": 100, "max_sp": 3, "crit_rate": 0, "move": 2})
	hy.data.passives.assign([LUST, EYE])
	hy.data.instincts.assign(HONGYEON.instincts)
	buddy = Fixture.unit(A, Vector2i(3, 0), {"max_hp": 100})
	foe = Fixture.unit(E, Vector2i(3, 1), {"max_hp": 1000, "attack": 10, "crit_rate": 0})
	foe_back = Fixture.unit(E, Vector2i(2, 1), {"max_hp": 1000})
	var units: Array[BattleUnit] = [hy, buddy, foe, foe_back]
	battle = Battle.new(units, 3)
	battle.start_battle()

## 홍연 카드(기본·강화) 전부 { 한국어 이름: CardData }
func _all_cards() -> Dictionary:
	var out := {}
	for c in CardPool.load_all("res://cards/data/홍연"):
		for card in [c] + Array(c.upgrades):
			out[card.loc_name()] = card
	return out

func _card(ko_name: String) -> CardData:
	return _all_cards()[ko_name]

func _play(c: CardData, origin: BattleUnit = null) -> bool:
	hy.hand.append(c)
	hy.sp = 10
	return battle.play_card(hy, c, origin)

func _instinct(id: String) -> InstinctData:
	for d in HONGYEON.instincts:
		if d.id == id:
			return d
	return null

## 본능 id 를 바로 고른 것처럼 상태를 건다
func _give(id: String) -> void:
	var d := _instinct(id)
	battle.apply_status(hy, d.status, d.stacks, hy)

func _set_level(n: int) -> void:
	hy.get_status("blood_eye").level = n

func _hits() -> Array:
	var out := []
	battle.events.subscribe(Ev.DAMAGE_DEALT, func(e): if e.actor == hy: out.append(e))
	return out


# --- 데이터 ---

func test_hongyeon_has_eleven_instincts():
	var got := {}
	for d in HONGYEON.instincts:
		assert_not_null(d.status, d.id)
		assert_ne(d.loc_name(), "", d.id)
		assert_ne(d.loc_description(), "", d.id)
		got[d.id] = d.build
	assert_eq(got, INSTINCTS)

func test_all_hongyeon_cards_have_build():
	var cards := _all_cards()
	assert_eq(cards.size(), 40)
	for n in BUILDS:
		assert_true(cards.has(n), n)
		if cards.has(n):
			assert_eq(cards[n].build, BUILDS[n], n)


# --- 혈안 레벨 카드 ---

func test_claws_hits_level_plus_one():
	_set_level(2)
	var hits := _hits()
	assert_true(_play(_card("본능의 발톱")))
	assert_eq(hits.size(), 3)

func test_mad_claws_extra_hit_in_frenzy():
	_set_level(2)
	battle.lose_hp(hy, 80)  # HP 20% → 피의 갈망이 광폭을 건다 (흡혈로 회복해도 40% 아래에 머물게)
	assert_not_null(hy.get_status("frenzy"))
	var hits := _hits()
	assert_true(_play(_card("미친 발톱")))
	assert_eq(hits.size(), 4)

func test_bloody_claws_bleed_per_hit():
	_set_level(2)
	assert_true(_play(_card("피 묻은 발톱")))
	assert_eq(foe.stacks_of("bleed"), 3)

func test_yawn_draws_only_in_mimong():
	hy.deck.assign([_card("할퀴기"), _card("할퀴기")])
	var before := hy.hand.size()
	assert_true(_play(_card("하품")))
	assert_eq(hy.block, 50)
	assert_eq(hy.hand.size(), before + 1, "미몽 → 1장 드로우")
	battle.remove_status(hy, "mimong")
	before = hy.hand.size()
	assert_true(_play(_card("웅크린 잠")))
	assert_eq(hy.block, 50 + 80)
	assert_eq(hy.hand.size(), before, "미몽 아님 → 드로우 없음")

func test_blood_membrane_block_is_enemy_bleed_sum_min_def():
	assert_true(_play(_card("피의 막")))
	assert_eq(hy.block, 50, "출혈 0 → 방어 100%")
	hy.block = 0
	battle.apply_status(foe, BLEED, 40, hy)
	battle.apply_status(foe_back, BLEED, 30, hy)
	assert_true(_play(_card("피의 막")))
	assert_eq(hy.block, 70)

func test_sleep_talk_shields_ally_and_self():
	assert_true(_play(_card("잠꼬대"), buddy))
	assert_eq([hy.block, buddy.block], [50, 50])

func test_awakening_blood_levels_up_and_queues_pick():
	var hp := hy.hp
	assert_true(_play(_card("눈뜨는 피")))
	assert_eq(hy.hp, hp - 5)
	assert_eq(hy.get_status("blood_eye").level, 1)
	assert_eq(hy.stacks_of("blood_eye"), 0)
	assert_eq(hy.pending_instinct_picks, 1)


# --- 본능 10종 ---

func test_fang():
	_give("fang")
	assert_true(_play(_card("본능의 발톱")))
	assert_eq(foe.stacks_of("bleed"), 1)

func test_blood_scent():
	_give("blood_scent")
	battle.apply_status(foe, BLEED, 1, hy)
	battle.apply_damage(hy, foe, 100)
	assert_eq(foe.hp, 1000 - 120)

func test_fresh_blood():
	_give("fresh_blood")
	battle.events.emit(BattleEvent.make(Ev.END_PHASE, hy))
	assert_eq([foe.stacks_of("bleed"), foe_back.stacks_of("bleed")], [1, 1])

func test_taste_of_blood_threshold_60():
	battle.lose_hp(hy, 45)
	assert_null(hy.get_status("frenzy"))
	_give("taste_of_blood")
	assert_not_null(hy.get_status("frenzy"))

func test_wound_power_stacks_cap_and_clear():
	_give("wound_power")
	var strike := CardData.new()
	strike.category = "attack"
	for i in 7:
		battle.apply_damage(foe, hy, 1, strike)
	assert_eq(hy.stacks_of("instinct_wound_power_stack"), 5)
	battle.apply_damage(hy, foe, 100)
	assert_eq(foe.hp, 1000 - 150)
	battle.events.emit(BattleEvent.make(Ev.TURN_END, hy))
	assert_null(hy.get_status("instinct_wound_power_stack"))

func test_enduring_beast_only_in_frenzy():
	_give("enduring_beast")
	hy.block = 0
	battle.apply_damage(foe, hy, 10)
	assert_eq(hy.hp, 90)
	battle.lose_hp(hy, 60)  # HP 30 → 광폭
	assert_not_null(hy.get_status("frenzy"))
	battle.apply_damage(foe, hy, 10)
	assert_eq(hy.hp, 22)

func test_undying_heart_once_then_hold_until_my_turn():
	_give("undying_heart")
	battle.apply_damage(foe, hy, 500)
	assert_eq([hy.hp, hy.alive], [1, true])
	assert_null(hy.get_status("instinct_undying_heart"))
	assert_not_null(hy.get_status("instinct_undying_hold"))
	battle.apply_damage(foe, hy, 500)
	assert_eq([hy.hp, hy.alive], [1, true], "같은 라운드엔 버팀")
	battle.events.emit(BattleEvent.make(Ev.TURN_START, hy))
	assert_null(hy.get_status("instinct_undying_hold"))
	battle.apply_damage(foe, hy, 500)
	assert_false(hy.alive)

func test_bristling_counters_ranged_card():
	_give("bristling")
	var shot := CardData.new()
	shot.attack_type = "ranged"
	battle.apply_damage(foe, hy, 5, shot)
	assert_eq(foe.hp, 1000 - 30)

func test_night_prowl_first_attack_after_move():
	_give("night_prowl")
	assert_eq(hy.get_stat(St.MOVE), hy.data.move - 1 + 1, "미몽 −1, 야행 +1")
	hy.move_left = 5
	assert_true(battle.move_unit(hy, Vector2i(2, 1)))
	assert_not_null(hy.get_status("instinct_night_prowl_ready"))
	var strike := CardData.new()
	strike.category = "attack"
	strike.attack_type = "self"
	var d := DamageEffect.new()
	d.percent = 100
	d.can_crit = false
	d.target = BattleTypes.Target.ALL_ENEMIES
	strike.effects.assign([d])
	assert_true(_play(strike))
	assert_eq(foe.hp, 1000 - 120)
	assert_null(hy.get_status("instinct_night_prowl_ready"))

func test_hunger_on_kill_not_bleed_kill():
	_give("hunger")
	hy.deck.assign([_card("할퀴기"), _card("할퀴기")])
	hy.sp = 0
	var hand := hy.hand.size()
	battle.apply_damage(hy, foe, 5000)
	assert_eq(hy.sp, 2)
	assert_eq(hy.hand.size(), hand + 1)
	battle.apply_damage(null, foe_back, 5000, BLEED, hy)
	assert_eq(hy.sp, 2, "출혈로 죽은 건 제외")
