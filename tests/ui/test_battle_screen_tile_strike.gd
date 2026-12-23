extends GutTest
# 전투 화면의 붉은 칸: 첫 원정이 아닌 전투에서도 칸 공격을 보고 피할 수 있다 (설계 2026-12-24-tile-strike-design.md)

const A := BattleTypes.Side.ALLY
const E := BattleTypes.Side.ENEMY

func _shot(tile: bool) -> CardData:
	var c := CardData.new()
	c.name_loc = {"ko": "사격"}
	c.attack_type = "ranged"
	c.sp = 0
	c.tile_strike = tile
	var d := DamageEffect.new()
	d.percent = 100
	c.effects.assign([d])
	return c

func _slot(stats: Dictionary, cell: Vector2i, card: CardData) -> BattleSlot:
	var u := UnitData.new()
	for k in stats:
		u.set(k, stats[k])
	u.deck.assign([card])
	var s := BattleSlot.new()
	s.unit = u
	s.cell = cell
	return s

func _screen(tile := true) -> BattleScreen:
	var d := BattleData.new()
	d.allies.assign([_slot({"speed_min": 10, "speed_max": 10}, Vector2i(3, 1), _shot(false))])
	d.enemies.assign([_slot({"speed_min": 1, "speed_max": 1, "max_hp": 45, "attack": 7}, Vector2i(3, 1), _shot(tile))])
	var s: BattleScreen = load("res://Scenes/ui/battle_screen/battle_screen.tscn").instantiate()
	s.battle_data = d
	s.enemy_delay = 0.0
	s.draw_fly_time = 0.0
	add_child_autofree(s)
	return s

# 붉은 아군 칸들 {칸: 횟수}
func _red(s: BattleScreen) -> Dictionary:
	var out := {}
	for k in s._cells:
		if s._cells[k].danger > 0:
			assert_eq(k.x, A)
			out[Vector2i(k.y, k.z)] = s._cells[k].danger
	return out

func test_red_tiles_show_in_normal_battles():
	var s := _screen()
	assert_eq(_red(s), {Vector2i(3, 1): 1})
	assert_eq(s._cells[Vector3i(A, 3, 1)].raw_damage, 7)

func test_targeted_shot_has_no_red_tile():
	assert_eq(_red(_screen(false)), {})

func test_red_tiles_clear_when_the_enemy_falls():
	var s := _screen()
	var foe := s.session.battle.living(E)[0]
	foe.alive = false
	s.refresh()
	assert_eq(_red(s), {})

func test_m_key_toggles_move():
	var s := _screen()
	var key := InputEventKey.new()
	key.keycode = KEY_M
	key.pressed = true
	s._unhandled_input(key)
	assert_true(s.is_move_mode())

func test_empty_tile_shows_dodge_and_takes_no_damage():
	var s := _screen()
	var hero := s.session.active
	var hp := hero.hp
	s.toggle_move()
	assert_true(s.click_cell(A, Vector2i(2, 1)))
	assert_eq(_red(s), {Vector2i(3, 1): 1})
	s.press_end_turn()
	if s.session.is_enemy_turn():
		s.session.step_enemy()
	assert_eq(hero.hp, hp)
	assert_true(s._log_texts.any(func(t): return tr("UI_HB_DODGE") in t))
