extends GutTest
# 조준 강조: 본인과 맞는 유닛 전부 아웃라인, 나머지는 어둡게, 범위 칸은 화살표가 닿은 뒤에만 (2026-12-29 aim-focus)

const A := BattleTypes.Side.ALLY
const E := BattleTypes.Side.ENEMY
const NO := Color.TRANSPARENT

var s: BattleScreen
var hero: BattleUnit
var friend: BattleUnit
var front: BattleUnit   # 적 (3,1) 홍연과 같은 행 맨 앞
var behind: BattleUnit  # 적 (2,1) front 바로 뒤
var other: BattleUnit   # 적 (2,2)

func _card(attack_type: String, area: Array[Vector2i] = [], dash := 0) -> CardData:
	var c := CardData.new()
	c.name_loc = {"ko": attack_type}
	c.attack_type = attack_type
	c.sp = 0
	c.area = area
	c.dash_range = dash
	c.effects.assign([BlockEffect.new() if attack_type in ["self", "ally"] else DamageEffect.new()])
	return c

func _slot(name: String, speed: int, cell: Vector2i) -> BattleSlot:
	var d := UnitData.new()
	d.name_loc = {"ko": name}
	d.max_hp = 1000
	d.speed_min = speed
	d.speed_max = speed
	d.deck.assign([_card("melee"), _card("melee"), _card("melee"), _card("melee"), _card("melee")])
	var b := BattleSlot.new()
	b.unit = d
	b.cell = cell
	return b

func before_each():
	var d := BattleData.new()
	d.allies.assign([_slot("본인", 10, Vector2i(3, 1)), _slot("동료", 3, Vector2i(2, 1))])
	d.enemies.assign([_slot("앞", 2, Vector2i(3, 1)), _slot("뒤", 1, Vector2i(2, 1)), _slot("옆", 1, Vector2i(2, 2))])
	s = load("res://Scenes/ui/battle_screen/battle_screen.tscn").instantiate()
	s.battle_data = d
	s.enemy_delay = 0.0
	add_child_autofree(s)
	s.set_process(false)
	var by := {}
	for u in s.session.battle.units:
		by[u.data.loc_name()] = u
	hero = by["본인"]
	friend = by["동료"]
	front = by["앞"]
	behind = by["뒤"]
	other = by["옆"]

# 손패 첫 장을 이 카드로 바꿔 고른다
func _aim(card: CardData, hover: BattleUnit = null) -> void:
	hero.hand[0] = card
	assert_true(s.select_card(0), "고르기")
	s._draw_marks(hover)

func _color(u: BattleUnit) -> Color:
	return s._tokens[u].outline_color()

func _dim(u: BattleUnit) -> float:
	s._step_aim(1.0)
	return s._tokens[u].dim

func _marked(u: BattleUnit) -> bool:
	return s._cells[Vector3i(u.side, u.cell.x, u.cell.y)].mark_color().a > 0.0

func test_nothing_before_picking_a_card():
	for u in s._tokens:
		assert_eq(_color(u), NO)
		assert_eq(_dim(u), 0.0)

func test_ranged_without_target_only_actor_lit():
	_aim(_card("ranged"))
	assert_eq(_color(hero), s.aim_actor_color)
	assert_eq(_dim(hero), 0.0)
	for u in [friend, front, behind, other]:
		assert_eq(_color(u), NO, u.data.loc_name())
		assert_almost_eq(_dim(u), s.aim_dim, 0.001)
		assert_false(_marked(u), "후보 칸을 미리 칠하지 않는다")

func test_ranged_on_target():
	_aim(_card("ranged"), other)
	assert_eq(_color(other), s.aim_enemy_color)
	assert_eq(_dim(other), 0.0)
	assert_true(_marked(other))
	assert_eq(_color(front), NO)
	assert_false(_marked(front))

func test_everyone_hit_by_area_gets_outline():
	# 적 대상 "화면 오른쪽 1칸" = 바로 뒤
	_aim(_card("melee", [Vector2i(0, 0), Vector2i(1, 0)]), front)
	for u in [front, behind]:
		assert_eq(_color(u), s.aim_enemy_color, u.data.loc_name())
		assert_eq(_dim(u), 0.0)
		assert_true(_marked(u))
	assert_eq(_color(other), NO)

func test_melee_is_lit_as_soon_as_picked():
	hero.hand[0] = _card("melee")
	s.select_card(0)
	assert_eq(_color(front), s.aim_enemy_color)

func test_ally_card_is_green_and_actor_keeps_its_color():
	_aim(_card("ally", [Vector2i(0, 0), Vector2i(1, 0)]), friend)
	assert_eq(_color(friend), s.aim_ally_color)
	assert_eq(_color(hero), s.aim_actor_color)
	assert_eq(_dim(front), s.aim_dim)

func test_self_card_lights_only_actor():
	_aim(_card("self"))
	assert_eq(_color(hero), s.aim_actor_color)
	assert_eq(_color(friend), NO)
	assert_false(_marked(hero))

func test_dash_card_lights_target_of_that_cell():
	hero.hand[0] = _card("melee", [], 2)
	assert_true(s.select_card(0))
	assert_eq(_color(front), NO, "칸을 고르기 전")
	s._draw_marks(null, Vector2i(3, 1))
	assert_eq(_color(front), s.aim_enemy_color)

func test_using_card_clears_at_once():
	_aim(_card("ranged"), other)
	s.click_unit(other)
	for u in s._tokens:
		assert_eq(_color(u), NO)
		assert_eq(_dim(u), 0.0)
	assert_false(_marked(other))

func test_cancel_and_end_turn_clear():
	_aim(_card("ranged"), other)
	s.cancel()
	assert_eq(_color(hero), NO)
	assert_eq(_dim(front), 0.0)
	_aim(_card("ranged"), other)
	s.press_end_turn()
	assert_eq(_color(hero), NO)
	assert_eq(_dim(front), 0.0)

func test_restart_while_aiming_is_bright():
	_aim(_card("ranged"), other)
	s._step_aim(1.0)
	s.restart()
	s._step_aim(1.0)
	for u in s._tokens:
		assert_eq(_color(u), NO)
		assert_eq(s._tokens[u].dim, 0.0)
	assert_eq(s.get_node("%AimVeil").dim, 0.0)

func test_dim_takes_fade_time():
	_aim(_card("ranged"))
	s._step_aim(s.aim_fade_time * 0.5)
	assert_almost_eq(s._tokens[front].dim, s.aim_dim * 0.5, 0.001)
	assert_almost_eq(s.get_node("%AimVeil").dim, s.aim_dim * 0.5, 0.001)
	s._step_aim(s.aim_fade_time)
	assert_almost_eq(s.get_node("%AimVeil").dim, s.aim_dim, 0.001)

func test_range_cells_are_painted_over_the_veil():
	_aim(_card("ranged"), other)
	var cell: GridCell = s._cells[Vector3i(E, 2, 2)]
	var own: GridCell = s._cells[Vector3i(A, hero.cell.x, hero.cell.y)]
	assert_eq(s.get_node("%AimVeil").cells, [own, cell] as Array[GridCell], "본인 칸과 맞는 칸")
	s.cancel()
	assert_true(s.get_node("%AimVeil").cells.is_empty())

func test_item_lights_user_and_everyone_in_range():
	var item := ConsumableData.new()
	var l := ConsumableLine.new()
	l.type = ConsumableLine.Type.HEAL_HP
	l.amount = -20
	item.lines.assign([l])
	item.target = ConsumableData.Target.ENEMY
	item.area = [Vector2i(0, 0), Vector2i(1, 0)]
	s.session.inventory.items.clear()  # 시험 가방은 이미 가득 차 있다
	s.session.inventory.add(item)
	s.toggle_bag()
	assert_true(s.select_item(0))
	assert_eq(_color(hero), s.aim_actor_color)
	s._draw_marks(front)
	for u in [front, behind]:
		assert_eq(_color(u), s.aim_enemy_color)
	assert_eq(_dim(other), s.aim_dim)


# 연출 중에는 refresh() 가 건너뛰어진다 — 아이템·궁극기·차례 종료로 조준이 풀려도 강조가 남으면 안 된다
func test_aim_clears_even_while_performance_blocks_refresh():
	_aim(_card("ranged"), front)
	assert_eq(_color(front), s.aim_enemy_color)
	s._queue.hold_until_freed(autofree(Node.new()))
	assert_true(s._queue.is_busy(), "연출 중")
	s.selected = null
	s.refresh()
	s._process(0.016)
	for u in s._tokens:
		assert_eq(_color(u), NO)
	assert_true(s.get_node("%AimVeil").cells.is_empty())
	assert_false(_marked(front))
	assert_false(s._arrow.visible)
