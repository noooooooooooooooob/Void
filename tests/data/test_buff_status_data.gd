extends GutTest
# 노션 버프 상태 DB 를 옮긴 상태 데이터(statuses/data/*.tres) 확인 (설계 2026-12-02-buff-statuses-design.md)

const Tag := BattleTypes.StatusTag
const Ev := BattleTypes.Event
const S := BattleTypes.Stat
const K := BattleTypes.ModKind

# [id, 태그, 수치 −1 되는 이벤트 (없으면 -1)]
const TABLE := [
	["frenzy", Tag.BUFF, -1], ["nap", Tag.PASSIVE, -1], ["undying", Tag.BUFF, -1], ["immune", Tag.BUFF, -1],
	["keen", Tag.BUFF, Ev.TURN_END], ["haste", Tag.BUFF, Ev.TURN_END], ["slow", Tag.DEBUFF, Ev.TURN_END],
	["root", Tag.DEBUFF, Ev.TURN_END], ["weak", Tag.DEBUFF, Ev.TURN_END],
	["seal_attack", Tag.DEBUFF, Ev.TURN_END], ["seal_skill", Tag.DEBUFF, Ev.TURN_END], ["seal_special", Tag.DEBUFF, Ev.TURN_END],
	["regen", Tag.BUFF, Ev.TURN_START], ["counter", Tag.BUFF, Ev.TURN_START], ["stealth", Tag.BUFF, Ev.TURN_START],
	["protect", Tag.BUFF, Ev.TURN_START], ["vulnerable", Tag.DEBUFF, Ev.TURN_START],
	["heal_cut", Tag.DEBUFF, Ev.TURN_START], ["crack", Tag.DEBUFF, Ev.TURN_START],
	["focus", Tag.BUFF, Ev.STANDBY_PHASE], ["drained", Tag.DEBUFF, Ev.STANDBY_PHASE], ["hinder", Tag.DEBUFF, Ev.STANDBY_PHASE],
]

# 상태 칸 값
const FIELDS := {
	"frenzy": {"damage_dealt_percent": 20.0, "lifesteal_percent": 10.0, "uses_stacks": false},
	"undying": {"prevents_death": true}, "immune": {"blocks_debuffs": true}, "stealth": {"stealth": true},
	"protect": {"damage_taken_percent": -25.0}, "vulnerable": {"damage_taken_percent": 25.0},
	"weak": {"damage_dealt_percent": -25.0}, "heal_cut": {"heal_received_percent": -50.0},
	"crack": {"block_gained_percent": -50.0}, "hinder": {"draw_change": -1},
	"seal_attack": {"sealed_category": "attack"}, "seal_skill": {"sealed_category": "skill"},
	"seal_special": {"sealed_category": "special"},
}

# 스탯 보정 [스탯, 방식, 양]
const MODS := {
	"keen": [[S.CRIT_RATE, K.FLAT, 20.0]], "haste": [[S.SPEED, K.FLAT, 2.0]], "slow": [[S.SPEED, K.FLAT, -2.0]],
	"root": [[S.MOVE, K.SET, 0.0], [S.SPEED, K.SET, 1.0]], "focus": [[S.SP, K.FLAT, 1.0]],
	"drained": [[S.SP, K.FLAT, -1.0]], "stealth": [[S.AGGRO, K.SET, 0.0]],
}


func _status(id: String) -> StatusData:
	for f in DirAccess.get_files_at("res://statuses/data"):
		if f.get_extension() == "tres":
			var s := load("res://statuses/data".path_join(f)) as StatusData
			if s and s.id == id:
				return s
	return null

func _decrements_on(s: StatusData, event: int) -> bool:
	for t in s.triggers:
		if t.event != event or t.filter != BattleTypes.Filter.OWNER_IS_ACTOR:
			continue
		for e in t.effects:
			if e is ModifyStacksEffect and e.status_id == s.id and e.delta == -1 and not e.halve:
				return true
	return false

func _battle() -> Array:
	var hero := Fixture.unit(BattleTypes.Side.ALLY, Vector2i(3, 0), {"attack": 40})
	var foe := Fixture.unit(BattleTypes.Side.ENEMY, Vector2i(3, 0))
	var units: Array[BattleUnit] = [hero, foe]
	var battle := Battle.new(units, 1)
	battle.start_battle()
	return [battle, hero, foe]


func test_every_status_has_tag_name_and_decay():
	for row in TABLE:
		var s := _status(row[0])
		assert_not_null(s, row[0])
		if s == null:
			continue
		assert_eq(s.tag, row[1], row[0])
		assert_ne(s.loc_name(), "", row[0])
		assert_ne(s.loc_description(), "", row[0])
		if row[2] != -1:
			assert_true(_decrements_on(s, row[2]), "%s decays on %d" % [row[0], row[2]])

func test_status_fields():
	for id in FIELDS:
		var s := _status(id)
		for field in FIELDS[id]:
			assert_eq(s.get(field), FIELDS[id][field], "%s.%s" % [id, field])

func test_status_modifiers():
	for id in MODS:
		var s := _status(id)
		var got := s.modifiers.map(func(m): return [m.stat, m.kind, m.amount])
		assert_eq(got, MODS[id], id)

func test_counter_data_hits_melee_attacker():
	var r := _battle()
	var battle: Battle = r[0]
	var hero: BattleUnit = r[1]
	var foe: BattleUnit = r[2]
	battle.apply_status(hero, _status("counter"), 1, hero)
	var c := CardData.new()
	c.attack_type = "melee"
	c.sp = 0
	c.effects.assign([DamageEffect.new()])
	foe.hand.append(c)
	battle.play_card(foe, c)
	assert_eq(foe.hp, 80)  # 홍연 쪽 공격 40 × 50%

func test_regen_and_nap_data():
	var r := _battle()
	var battle: Battle = r[0]
	var hero: BattleUnit = r[1]
	var foe: BattleUnit = r[2]
	battle.apply_status(hero, _status("nap"), 0, hero)
	battle.apply_status(hero, _status("regen"), 3, hero)
	hero.hp = 50
	battle.begin_turn(hero)
	assert_eq([hero.hp, hero.stacks_of("regen")], [53, 2])
	battle.apply_damage(hero, foe, 999)
	assert_eq(hero.hp, 63)

func test_bleed_data_halves():
	var r := _battle()
	var battle: Battle = r[0]
	var foe: BattleUnit = r[2]
	battle.apply_status(foe, _status("bleed"), 5, r[1])
	battle.begin_turn(foe)
	assert_eq([foe.hp, foe.stacks_of("bleed")], [95, 2])
	assert_eq(_status("bleed").loc_description(), "드로우 턴에 수치만큼 대미지 후 반으로 감소")

func test_blood_lust_data_toggles_frenzy():
	var s := _status("blood_lust")
	assert_true(s.modifiers.is_empty())
	var r := _battle()
	var battle: Battle = r[0]
	var hero: BattleUnit = r[1]
	battle.apply_status(hero, s, 0, hero)
	hero.hp = 41
	battle.apply_damage(r[2], hero, 1)
	assert_not_null(hero.get_status("frenzy"))
	battle.heal(hero, 30)
	assert_null(hero.get_status("frenzy"))
