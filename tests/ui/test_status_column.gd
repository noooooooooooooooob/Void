extends GutTest
# 전투 화면 양옆의 유닛 줄과 그 묶음 (설계 2026-12-30-ink-and-parchment-ui-design.md "전투")

const COLUMN := "res://Scenes/ui/battle_screen/status_column.tscn"
const ROW := "res://Scenes/ui/battle_screen/unit_status_row.tscn"
const FOE := "res://Scenes/ui/battle_screen/unit_status_row_enemy.tscn"
const A := BattleTypes.Side.ALLY
const E := BattleTypes.Side.ENEMY


func _unit(side := A, statuses := 0) -> BattleUnit:
	var u := Fixture.unit(side, Vector2i.ZERO)
	for i in statuses:
		var s := Fixture.status("s%d" % i)
		s.name_loc = {"ko": "상태"}
		u.add_status(s, 1, u)
	return u


func _column(counts: Array, side := A) -> StatusColumn:
	var c: StatusColumn = load(COLUMN).instantiate()
	add_child_autofree(c)
	for n in counts:
		var r: UnitStatusRow = load(ROW if side == A else FOE).instantiate()
		c.add_child(r)
		r.set_unit(_unit(side, n))
	c.arrange(true)
	return c


func _sum(rows: PackedInt32Array, base: int, gap: int) -> int:
	var t := 0
	for n in rows:
		t += base + n * 36 + gap
	return t


# --- 접기 셈 ---

func test_fold_leaves_everything_when_it_fits():
	assert_eq(StatusColumn.fold(PackedInt32Array([1, 0, 2]), 36, 105, 9, 558), PackedInt32Array([1, 0, 2]))

func test_fold_takes_from_the_longest_row_first():
	assert_eq(StatusColumn.fold(PackedInt32Array([1, 5, 2]), 36, 105, 9, 558), PackedInt32Array([1, 3, 2]))

func test_fold_never_goes_below_one_line():
	var got := StatusColumn.fold(PackedInt32Array([4, 4, 4, 4]), 36, 99, 3, 558)
	assert_eq(got, PackedInt32Array([1, 1, 1, 1]))
	assert_lte(_sum(got, 99, 3), 558)
	assert_eq(StatusColumn.fold(PackedInt32Array([3, 3, 3, 3, 3]), 36, 99, 3, 200), PackedInt32Array([1, 1, 1, 1, 1]))


# --- 묶음 ---

func test_rows_are_stacked_without_overlap_and_stay_above_the_grid():
	for counts in [[0, 3, 5], [12, 12, 12, 12], [2], [30, 0, 0, 0]]:
		var c := _column(counts)
		var y := 0.0
		for r in c.rows():
			assert_gte(r.position.y, y, str(counts))
			y = r.position.y + r.size.y
		assert_lte(y, c.size.y, "격자 첫 행 위에서 멈춘다 %s" % str(counts))

func test_rows_stand_apart():
	var c := _column([3, 0, 12, 1])
	var rows := c.rows()
	for i in range(1, rows.size()):
		assert_gte(rows[i].position.y - rows[i - 1].get_rect().end.y, 12.0, "한 덩어리로 붙지 않는다")
	# 먹은 얼굴과 HP 뒤에만 있고, 상태 기호는 그 아래에 놓인다
	for r in rows:
		var ink: Rect2 = r.get_node("%Stroke").get_rect()
		assert_eq(ink.size.y, rows[0].get_node("%Stroke").size.y, "상태가 몇 개든 먹은 그대로")
		assert_gte(r.get_node("%Strip").position.y, ink.end.y)
		assert_true(Rect2(Vector2.ZERO, r.size).encloses(r.get_node("%Portrait").get_rect()))

func test_a_crowd_still_fits():
	var c := _column([12, 12, 12, 12, 12])
	assert_lte(c.rows()[-1].get_rect().end.y, c.size.y)

func test_hidden_statuses_are_counted():
	var c := _column([12, 12, 12, 12])
	for r in c.rows():
		var shown: int = r.get_node("%StatusIcons").get_children().filter(func(i): return i is StatusIcon and i.visible).size()
		assert_lt(shown, 12)
		assert_true(r.get_node("%More").visible)
		assert_eq(r.get_node("%More").text, "+%d" % (12 - shown))

func test_few_statuses_do_not_fold():
	var c := _column([3, 1, 0])
	for r in c.rows():
		assert_false(r.get_node("%More").visible)

func test_hovering_more_opens_only_that_row_until_the_mouse_leaves():
	var c := _column([12, 12, 12, 12])
	var r: UnitStatusRow = c.rows()[1]
	var before := r.size.y
	r.get_node("%More").mouse_entered.emit()
	c.arrange(true)
	assert_true(r.opened)
	assert_gt(r.size.y, before)
	assert_false(r.get_node("%More").visible)
	assert_eq(r.get_node("%StatusIcons").get_children().filter(func(i): return i is StatusIcon and i.visible).size(), 12)
	assert_false(c.rows()[0].opened)
	assert_gte(c.rows()[2].position.y, r.position.y + r.size.y, "아래 줄은 내려간다")
	r.mouse_exited.emit()
	c.arrange(true)
	assert_false(r.opened)
	assert_eq(r.size.y, before)

func test_dead_ally_stays_dead_enemy_leaves():
	var allies := _column([1, 1])
	var a: UnitStatusRow = allies.rows()[0]
	a.show_state({"hp": 0, "block": 0, "stamina": 0, "statuses": [], "alive": false})
	assert_true(a.get_node("%Down").visible)
	assert_true(a.visible)
	var foes := _column([1, 1], E)
	var f: UnitStatusRow = foes.rows()[0]
	f.leave_time = 0.0
	f.show_state({"hp": 0, "block": 0, "stamina": 0, "statuses": [], "alive": false})
	await wait_process_frames(2)
	foes.arrange(true)
	assert_false(f.visible)
	assert_eq(foes.rows()[1].position.y, 0.0, "남은 줄이 올라온다")


# --- 줄 하나 ---

func _row(side := A) -> UnitStatusRow:
	var r: UnitStatusRow = load(ROW if side == A else FOE).instantiate()
	add_child_autofree(r)
	return r

func test_row_shows_hp_block_and_stamina():
	var r := _row()
	var u := _unit()
	u.block = 7
	u.stamina = 60
	r.set_unit(u)
	assert_eq(r.get_node("%Hp").text, str(u.hp))
	assert_eq(r.get_node("%StaminaBar").value, 60.0)
	assert_true(r.get_node("%BlockIcon").visible)
	assert_eq(r.get_node("%Block").text, "7")
	u.block = 0
	r.refresh()
	assert_false(r.get_node("%BlockIcon").visible)
	assert_false(r.get_node("%Block").visible)

func test_low_hp_turns_red_for_allies_only():
	for side in [A, E]:
		var r := _row(side)
		var u := _unit(side)
		u.hp = 5
		r.set_unit(u)
		assert_eq(r.get_node("%Hp").get_theme_color("font_color"), UiInk.BAD if side == A else UiInk.WHITE)

func test_bad_statuses_come_first_then_good_then_innate():
	var u := Fixture.unit(A, Vector2i.ZERO)
	for q in [["p", BattleTypes.StatusTag.PASSIVE], ["g", BattleTypes.StatusTag.BUFF], ["b", BattleTypes.StatusTag.DEBUFF], ["g2", BattleTypes.StatusTag.BUFF]]:
		var s := Fixture.status(q[0])
		s.tag = q[1]
		u.add_status(s, 1, u)
	var r := _row()
	r.set_unit(u)
	assert_eq(r.icons().map(func(i): return i.data.id), ["b", "g", "g2", "p"])

func test_hovering_a_symbol_reports_that_status_only():
	var r := _row()
	r.set_unit(_unit(A, 2))
	watch_signals(r)
	var icon: StatusIcon = r.icons()[1]
	icon.mouse_entered.emit()
	assert_signal_emitted_with_parameters(r, "status_hovered", [icon])
	icon.mouse_exited.emit()
	assert_signal_emitted(r, "status_unhovered")

func test_preview_shows_what_will_be_left():
	var r := _row(E)
	var u := _unit(E)
	u.stamina = 100
	r.set_unit(u)
	r.preview(u.hp - 12, 80, 0)
	assert_eq(r.get_node("%Hp").text, str(u.hp - 12))
	assert_eq(r.get_node("%Hp").get_theme_color("font_color"), UiInk.LAMP)
	assert_eq(r.get_node("%StaminaBar").value, 80.0)
	assert_true(r.get_node("%StaminaNext").visible)
	assert_true(r.get_node("%HpNext").visible)
	r.clear_preview()
	assert_eq(r.get_node("%Hp").text, str(u.hp))
	assert_false(r.get_node("%HpNext").visible)
	assert_eq(r.get_node("%StaminaBar").value, 100.0)

func test_preview_colors_on_the_ally_side():
	var r := _row()
	var u := _unit()
	u.hp -= 10
	r.set_unit(u)
	r.preview(u.hp + 5, u.stamina, 0)
	assert_eq(r.get_node("%Hp").get_theme_color("font_color"), UiInk.GOOD)
	r.preview(u.hp - 5, u.stamina, 0)
	assert_eq(r.get_node("%Hp").get_theme_color("font_color"), UiInk.BAD)
	r.preview(u.hp, u.stamina, 8)
	assert_true(r.get_node("%Block").visible)
	assert_eq(r.get_node("%Block").text, "8")
	assert_eq(r.get_node("%Block").get_theme_color("font_color"), UiInk.GOOD)

func test_active_row_is_marked_with_lamp_color():
	var r := _row()
	r.set_unit(_unit())
	assert_ne(r.get_node("%Portrait").frame_color, UiInk.LAMP)
	r.is_active = true
	assert_eq(r.get_node("%Portrait").frame_color, UiInk.LAMP)

func test_name_shows_only_while_looking():
	for side in [A, E]:
		var r := _row(side)
		var u := _unit(side, 1)
		u.data.name_loc = {"ko": "아주아주 길고 긴 이름의 유닛"}
		r.set_unit(u)
		var tag: Label = r.get_node("%NameTag")
		assert_false(tag.visible)
		r.looked = true
		await wait_process_frames(2)
		assert_true(tag.visible)
		assert_eq(tag.text, u.data.loc_name())
		# 줄을 덮지 않고 화면 안쪽으로 뻗는다
		assert_false(tag.get_rect().intersects(Rect2(Vector2.ZERO, r.size)))
		assert_eq(tag.position.x > 0.0, side == A)
		# 상태 설명이 같은 자리에 뜨므로 그동안은 비킨다
		r.icons()[0].mouse_entered.emit()
		assert_false(tag.visible)
		r.icons()[0].mouse_exited.emit()
		assert_true(tag.visible)
		r.looked = false
		assert_false(tag.visible)
