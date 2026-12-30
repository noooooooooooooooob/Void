extends GutTest
# 카드 그림 아래의 큰 숫자들 (CardNumbers): 전투 밖에서는 %, 전투에서는 실제 결과값. 비용·상태·×2 도 한 줄에 적는다

const K := CardNumbers.Kind
const HY := "res://cards/data/홍연/"
const BR := "res://cards/data/브람/"

func _c(path: String, upgrade := -1) -> CardData:
	var c: CardData = load(path + ".tres")
	return c if upgrade < 0 else c.upgrades[upgrade]

# [[종류, 글], …]. 상태는 id 까지
func _list(n: CardNumbers) -> Array:
	return n.items.map(func(i):
		return [i.kind, i.label()] if i.status == null else [i.kind, i.status.id, i.label()])

func _of(path: String, upgrade := -1) -> Array:
	return _list(CardNumbers.of_card(_c(path, upgrade)))

func _status(id: String) -> StatusData:
	return load("res://statuses/data/%s.tres" % id)


# --- 전투 밖: 계산할 사람이 없으니 % 로 ---

func test_outside_battle_shows_percent_and_statuses():
	assert_eq(_of(HY + "할퀴기"), [[K.DAMAGE, "60%"], [K.STATUS, "bleed", "3"]])
	assert_eq(_of("res://cards/data/common/방어"), [[K.BLOCK, "100%"]])
	assert_eq(_of(BR + "돌주먹"), [[K.DAMAGE, "80%"], [K.BLOCK, "50%"]])

func test_block_comes_before_statuses():
	assert_eq(_of(BR + "도발"), [[K.BLOCK, "50%"], [K.STATUS, "taunt", "1"]])

func test_costs_and_gains_have_signs():
	assert_eq(_of(HY + "사혈"), [[K.LOSE_HP, "-10"], [K.SP, "+1"]])
	assert_eq(_of(HY + "사혈", 1), [[K.LOSE_HP, "-5"], [K.LEVEL, "+1"]], "눈뜨는 피")

func test_doubling_a_status():
	assert_eq(_of(HY + "덧난 상처"), [[K.STATUS, "bleed", "×2"]])

func test_amounts_that_follow_shield_show_their_percent():
	assert_eq(_of(BR + "내려찍기"), [[K.DAMAGE, "150%"]])
	assert_eq(_of(BR + "굳은살"), [[K.BLOCK, "50%"]])
	assert_eq(_of(HY + "하품", 1), [[K.BLOCK, "100%"]], "피의 막은 적어도 방어력의 100%")

func test_unknown_amounts_are_left_out():
	assert_eq(_of(HY + "흡혈"), [[K.DAMAGE, "60%"]])
	assert_eq(_of(HY + "광란", 1), [[K.DAMAGE, "70%"]], "잃은 HP 에 따라 달라지는 출혈")

func test_conditional_part_only_when_nothing_else_is_known():
	assert_eq(_of(HY + "하품"), [[K.BLOCK, "100%"]])
	assert_eq(_of(HY + "할퀴기", 2), [[K.DAMAGE, "60%"], [K.STATUS, "bleed", "3"]], "광포한 할퀴기")
	assert_eq(_of(HY + "덮치기", 2), [[K.DAMAGE, "80%"]], "무리 사냥은 조건이 없을 때의 값")

func test_card_without_effects_has_no_numbers():
	assert_eq(_of("res://cards/data/common/치고빠지기"), [])


# --- 전투 안: 실제로 들어갈 값 ---

func _slot(x: int, y: int, speed: int, deck: Array) -> BattleSlot:
	var d := UnitData.new()
	d.max_hp = 100
	d.attack = 15
	d.defense = 10
	d.speed_min = speed
	d.speed_max = speed
	d.max_sp = 9
	d.deck.assign(deck)
	var s := BattleSlot.new()
	s.unit = d
	s.cell = Vector2i(x, y)
	return s

func _session(cards: Array) -> BattleSession:
	var foe := [load("res://cards/data/common/타격.tres")]
	var data := BattleData.new()
	data.allies.assign([_slot(3, 1, 10, cards), _slot(3, 2, 5, cards)])
	data.enemies.assign([_slot(3, 1, 1, foe), _slot(2, 1, 1, foe)])
	var s := BattleSession.new(data, [], 5)
	s.start()
	return s

func _foe(s: BattleSession) -> BattleUnit:
	return s.battle.living(BattleTypes.Side.ENEMY)[0]

func test_battle_numbers_are_results():
	var c := _c(HY + "할퀴기")
	var s := _session([c])
	assert_eq(_list(s.card_numbers(c)), [[K.DAMAGE, "9"], [K.STATUS, "bleed", "3"]])

func test_main_number_is_the_card_result():
	var cards := []
	for dir in DirAccess.get_directories_at("res://cards/data"):
		for path in ResDir.tres_paths("res://cards/data".path_join(dir)):
			var c: CardData = load(path)
			cards.append(c)
			cards.append_array(c.upgrades)
	var s := _session([cards[0]])
	_foe(s).block = 3
	s.active.block = 8
	for c in cards:
		var value := s.card_preview(c)
		if value >= 0:
			var first: CardNumbers.Item = s.card_numbers(c).items[0]
			assert_true(first.kind in [K.DAMAGE, K.BLOCK, K.HEAL], c.loc_name())
			assert_eq(first.text.trim_prefix("+"), str(value), c.loc_name())

func test_repeated_hits_are_one_number_with_times():
	var claws := _c(HY + "본능의 발톱")
	var s := _session([claws])
	s.battle.apply_status(s.active, _status("blood_eye"), 0, s.active)
	assert_eq(_list(s.card_numbers(claws)), [[K.DAMAGE, "6"]], "한 번이면 횟수를 안 적는다")
	s.active.get_status("blood_eye").level = 3
	assert_eq(_list(s.card_numbers(claws)), [[K.DAMAGE, "6×4"]])

func test_conditional_part_joins_when_the_condition_holds():
	var twice := _c(HY + "할퀴기", 2)
	var s := _session([twice])
	assert_eq(_list(s.card_numbers(twice)), [[K.DAMAGE, "9"], [K.STATUS, "bleed", "3"]])
	s.battle.apply_status(s.active, _status("frenzy"), 1, s.active)
	assert_eq(_list(s.card_numbers(twice)), [[K.DAMAGE, "10×2"], [K.STATUS, "bleed", "3×2"]])

func test_heal_shows_only_when_there_is_something_to_heal():
	var drain := _c(HY + "흡혈")
	var s := _session([drain])
	assert_eq(_list(s.card_numbers(drain)), [[K.DAMAGE, "9"]])
	s.battle.apply_status(_foe(s), _status("blood"), 4, s.active)
	assert_eq(_list(s.card_numbers(drain)), [[K.DAMAGE, "9"], [K.HEAL, "+2"]])

func test_status_amount_follows_lost_hp():
	var c := _c(HY + "광란", 1)
	var s := _session([c])
	assert_eq(_list(s.card_numbers(c)).size(), 1, "잃은 HP 가 없으면 출혈 0 은 안 적는다")
	s.active.hp = 70
	assert_eq(_list(s.card_numbers(c)), [[K.DAMAGE, "13"], [K.STATUS, "bleed", "3"]])

func test_draw_joins_only_while_drowsy():
	var yawn := _c(HY + "하품")
	var s := _session([yawn])
	assert_eq(_list(s.card_numbers(yawn)), [[K.BLOCK, "10"]])
	s.battle.apply_status(s.active, _status("mimong"), 0, s.active)
	assert_eq(_list(s.card_numbers(yawn)), [[K.BLOCK, "10"], [K.DRAW, "+1"]])

func test_intent_numbers():
	var s := _session([_c(HY + "할퀴기")])
	var foe := _foe(s)
	var n := s.intent_numbers(foe, foe.intents[0])
	assert_eq(_list(n), [[K.DAMAGE, str(s.intent_preview(foe, foe.intents[0]))]])

func test_numbers_change_nothing_in_the_battle():
	var c := _c(HY + "사혈")
	var s := _session([c])
	var hp := s.active.hp
	var sp := s.active.sp
	s.card_numbers(c)
	assert_eq([s.active.hp, s.active.sp], [hp, sp])
