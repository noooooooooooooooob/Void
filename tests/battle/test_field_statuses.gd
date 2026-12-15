extends GutTest
# 공허 지도에서 온 상태(결정·잠식)가 전투에서 실제로 일하는지.

func _session(fields: Array) -> BattleSession:
	var s := BattleSession.new(load("res://battles/test_battle.tres"), [], 1)
	for f in fields:
		s.battle.field_statuses.append(f)
	return s

func _status(id: String) -> StatusData:
	return load("res://statuses/data/%s.tres" % id)

const ALLY := BattleTypes.Side.ALLY
const ENEMY := BattleTypes.Side.ENEMY

func test_wall_gives_enemies_block_every_round():
	var s := _session([FieldStatus.new(_status("crystal_wall"), ENEMY)])
	s.battle.start_battle()
	for i in 2:
		for u in s.battle.units:
			assert_eq(u.block, 5 if u.side == ENEMY else 0, "라운드 %d" % (i + 1))
		s.battle.start_round()

func test_silence_draws_one_less():
	var counts := []
	for fields in [[], [FieldStatus.new(_status("crystal_silence"), ALLY)]]:
		var s := _session(fields)
		s.battle.start_battle()
		var ally: BattleUnit = s.battle.living(ALLY)[0]
		s.battle.begin_turn(ally)
		counts.append(ally.hand.size())
	assert_eq(counts[1], counts[0] - 1)

func test_rage_and_erosion_raise_enemy_damage():
	var s := _session([FieldStatus.new(_status("crystal_rage"), ENEMY), FieldStatus.new(_status("erosion"), ENEMY, 2)])
	s.battle.start_battle()
	var enemy: BattleUnit = s.battle.living(ENEMY)[0]
	var ally: BattleUnit = s.battle.living(ALLY)[0]
	assert_eq(enemy.status_sum(&"damage_dealt_percent"), 30.0)
	assert_eq(enemy.stacks_of("erosion"), 2)
	assert_null(ally.get_status("crystal_rage"))

func test_statuses_do_not_stack_over_battles():
	var s := _session([FieldStatus.new(_status("erosion"), ENEMY, 2)])
	s.battle.start_battle()
	s.battle.start_battle()
	assert_eq(s.battle.living(ENEMY)[0].stacks_of("erosion"), 2)
