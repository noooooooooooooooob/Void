extends GutTest
# 조준 중에 보이는 "이대로 쓰면" (BattleForecast): 실제로 쓴 결과와 같고, 세는 동안 전투를 바꾸지 않는다

const ALLY := BattleTypes.Side.ALLY
const ENEMY := BattleTypes.Side.ENEMY

func _status(id: String) -> StatusData:
	return load("res://statuses/data/%s.tres" % id)

func _slot(x: int, y: int, speed: int, deck: Array, hp := 9000) -> BattleSlot:
	var d := UnitData.new()
	d.max_hp = hp
	d.attack = 10
	d.defense = 10
	d.speed_min = speed
	d.speed_max = speed
	d.crit_rate = 0
	d.max_sp = 20
	d.deck.assign(deck)
	var s := BattleSlot.new()
	s.unit = d
	s.cell = Vector2i(x, y)
	return s

func _card(type: String, effects: Array, costs: Array = []) -> CardData:
	var c := CardData.new()
	c.attack_type = type
	c.sp = 0
	c.effects.assign(effects)
	c.costs.assign(costs)
	return c

func _hit(percent := 100.0) -> DamageEffect:
	var d := DamageEffect.new()
	d.percent = percent
	return d

func _block(target := BattleTypes.Target.SELF) -> BlockEffect:
	var b := BlockEffect.new()
	b.target = target
	return b

# 아군 차례: 아군 (3,1)·(3,2), 적 (3,1)·(2,1)·(3,2)
func _session(cards: Array) -> BattleSession:
	var foe := [_card("melee", [_hit()])]
	var data := BattleData.new()
	data.allies.assign([_slot(3, 1, 10, cards), _slot(3, 2, 5, [_card("self", [_block()])])])
	data.enemies.assign([_slot(3, 1, 1, foe), _slot(2, 1, 1, foe), _slot(3, 2, 1, foe)])
	var s := BattleSession.new(data, [], 5)
	s.start()
	return s

func _foe(s: BattleSession, i := 0) -> BattleUnit:
	return s.battle.units.filter(func(u): return u.side == ENEMY)[i]

func test_melee_hit_counts_block_and_stamina():
	var c := _card("melee", [_hit()])
	var s := _session([c])
	var foe := _foe(s)
	foe.block = 4
	var change := s.card_forecast(c).of(foe)
	assert_eq(change.damage, 10)
	assert_eq(change.hp, foe.hp - 6)
	assert_eq(change.block, 0)
	assert_eq(change.stamina, foe.stamina - 10)

func test_fully_blocked_hit_keeps_hp():
	var c := _card("melee", [_hit()])
	var s := _session([c])
	_foe(s).block = 30
	var change := s.card_forecast(c).of(_foe(s))
	assert_eq(change.hp, _foe(s).hp)
	assert_eq(change.block, 20)
	assert_eq(change.damage, 10)

func test_repeat_adds_up_and_stops_at_death():
	var many := RepeatEffect.new()
	many.count = FixedValue.new(4)
	many.effects.assign([_hit()])
	var c := _card("melee", [many])
	var s := _session([c])
	assert_eq(s.card_forecast(c).of(_foe(s)).hp, _foe(s).hp - 40)
	_foe(s).hp = 15
	assert_eq(s.card_forecast(c).of(_foe(s)).hp, 0)

func test_cost_block_and_heal_go_to_the_right_unit():
	var pay := HpCost.new()
	pay.amount = 7
	var heal := HealEffect.new()
	var c := _card("ally", [_block(), heal], [pay])
	var s := _session([c])
	var me := s.active
	var friend: BattleUnit = s.battle.living(ALLY).filter(func(u): return u != me)[0]
	friend.hp -= 100
	var f := s.card_forecast(c, friend)
	assert_eq(f.of(me).hp, me.hp - 7)
	assert_eq(f.of(me).block_gain, 10)
	assert_eq(f.of(friend).hp, friend.hp + 10)
	assert_eq(f.of(friend).block_gain, 0)

func test_status_is_listed_once_with_the_sum():
	var bleed := ApplyStatusEffect.new()
	bleed.status = _status("blood")
	bleed.stacks = 3
	var c := _card("melee", [_hit(), bleed, bleed])
	var s := _session([c])
	assert_eq(s.card_forecast(c).of(_foe(s)).statuses, [[_status("blood"), 6]])

func test_guarded_unit_is_not_hurt():
	var c := _card("ranged", [_hit()])
	var s := _session([c])
	s.battle.apply_status(_foe(s, 1), _status("guarded"), 1, _foe(s, 2))
	var f := s.card_forecast(c, _foe(s, 1))
	assert_eq(f.of(_foe(s, 1)).hp, _foe(s, 1).hp)
	assert_lt(f.of(_foe(s, 2)).hp, _foe(s, 2).hp)

func test_undying_stays_at_one():
	var c := _card("melee", [_hit(1000000)])
	var s := _session([c])
	s.battle.apply_status(_foe(s), _status("undying"), 1, _foe(s))
	assert_eq(s.card_forecast(c).of(_foe(s)).hp, 1)

func test_no_target_is_empty():
	var c := _card("ranged", [_hit()])
	var s := _session([c])
	assert_true(s.card_forecast(c).changes.is_empty())

func test_item_lines_and_effects():
	var potion := ConsumableData.new()
	var line := ConsumableLine.new()
	line.kind = ConsumableLine.Kind.PERCENT
	line.amount = 20
	potion.lines.assign([line])
	var s := _session([_card("melee", [_hit()])])
	s.active.hp = 100
	assert_eq(s.item_forecast(potion, s.active).of(s.active).hp, 1900)
	var bomb: ConsumableData = load("res://items/consumables/폭탄.tres")
	var f := s.item_forecast(bomb, _foe(s))
	for u in s.battle.item_affected(bomb, _foe(s)):
		assert_eq(f.of(u).hp, u.hp - 10)

func test_enemy_intent():
	var s := _session([_card("self", [_block()])])
	var foe := _foe(s)
	var origin := s.battle.intent_origin(foe, foe.intents[0])
	origin.block = 3
	assert_eq(s.intent_forecast(foe, foe.intents[0]).of(origin).hp, origin.hp - 7)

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

# 진짜 카드를 한 장씩: 미리 센 HP·방어도·스태미너 = 쓴 뒤의 값, 세는 동안 전투는 그대로
func test_every_card_does_what_was_shown():
	var checked := 0
	for card: CardData in _cards_in("res://cards/data"):
		var s := _session([card])
		var me := s.active
		me.sp = 20
		me.hp = 4000
		me.block = 7
		s.battle.apply_status(me, _status("frenzy"), 1, me)
		s.battle.apply_status(me, _status("blood_drop"), 4, me)
		for foe in s.battle.enemies_of(me):
			foe.block = 3
			s.battle.apply_status(foe, _status("blood"), 5, me)
		var origin: BattleUnit = null
		var to := BattleTypes.NO_CELL
		if card.dash_range > 0:
			to = Vector2i(2, 1)
		elif card.attack_type == "ranged":
			origin = _foe(s)
		elif card.attack_type == "ally":
			origin = me
		var before := s.battle.units.map(func(u): return [u.hp, u.block, u.stamina, u.sp, u.statuses.size()])
		var seed_before := s.battle.rng.state
		var f := s.card_forecast(card, origin, to)
		assert_eq(s.battle.units.map(func(u): return [u.hp, u.block, u.stamina, u.sp, u.statuses.size()]), before, card.loc_name() + ": 세는 동안 바뀌면 안 됨")
		assert_eq(s.battle.rng.state, seed_before, card.loc_name() + ": 난수도 그대로")
		if not s.battle.play_card(me, card, origin, to):
			continue
		for i in s.battle.units.size():
			var u := s.battle.units[i]
			var shown := [f.changes[u].hp, f.changes[u].block] if f.changes.has(u) else [before[i][0], before[i][1]]
			checked += 1
			if shown != [u.hp, u.block]:
				fail_test("%s: %s 보임 %s, 실제 %s" % [card.loc_name(), "아군" if u.side == ALLY else "적", shown, [u.hp, u.block]])
	assert_gt(checked, 200)

func test_push_lists_the_blocked_effect_only_when_blocked():
	var push := PushEffect.new()
	var bleed := ApplyStatusEffect.new()
	bleed.status = _status("blood")
	bleed.stacks = 4
	push.blocked_effects.assign([bleed])
	var c := _card("melee", [_hit(), push])
	var s := _session([c])
	assert_eq(s.card_forecast(c).of(_foe(s)).statuses, [[_status("blood"), 4]], "뒤에 적이 있다")
	s.battle.force_move(_foe(s, 1), Vector2i(0, 0))
	assert_eq(s.card_forecast(c).of(_foe(s)).statuses, [])
