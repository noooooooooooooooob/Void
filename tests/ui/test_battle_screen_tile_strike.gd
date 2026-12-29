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

func _screen(tile := true, foes := 1) -> BattleScreen:
	var d := BattleData.new()
	d.allies.assign([_slot({"speed_min": 10, "speed_max": 10}, Vector2i(3, 1), _shot(false))])
	var enemies: Array[BattleSlot] = []
	for i in foes:
		enemies.append(_slot({"speed_min": 1, "speed_max": 1, "max_hp": 45, "attack": 7}, Vector2i(3, 1 - i), _shot(tile)))
	d.enemies.assign(enemies)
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

# 적의 index 번째 예고 아이콘에 마우스를 올린다
func _hover(s: BattleScreen, enemy_index := 0) -> void:
	var foe := s.session.battle.living(E)[enemy_index]
	s.show_intent(foe, foe.intents[0])

# 붉은 칸은 예고 아이콘에 마우스를 올린 동안만 보인다 (2026-12-24 사용자 결정)
func test_red_tiles_show_only_while_hovering_the_intent():
	var s := _screen()
	assert_eq(_red(s), {})
	_hover(s)
	assert_eq(_red(s), {Vector2i(3, 1): 1})
	s.hide_intent()
	assert_eq(_red(s), {})

# 여러 적이 같은 칸을 노려도 마우스를 올린 공격 하나만 보인다
func test_hover_shows_only_that_attack():
	var s := _screen(true, 2)
	_hover(s, 1)
	assert_eq(_red(s), {Vector2i(3, 1): 1})

func test_red_tiles_show_in_normal_battles():
	var s := _screen()
	_hover(s)
	assert_eq(_red(s), {Vector2i(3, 1): 1})

func test_targeted_shot_has_no_red_tile():
	var s := _screen(false)
	_hover(s)
	assert_eq(_red(s), {})

func test_red_tiles_clear_when_the_enemy_falls():
	var s := _screen()
	_hover(s)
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
	_hover(s)
	assert_eq(_red(s), {Vector2i(3, 1): 1})
	s.hide_intent()
	s.press_end_turn()
	if s.session.is_enemy_turn():
		s.session.step_enemy()
	assert_eq(hero.hp, hp)
	assert_true(s._log_texts.any(func(t): return tr("UI_HB_DODGE") in t))

# 뒷줄의 붉은 칸이 앞줄 캐릭터에 가려지지 않게, 테두리와 숫자는 캐릭터 위에 그린다 (2026-12-24)
func test_danger_mark_draws_above_units_and_lets_clicks_through():
	var s := _screen()
	_hover(s)
	var cell: GridCell = s._cells[Vector3i(A, 3, 1)]
	var mark: DangerMark = cell.get_node("DangerMark")
	var token: CanvasItem = s._tokens[s.session.active]
	assert_true(mark.visible)
	assert_eq(token.get_parent(), cell)
	assert_gt(mark.z_index, token.z_index)
	assert_eq(mark.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_true(mark.is_in_group("impact_hidden"))
	# 밤 조명에 어두워지지 않는다
	assert_eq((mark.material as CanvasItemMaterial).light_mode, CanvasItemMaterial.LIGHT_MODE_UNSHADED)

# 예상 피해는 칸이 아니라 맞을 아군의 발밑에 적는다. 비어 있는 붉은 칸에는 아무 글도 없다 (2026-12-30)
func test_damage_is_written_under_the_ally_not_on_the_tile():
	var s := _screen()
	var hero := s.session.active
	_hover(s)
	assert_eq(s.note_of(hero).get_node("%Lost").text, "-7")
	s.hide_intent()
	s.toggle_move()
	assert_true(s.click_cell(A, Vector2i(2, 1)))
	_hover(s)
	assert_true(s._cells[Vector3i(A, 3, 1)].get_node("DangerMark").visible)
	assert_null(s.note_of(hero))

func test_danger_mark_hides_with_the_enemy():
	var s := _screen()
	var mark: DangerMark = s._cells[Vector3i(A, 3, 1)].get_node("DangerMark")
	_hover(s)
	assert_true(mark.visible)
	assert_false(s._cells[Vector3i(A, 0, 0)].get_node("DangerMark").visible)
	s.session.battle.living(E)[0].alive = false
	s.refresh()
	assert_false(mark.visible)

# 적의 예고에 마우스를 올리면 그 적의 줄과 순서의 얼굴도 짚어 준다
func test_hovering_an_intent_points_at_its_owner():
	var s := _screen()
	var foe := s.session.battle.living(E)[0]
	_hover(s)
	assert_true(s._rows[foe].looked)
	s.hide_intent()
	assert_false(s._rows[foe].looked)
