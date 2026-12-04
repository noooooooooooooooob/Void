extends GutTest

const A := BattleTypes.Side.ALLY
const E := BattleTypes.Side.ENEMY

func _battle(units: Array) -> Battle:
	var typed: Array[BattleUnit] = []
	typed.assign(units)
	return Battle.new(typed)


func test_init_links_units_and_order():
	var a := Fixture.unit(A, Vector2i(3, 1))
	var e := Fixture.unit(E, Vector2i(3, 1))
	var b := _battle([a, e])
	assert_same(a.battle, b)
	assert_eq([a.initial_index, e.initial_index], [0, 1])
	assert_not_null(b.events)

func test_melee_hits_front_most_enemy_in_same_row():
	var a := Fixture.unit(A, Vector2i(3, 1))
	var back := Fixture.unit(E, Vector2i(1, 1))
	var front := Fixture.unit(E, Vector2i(2, 1))
	var other_row := Fixture.unit(E, Vector2i(3, 0))
	var b := _battle([a, back, front, other_row])
	assert_same(b.melee_target(a), front)

func test_melee_none_when_row_empty():
	var a := Fixture.unit(A, Vector2i(3, 2))
	var b := _battle([a, Fixture.unit(E, Vector2i(3, 0))])
	assert_null(b.melee_target(a))

func test_melee_skips_dead():
	var a := Fixture.unit(A, Vector2i(3, 1))
	var dead := Fixture.unit(E, Vector2i(2, 1))
	dead.alive = false
	var alive := Fixture.unit(E, Vector2i(1, 1))
	var b := _battle([a, dead, alive])
	assert_same(b.melee_target(a), alive)

func test_area_targets_offsets_within_origin_side():
	# 범위 오프셋은 화면 기준(+x = 화면 오른쪽). 적 격자는 화면에서 좌우가 뒤집혀 있어
	# 적 기준의 (1, 0) 은 한 칸 뒤(열 -1)다.
	var origin := Fixture.unit(E, Vector2i(2, 1))
	var behind := Fixture.unit(E, Vector2i(1, 1))
	var front := Fixture.unit(E, Vector2i(3, 1))
	var below := Fixture.unit(E, Vector2i(2, 2))
	var ally_same_cell := Fixture.unit(A, Vector2i(1, 1))
	var b := _battle([origin, behind, front, below, ally_same_cell])
	var area: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, -2)]
	var got := b.area_targets(origin, area)
	assert_eq(got.size(), 3)
	for u in [origin, behind, below]:
		assert_has(got, u)
	assert_does_not_have(got, front)
	assert_does_not_have(got, ally_same_cell)

func test_area_targets_ally_side_uses_screen_right_as_plus_x():
	# 아군 격자는 화면과 방향이 같아 (1, 0) 은 한 칸 앞(열 +1)
	var origin := Fixture.unit(A, Vector2i(1, 1))
	var front := Fixture.unit(A, Vector2i(2, 1))
	var behind := Fixture.unit(A, Vector2i(0, 1))
	var b := _battle([origin, front, behind])
	var area: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0)]
	assert_eq(b.area_targets(origin, area), [origin, front] as Array[BattleUnit])

func test_empty_area_is_single_target():
	var origin := Fixture.unit(E, Vector2i(2, 1))
	var b := _battle([origin, Fixture.unit(E, Vector2i(3, 1))])
	assert_eq(b.area_targets(origin, [] as Array[Vector2i]), [origin] as Array[BattleUnit])

func test_grid_size_per_battle():
	# 행 2, 아군 3열, 적 5열 → 적의 맨 앞 열은 4
	var a := Fixture.unit(A, Vector2i(2, 1))
	var e_front := Fixture.unit(E, Vector2i(4, 1))
	var e_back := Fixture.unit(E, Vector2i(3, 1))
	var typed: Array[BattleUnit] = [a, e_front, e_back]
	var b := Battle.new(typed, 0, 2, 3, 5)
	assert_eq([b.grid_rows, b.cols_of(A), b.cols_of(E)], [2, 3, 5])
	assert_same(b.melee_target(a), e_front)
	# 아군 격자는 3열이라 열 3 은 밖, 적 격자는 5열이라 열 4 는 안
	assert_false(b.in_grid(A, Vector2i(3, 0)))
	assert_true(b.in_grid(E, Vector2i(4, 0)))
	assert_false(b.in_grid(E, Vector2i(0, 2)))
	var area: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0)]
	assert_eq(b.area_targets(a, area), [a] as Array[BattleUnit])

func test_default_grid_size():
	var typed: Array[BattleUnit] = [Fixture.unit(A, Vector2i.ZERO)]
	var b := Battle.new(typed)
	assert_eq([b.grid_rows, b.cols_of(A), b.cols_of(E)], [3, 4, 4])

func test_living_allies_enemies():
	var a1 := Fixture.unit(A, Vector2i(0, 0))
	var a2 := Fixture.unit(A, Vector2i(1, 0))
	a2.alive = false
	var e1 := Fixture.unit(E, Vector2i(0, 0))
	var b := _battle([a1, a2, e1])
	assert_eq(b.living(A), [a1] as Array[BattleUnit])
	assert_eq(b.allies_of(a1), [a1] as Array[BattleUnit])
	assert_eq(b.enemies_of(a1), [e1] as Array[BattleUnit])
	assert_same(b.unit_at(E, Vector2i(0, 0)), e1)
	assert_null(b.unit_at(A, Vector2i(1, 0)))


# --- 은신·봉인 (2026-12-02) ---

func _flag_status(id: String, field: StringName, value) -> StatusData:
	var s := Fixture.status(id)
	s.set(field, value)
	return s

func _card(attack_type: String, category := "attack") -> CardData:
	var c := CardData.new()
	c.attack_type = attack_type
	c.category = category
	c.sp = 0
	return c

func test_stealthed_enemy_not_a_ranged_origin():
	var a := Fixture.unit(A, Vector2i(3, 0))
	var hidden := Fixture.unit(E, Vector2i(3, 0))
	var seen := Fixture.unit(E, Vector2i(3, 1))
	var b := _battle([a, hidden, seen])
	b.apply_status(hidden, _flag_status("stealth", &"stealth", true), 1, hidden)
	var c := _card("ranged")
	a.hand.append(c)
	assert_eq(b.can_play(a, c, hidden), "origin")
	assert_eq(b.can_play(a, c, seen), "")

func test_all_stealthed_still_targetable():
	var a := Fixture.unit(A, Vector2i(3, 0))
	var e1 := Fixture.unit(E, Vector2i(3, 0))
	var e2 := Fixture.unit(E, Vector2i(3, 1))
	var b := _battle([a, e1, e2])
	for e in [e1, e2]:
		b.apply_status(e, _flag_status("stealth", &"stealth", true), 1, e)
	var c := _card("ranged")
	a.hand.append(c)
	assert_eq(b.can_play(a, c, e1), "")
	assert_eq(b.ranged_candidates(E).size(), 2)

func test_taunt_beats_stealth():
	var a := Fixture.unit(A, Vector2i(3, 0))
	var tank := Fixture.unit(E, Vector2i(3, 0))
	var other := Fixture.unit(E, Vector2i(3, 1))
	var b := _battle([a, tank, other])
	b.apply_status(tank, _flag_status("stealth", &"stealth", true), 1, tank)
	b.apply_status(tank, _flag_status("taunt", &"taunts", true), 1, tank)
	assert_eq(b.ranged_candidates(E), [tank])

func test_stealth_does_not_stop_melee():
	var a := Fixture.unit(A, Vector2i(3, 0))
	var front := Fixture.unit(E, Vector2i(3, 0))
	var back := Fixture.unit(E, Vector2i(1, 0))
	var b := _battle([a, front, back])
	b.apply_status(front, _flag_status("stealth", &"stealth", true), 1, front)
	assert_same(b.melee_target(a), front)

func test_sealed_category_blocks_card():
	var a := Fixture.unit(A, Vector2i(3, 0))
	var b := _battle([a, Fixture.unit(E, Vector2i(3, 0))])
	b.apply_status(a, _flag_status("seal_skill", &"sealed_category", "skill"), 1, a)
	var skill := _card("self", "skill")
	var atk := _card("self", "attack")
	a.hand.append_array([skill, atk])
	assert_eq(b.can_play(a, skill), "sealed")
	assert_eq(b.can_play(a, atk), "")
