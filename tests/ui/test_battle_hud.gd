extends GutTest
# 전투 화면의 위·아래·가장자리 (먹과 양피지 UI 2026-12-30)

const ALLY := BattleTypes.Side.ALLY
const ENEMY := BattleTypes.Side.ENEMY
const SCREEN := "res://Scenes/ui/battle_screen/battle_screen.tscn"

var s: BattleScreen
var hero: BattleUnit
var friend: BattleUnit
var foe: BattleUnit

func _card(type := "ranged", sp := 0, effect: CardEffect = DamageEffect.new()) -> CardData:
	var c := CardData.new()
	c.name_loc = {"ko": type}
	c.attack_type = type
	c.sp = sp
	c.effects.assign([effect])
	return c

func _slot(title: String, speed: int, cell: Vector2i, card := _card()) -> BattleSlot:
	var d := UnitData.new()
	d.name_loc = {"ko": title}
	d.max_hp = 100
	d.attack = 10
	d.defense = 10
	d.crit_rate = 0
	d.max_sp = 3
	d.move = 2
	d.speed_min = speed
	d.speed_max = speed
	d.deck.assign([card, card, card, card, card])
	var b := BattleSlot.new()
	b.unit = d
	b.cell = cell
	return b

func _open(allies: Array, enemies: Array, background: PackedScene = null) -> void:
	var d := BattleData.new()
	d.allies.assign(allies)
	d.enemies.assign(enemies)
	d.background = background
	s = load(SCREEN).instantiate()
	s.battle_data = d
	s.enemy_delay = 0.0
	add_child_autofree(s)
	s.set_process(false)
	hero = s.session.battle.units[0]
	friend = s.session.battle.units[1]
	foe = s.session.battle.living(ENEMY)[0]

func _simple() -> void:
	_open([_slot("홍 길동", 10, Vector2i(3, 1)), _slot("동료", 5, Vector2i(2, 2))], [_slot("원령 무녀", 1, Vector2i(3, 1))])

func _status(id: String) -> StatusData:
	return load("res://statuses/data/%s.tres" % id)

# --- 모두에게 걸린 효과는 위에만 ---

func test_field_effects_are_listed_at_the_top():
	_simple()
	s.session.battle.field_statuses.assign([FieldStatus.new(_status("crystal_wall"), ENEMY), FieldStatus.new(_status("erosion"), ENEMY, 3)])
	s.refresh()
	var shown: Array = s.get_node("%FieldIcons").get_children().filter(func(c): return c.visible and c.data != null)
	assert_eq(shown.map(func(c): return c.data.id), ["crystal_wall", "erosion"])
	assert_string_contains(shown[1].get_node("%Text").text, "3")

func test_field_effects_are_not_in_unit_rows():
	_simple()
	for id in ["crystal_wall", "crystal_rage", "erosion"]:
		s.session.battle.apply_status(foe, _status(id), 2, foe)
	s.session.battle.apply_status(hero, _status("crystal_silence"), 1, hero)
	s.session.battle.apply_status(foe, _status("blood"), 2, hero)
	s.refresh()
	assert_eq(s._rows[foe].icons().map(func(i): return i.data.id), [_status("blood").id])
	assert_eq(s._rows[hero].icons().size(), 0)

func test_weather_name_is_written():
	s = load(SCREEN).instantiate()
	s.test_weather = load("res://weather/rain.tres")
	add_child_autofree(s)
	var icon: Control = s.get_node("%WeatherIcon")
	assert_true(icon.visible)
	assert_eq(icon.get_node("%Text").text, s.test_weather.loc_name())
	assert_not_null(icon.get_node("%Symbol").texture)

func test_every_weather_has_a_symbol():
	for f in DirAccess.get_files_at("res://weather"):
		if f.ends_with(".tres"):
			assert_not_null((load("res://weather/" + f) as WeatherData).symbol, f)

# --- 먹 ---

# 점 p 가 먹에서 떨어진 거리. 무늬가 가장 안쪽까지 들어온 때로 잰다 (0 이상이면 안 가림)
func _clearance(ink: ColorRect, p: Vector2) -> float:
	var m: ShaderMaterial = ink.material
	var at := func(k): return m.get_shader_parameter(k)
	var edge: float = at.call("spread") + at.call("big") + at.call("small") + at.call("soft")
	var margin: Vector4 = at.call("margin")
	var u := p.x / ink.size.x
	var gaps := []
	if margin.x >= 0.0: gaps.append(p.x - margin.x)
	if margin.z >= 0.0: gaps.append(ink.size.x - margin.z - p.x)
	if margin.y >= 0.0: gaps.append(p.y - margin.y - at.call("top_shape").curve.sample(u))
	if margin.w >= 0.0: gaps.append(ink.size.y - margin.w - p.y - at.call("bottom_shape").curve.sample(u) + at.call("bottom_lift"))
	return gaps.min() - edge

func _cell_corners() -> PackedVector2Array:
	var out := PackedVector2Array()
	for cell: GridCell in s._cells.values():
		for p in cell.quad if not cell.quad.is_empty() else PackedVector2Array([Vector2.ZERO, cell.size]):
			out.append(cell.get_global_transform() * p)
	return out

func test_ink_never_covers_cells(f = use_parameters(["blue_palace", "castle", "factory_town", "mines", "mountain_shrine", "neon_city", "purple_room", "shrine_garden", "village_square"])):
	_open([_slot("a", 10, Vector2i(3, 1)), _slot("b", 5, Vector2i(2, 2))], [_slot("c", 1, Vector2i(3, 1))], load("res://Scenes/backgrounds/%s.tscn" % f))
	await wait_frames(2)
	var ink: BattleInk = s.get_node("%InkFrame")
	for level in [0, 3, 12]:
		ink.erosion = level
		var worst := INF
		for p in _cell_corners():
			worst = minf(worst, _clearance(ink, p))
		assert_gte(worst, 0.0, "잠식 %d" % level)

func test_ink_grows_with_erosion():
	_simple()
	var ink: BattleInk = s.get_node("%InkFrame")
	var before: float = ink.material.get_shader_parameter("spread")
	ink.erosion = 2
	assert_gt(ink.material.get_shader_parameter("spread"), before)
	ink.erosion = 0
	assert_eq(ink.material.get_shader_parameter("spread"), before)

func test_side_ink_comes_only_with_erosion():
	_simple()
	var ink: BattleInk = s.get_node("%InkFrame")
	var sides := func(): var m: Vector4 = ink.material.get_shader_parameter("margin"); return [m.x >= 0.0, m.z >= 0.0]
	assert_eq(sides.call(), [false, false], "평소에는 옆이 트여 있다")
	ink.erosion = 1
	assert_eq(sides.call(), [true, true])
	ink.erosion = 0
	assert_eq(sides.call(), [false, false])

# --- 창 비율: 장면은 16:9 한 덩어리로 창을 채운다 ---

func test_world_covers_any_window_and_stays_centered():
	for screen in [Vector2(1920, 1080), Vector2(2071, 1080), Vector2(1920, 1200), Vector2(2560, 1080)]:
		var r: Rect2 = BattleScreen.world_fit(screen) * Rect2(0, 0, 1920, 1080)
		assert_true(r.grow(0.1).encloses(Rect2(Vector2.ZERO, screen)), "빈 곳이 없다 %s" % screen)
		assert_almost_eq(r.get_center(), screen / 2.0, Vector2(0.01, 0.01), "가운데 %s" % screen)
	assert_eq(BattleScreen.world_fit(Vector2(1920, 1080)), Transform2D.IDENTITY)

func test_world_follows_the_window():
	_simple()
	assert_almost_eq(s.get_node("%World").scale, BattleScreen.world_fit(s.size).get_scale(), Vector2(0.001, 0.001), "열자마자 맞아 있다")
	s.set_anchors_preset(Control.PRESET_TOP_LEFT)
	s.size = Vector2(2071, 1080)
	for p in ["%World", "%WorldFront"]:
		assert_almost_eq(s.get_node(p).get_transform().origin.x, 0.0, 0.01, p)
		assert_almost_eq(s.get_node(p).scale.x, 2071.0 / 1920.0, 0.001, p)
		assert_eq(s.get_node(p).size, Vector2(1920, 1080), p)

func test_erosion_reaches_the_ink():
	_simple()
	s.session.battle.field_statuses.assign([FieldStatus.new(_status("erosion"), ENEMY, 3)])
	s.refresh()
	assert_eq(s.get_node("%InkFrame").erosion, 3)

# --- 왼쪽 아래: 지금 차례인 사람 ---

func test_active_unit_panel():
	_simple()
	assert_eq(s.get_node("%SpFlames").lit(), hero.sp)
	assert_true(s.get_node("%MoveButton").is_visible_in_tree())
	assert_true(s._rows[hero].is_active, "누구 차례인지는 옆줄과 순서가 알린다")

func test_enemy_turn_panel():
	_simple()
	s.session._pending = foe
	s.session.active = null
	s.refresh()
	assert_false(s.get_node("%SpFlames").is_visible_in_tree())
	assert_false(s.get_node("%MoveButton").is_visible_in_tree())
	assert_true(s.get_node("%EndTurnButton").disabled)
	assert_eq(s.get_node("%EndTurnButton").text, tr("UI_BATTLE_TURN_ENEMY"))

func test_flames_to_be_spent_are_marked():
	_simple()
	hero.hand[0] = _card("ranged", 2)
	s.refresh()
	assert_true(s.select_card(0))
	assert_eq(s.get_node("%SpFlames").spending(), 2)
	s.cancel()
	assert_eq(s.get_node("%SpFlames").spending(), 0)

func test_many_sp_become_a_number():
	var f: SpFlames = load("res://Scenes/ui/battle_screen/sp_flames.tscn").instantiate()
	add_child_autofree(f)
	f.set_sp(4, 3)
	assert_eq([f.lit(), f.get_node("%Many").visible], [4, false])
	f.set_sp(1, 3)
	assert_eq([f.lit(), f.shown()], [1, 3])
	f.set_sp(23, 3)
	assert_true(f.get_node("%Many").visible)
	assert_eq(f.get_node("%Count").text, "23")
	assert_eq(f.lit(), 23)

func test_move_button_shows_steps_and_mode():
	_simple()
	var b: Button = s.get_node("%MoveButton")
	assert_eq(b.text, tr("UI_BATTLE_MOVE") % hero.move_left)
	var calm := b.theme_type_variation
	s.toggle_move()
	assert_true(b.button_pressed)
	s.toggle_move()
	assert_false(b.button_pressed)
	assert_eq(b.theme_type_variation, calm)

func test_end_turn_lights_up_when_nothing_can_be_played():
	_simple()
	var b: Button = s.get_node("%EndTurnButton")
	assert_ne(b.theme_type_variation, &"LampButton")
	for i in hero.hand.size():
		hero.hand[i] = _card("ranged", 99)
	s.refresh()
	assert_eq(b.theme_type_variation, &"LampButton")

func test_ultimate_button_is_only_for_units_with_one():
	_simple()
	assert_false(s.get_node("%UltimateButton").visible)
	hero.data.ultimate = _card("self")
	s.refresh()
	assert_true(s.get_node("%UltimateButton").visible)

# --- 위 오른쪽 ---

func test_settings_and_bag_buttons():
	_simple()
	s.get_node("%SettingsButton").pressed.emit()
	assert_true(s.get_node("%SettingsPanel").visible)
	s.get_node("%SettingsPanel").close()
	s.get_node("%BagButton").pressed.emit()
	assert_true(s.get_node("%BagPanel").visible)

# --- 위 가운데: 순서 ---

func test_order_shows_now_and_next():
	_simple()
	var faces: Array = s.get_node("%TurnQueue").get_children()
	assert_eq(faces.map(func(f): return f.unit), [hero, friend, foe])
	assert_eq(faces.map(func(f): return f.is_current), [true, false, false])
	assert_true(faces[0].get_node("%Arrow").visible)
	assert_false(faces[1].get_node("%Arrow").visible)

func test_long_order_is_cut_with_a_count():
	var many := []
	for i in 12:
		many.append(_slot("적%d" % i, 1, Vector2i(i % 4, i / 4)))
	_open([_slot("a", 10, Vector2i(3, 1)), _slot("b", 5, Vector2i(2, 2))], many)
	await wait_frames(2)
	var faces: Array = s.get_node("%TurnQueue").get_children()
	assert_eq(faces.size(), 14)
	var shown := faces.filter(func(f): return f.visible).size()
	assert_lt(shown, 14)
	assert_eq(s.get_node("%QueueMore").text, "+%d" % (14 - shown))
	assert_lt(s.get_node("%QueueMore").get_global_rect().end.x, s.get_node("%BagButton").get_global_rect().position.x)

# --- 조준: 이대로 쓰면 ---

func test_aiming_shows_what_will_happen():
	_simple()
	s.select_card(0)
	s._draw_marks(foe)
	assert_eq(s._rows[foe].get_node("%Hp").text, "90")
	var note: AimNote = s.note_of(foe)
	assert_not_null(note)
	assert_eq(note.get_node("%Lost").text, "-10")
	s.cancel()
	assert_eq(s._rows[foe].get_node("%Hp").text, "100")
	assert_null(s.note_of(foe))

func test_blocked_hit_says_so():
	_simple()
	foe.block = 50
	s.refresh()
	s.select_card(0)
	s._draw_marks(foe)
	assert_eq(s.note_of(foe).get_node("%Lost").text, tr("UI_BATTLE_ALL_BLOCKED"))

func test_enemy_intent_shows_what_will_happen():
	_open([_slot("a", 10, Vector2i(3, 1)), _slot("b", 5, Vector2i(2, 2))], [_slot("c", 1, Vector2i(3, 1), _card("melee"))])
	s.show_intent(foe, foe.intents[0])
	assert_eq(s._rows[hero].get_node("%Hp").text, "90")
	assert_not_null(s.note_of(hero))
	s.hide_intent()
	assert_eq(s._rows[hero].get_node("%Hp").text, "100")
	assert_null(s.note_of(hero))

# --- 설명 쪽지 ---

func test_status_tip_opens_beside_the_row():
	_simple()
	s.session.battle.apply_status(foe, _status("blood"), 2, hero)
	s.refresh()
	var tip: InfoTip = s.get_node("%InfoTip")
	s._rows[foe].status_hovered.emit(s._rows[foe].icons()[0])
	assert_true(tip.visible)
	assert_eq(tip.get_node("%Title").text, _status("blood").loc_name())
	s._rows[foe].status_unhovered.emit()
	assert_false(tip.visible)

# --- 에디터에서 만든 것이어야 한다 ---

func test_style_scripts_only_dress_units():
	for f in ["garden_style", "village_style"]:
		var code := FileAccess.get_file_as_string("res://Scripts/ui/%s.gd" % f)
		for banned in ["add_theme_", "StyleBoxFlat.new", ".add_child(", "Label.new", "Panel.new"]:
			assert_false(code.contains(banned), "%s: %s" % [f, banned])

func test_first_expedition_hints_are_in_the_scene():
	var root: Node = load(SCREEN).instantiate()
	for p in ["%FirstHints", "%Log"]:
		assert_not_null(root.get_node_or_null(p), p)
		assert_false(root.get_node(p).visible, p)
	for p in ["%DangerHint", "%PatternHint"]:
		assert_true(root.get_node("%FirstHints").is_ancestor_of(root.get_node(p)), p)
	root.free()


# --- 왼쪽 아래의 상반신 ---

func test_bust_follows_the_active_ally():
	var a := _slot("가", 9, Vector2i(0, 0))
	var b := _slot("나", 8, Vector2i(1, 0))
	a.unit.bust = PlaceholderTexture2D.new()
	b.unit.bust = PlaceholderTexture2D.new()
	await _open([a, b], [_slot("적", 1, Vector2i(0, 0))])
	var bust: TextureRect = s.get_node("%Bust")
	assert_true(bust.visible)
	assert_eq(bust.texture, a.unit.bust)
	assert_eq(bust.mouse_filter, Control.MOUSE_FILTER_IGNORE, "뒤의 것을 누르는 데 걸리지 않는다")
	assert_lt(bust.get_index(), s.get_node("%InkFrame").get_index(), "아래쪽이 먹에 잠긴다")
	s.session.end_player_turn()
	s.refresh()
	await wait_process_frames(2)
	assert_eq(bust.texture, b.unit.bust)


func test_no_bust_without_a_picture_or_on_the_enemy_turn():
	var a := _slot("가", 9, Vector2i(0, 0))
	await _open([a], [_slot("적", 1, Vector2i(0, 0))])
	var bust: TextureRect = s.get_node("%Bust")
	assert_false(bust.visible, "그림이 없는 사람")
	a.unit.bust = PlaceholderTexture2D.new()
	s.refresh()
	assert_true(bust.visible)
	s.get_node("UiLayer/BottomLeft").hide()
	assert_false(bust.visible, "적 차례")
