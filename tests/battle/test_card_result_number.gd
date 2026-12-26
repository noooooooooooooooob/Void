extends GutTest
# 카드에 보이는 숫자 = 실제로 들어가는 값 (설계 2026-12-27-card-result-number)

const Ev := BattleTypes.Event

func _status(id: String) -> StatusData:
	return load("res://statuses/data/%s.tres" % id)

func _unit(attack: int, defense: int, hp: int, speed: int, deck: Array) -> UnitData:
	var d := UnitData.new()
	d.max_hp = hp
	d.attack = attack
	d.defense = defense
	d.speed_min = speed
	d.speed_max = speed
	d.crit_rate = 0
	d.max_sp = 20
	d.deck.assign(deck)
	return d

func _slot(u: UnitData, x: int, y: int) -> BattleSlot:
	var s := BattleSlot.new()
	s.unit = u
	s.cell = Vector2i(x, y)
	return s

func _card(type: String, effect: CardEffect) -> CardData:
	var c := CardData.new()
	c.attack_type = type
	c.sp = 0
	c.effects.assign([effect])
	return c

func _hit(percent := 100.0) -> DamageEffect:
	var d := DamageEffect.new()
	d.percent = percent
	return d

func _block(target := BattleTypes.Target.SELF) -> BlockEffect:
	var b := BlockEffect.new()
	b.target = target
	return b

# 아군 차례의 전투: 아군 둘(1행·2행), 적 둘(1행 앞뒤), 적 하나(2행)
func _session(cards: Array, foe_card: CardData = null) -> BattleSession:
	var data := BattleData.new()
	data.allies.assign([_slot(_unit(10, 10, 1000, 10, cards), 3, 1), _slot(_unit(10, 10, 1000, 5, [_card("self", _block())]), 3, 2)])
	var foe_deck := [foe_card if foe_card else _card("melee", _hit())]
	data.enemies.assign([_slot(_unit(10, 10, 9000, 1, foe_deck), 3, 1), _slot(_unit(10, 10, 9000, 1, foe_deck), 2, 1),
		_slot(_unit(10, 10, 9000, 1, foe_deck), 3, 2)])
	var s := BattleSession.new(data, [], 5)
	s.start()
	return s

func _foe(s: BattleSession, i := 0) -> BattleUnit:
	return s.battle.units.filter(func(u): return u.side == BattleTypes.Side.ENEMY)[i]

func _put(s: BattleSession, u: BattleUnit, id: String, stacks := 1, by: BattleUnit = null) -> void:
	s.battle.apply_status(u, _status(id), stacks, by if by else u)

func test_block_and_heal_include_received_percent():
	var heal := HealEffect.new()
	heal.target = BattleTypes.Target.SELF
	var guard := _card("self", _block())
	var cure := _card("self", heal)
	var s := _session([guard, cure])
	assert_eq(s.card_preview(guard), 10)
	s.battle.set_weather(load("res://weather/fog.tres"))
	assert_eq(s.card_preview(guard), 8)
	s.battle.set_weather(load("res://weather/heat.tres"))
	assert_eq(s.card_preview(cure), 8)
	assert_eq(s.card_preview(guard), 10)

func test_zero_block_stays_zero():
	var none := _block()
	none.multiplier = FixedValue.new(0)
	var c := _card("self", none)
	var s := _session([c])
	s.battle.set_weather(load("res://weather/fog.tres"))
	assert_eq(s.card_preview(c), 0)

func test_melee_uses_its_automatic_target():
	var c := _card("melee", _hit())
	var s := _session([c])
	_put(s, s.active, "frenzy")
	assert_eq(s.card_preview(c), 12)
	_put(s, _foe(s), "prey_mark")
	assert_eq(s.card_preview(c), 14, "10 × 1.2 × 1.2 내림")

func test_ranged_changes_when_a_target_is_chosen():
	var c := _card("ranged", _hit())
	var s := _session([c])
	_put(s, s.active, "frenzy")
	_put(s, _foe(s, 1), "prey_mark")
	assert_eq(s.card_preview(c), 12)
	assert_eq(s.card_preview(c, _foe(s, 0)), 12)
	assert_eq(s.card_preview(c, _foe(s, 1)), 14)

func test_final_bonus_and_guard_are_included():
	var burst := _hit()
	burst.final_bonus = StackCountValue.new("bleed", BattleTypes.Who.TARGET)
	var c := _card("ranged", burst)
	var s := _session([c])
	s.battle.apply_status(_foe(s, 0), _status("blood"), 5, s.active)
	assert_eq(s.card_preview(c), 10)
	assert_eq(s.card_preview(c, _foe(s, 0)), 15)
	_put(s, _foe(s, 1), "guarded", 1, _foe(s, 2))
	var expected := DamageCalc.guard(10, _status("guarded").guard_reduction)
	assert_eq(s.card_preview(c, _foe(s, 1)), expected)

func test_enemy_block_is_not_subtracted():
	var c := _card("melee", _hit())
	var s := _session([c])
	_foe(s).block = 99
	assert_eq(s.card_preview(c), 10)

func test_intent_preview_follows_its_target():
	var s := _session([_card("self", _block())])
	var foe := _foe(s)
	_put(s, foe, "crystal_rage")
	assert_eq(s.intent_preview(foe, foe.intents[0]), 13)
	_put(s, s.battle.intent_origin(foe, foe.intents[0]), "vulnerable")
	var taken: float = _status("vulnerable").damage_taken_percent
	assert_eq(s.intent_preview(foe, foe.intents[0]), DamageCalc.percent(10, 30.0, taken))

func test_condition_group_shows_only_when_met():
	var group := ConditionalEffect.new()
	var cond := HasStatusCondition.new()
	cond.status_id = "frenzy"
	group.conditions.assign([cond])
	group.effects.assign([_hit(200)])
	var c := _card("melee", group)
	var s := _session([c])
	assert_eq(s.card_preview(c), -1)
	_put(s, s.active, "frenzy")
	assert_eq(s.card_preview(c), 24)

func _cards_in(dir: String) -> Array:
	var out := []
	for sub in DirAccess.get_directories_at(dir):
		out.append_array(_cards_in(dir.path_join(sub)))
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tres"):
			var card: CardData = load(dir.path_join(f))
			out.append(card)
			out.append_array(card.upgrades)
	return out

# 진짜 카드를 한 장씩 써서, 쓰기 전에 보이던 숫자와 처음 들어간 값을 비교한다
func test_every_card_shows_what_it_does():
	var checked := 0
	var hidden := []
	for card: CardData in _cards_in("res://cards/data"):
		var s := _session([card])
		var me := s.active
		me.sp = 20
		me.hp = 505
		me.block = 7
		s.battle.set_weather(load("res://weather/fog.tres"))
		_put(s, me, "frenzy")
		_put(s, me, "blood_drop", 4)
		for foe in s.battle.enemies_of(me):
			_put(s, foe, "prey_mark")
			_put(s, foe, "blood", 5, me)
		var origin: BattleUnit = null
		var to := BattleTypes.NO_CELL
		if card.dash_range > 0:
			to = Vector2i(2, 1)
		elif card.attack_type == "ranged":
			origin = _foe(s)
		elif card.attack_type == "ally":
			origin = me
		var shown := s.card_preview(card, origin, to)
		var seen := []
		var note := func(e: BattleEvent):
			if e.source == card:
				seen.append(e)
		for ev in [Ev.DAMAGE_DEALT, Ev.BLOCK_GAINED, Ev.HEALED]:
			s.battle.events.subscribe(ev, note)
		if not s.battle.play_card(me, card, origin, to):
			hidden.append(card.loc_name() + "(못 씀)")
			continue
		if shown < 0 or seen.is_empty():
			if shown > 0 or not seen.is_empty():
				hidden.append("%s(보임 %d, 실제 %s)" % [card.loc_name(), shown, seen.map(func(e): return e.amount)])
			continue
		checked += 1
		assert_eq(shown, seen[0].amount, card.loc_name())
	gut.p("비교 %d장, 숫자 없음: %s" % [checked, hidden])
	assert_gt(checked, 30)
