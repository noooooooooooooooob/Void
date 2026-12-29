extends GutTest
# 상태 기호 한 칸과 설명 쪽지 (설계 2026-12-30-ink-and-parchment-ui-design.md, 처음은 2026-12-02-status-icons-design.md)

const Tag := BattleTypes.StatusTag
const ICON := "res://Scenes/ui/battle_screen/status_icon.tscn"
const TIP := "res://Scenes/ui/info_tip/info_tip.tscn"

func _icon() -> StatusIcon:
	var i: StatusIcon = load(ICON).instantiate()
	add_child_autofree(i)
	return i

func _data(id: String, name: String, desc := "설명", tag := Tag.BUFF, uses := true) -> StatusData:
	var s := Fixture.status(id, uses)
	s.name_loc = {"ko": name}
	s.description_loc = {"ko": desc}
	s.tag = tag
	return s

func _tip() -> InfoTip:
	var t: InfoTip = load(TIP).instantiate()
	add_child_autofree(t)
	return t

func _lines(t: InfoTip) -> Array:
	return t.get_node("%Notes").get_children().map(func(n): return n.get_node("%Text").text)


# --- 기호 한 칸 ---

func test_picture_is_tinted_with_the_status_color():
	var d := _data("bleed", "출혈")
	d.icon = PlaceholderTexture2D.new()
	d.icon_color = Color.RED
	var i := _icon()
	i.set_status(d, 1)
	assert_true(i.get_node("%Picture").visible)
	assert_eq(i.get_node("%Picture").modulate, Color.RED)
	assert_false(i.get_node("%Fallback").visible)

func test_letter_box_when_there_is_no_picture():
	var i := _icon()
	i.set_status(_data("vulnerable", "취약"), 1)
	assert_true(i.get_node("%Fallback").visible)
	assert_false(i.get_node("%Picture").visible)
	assert_eq(i.get_node("%Letter").text, "취")
	i.set_status(_data("weak", ""), 1)
	assert_eq(i.get_node("%Letter").text, "W", "이름이 비면 id")

func test_line_color_tells_good_from_bad():
	var i := _icon()
	var line: ColorRect = i.get_node("%Line")
	i.set_status(_data("a", "나쁨", "x", Tag.DEBUFF), 1)
	assert_true(line.visible)
	assert_eq(line.color, UiInk.BAD_LINE)
	i.set_status(_data("b", "좋음", "x", Tag.BUFF), 1)
	assert_eq(line.color, UiInk.GOOD_LINE)
	i.set_status(_data("c", "타고남", "x", Tag.PASSIVE), 1)
	assert_false(line.visible)

func test_number_only_for_statuses_that_count():
	var i := _icon()
	i.set_status(_data("frenzy", "광폭", "x", Tag.BUFF, false), 1)
	assert_false(i.get_node("%Stacks").visible)
	i.set_status(_data("bleed", "출혈"), 3)
	assert_true(i.get_node("%Stacks").visible)
	assert_eq(i.get_node("%Stacks").text, "3")

func test_level_status_shows_level_not_coins():
	var u := Fixture.unit(BattleTypes.Side.ALLY, Vector2i.ZERO)
	var d := _data("eye", "혈안", "x", Tag.PASSIVE)
	d.show_level = true
	u.add_status(d, 5, u).level = 2
	var i := _icon()
	i.set_status(d, 5, u)
	assert_eq(i.get_node("%Stacks").text, "2")

func test_every_visible_status_has_a_picture():
	var missing := []
	for f in DirAccess.get_files_at("res://statuses/data"):
		var d: StatusData = load("res://statuses/data/" + f.trim_suffix(".remap"))
		if not d.hidden and d.icon == null:
			missing.append(f)
	assert_eq(missing, [])


# --- 설명 쪽지 ---

func test_tip_shows_name_kind_and_description():
	var t := _tip()
	t.show_status(_data("bleed", "출혈", "드로우 턴에 피해", Tag.DEBUFF), 3)
	assert_true(t.visible)
	assert_eq(t.get_node("%Title").text, "출혈")
	assert_eq(t.get_node("%Body").text, "드로우 턴에 피해")
	assert_eq(t.get_node("%Count").text, tr("UI_STATUS_COUNT_STACKS") % 3)
	assert_eq(t.get_node("%Kind").text, tr("UI_STATUS_KIND_BAD"))
	assert_eq(t.get_node("%Kind").get_theme_color("font_color"), UiInk.BAD)
	assert_false(t.get_node("%NotesBox").visible)

func test_tip_count_words():
	var t := _tip()
	var d := _data("protect", "보호")
	d.count_kind = StatusData.CountKind.TURNS
	t.show_status(d, 2)
	assert_eq(t.get_node("%Count").text, tr("UI_STATUS_COUNT_TURNS") % 2)
	d.count_kind = StatusData.CountKind.TIMES
	t.show_status(d, 1)
	assert_eq(t.get_node("%Count").text, tr("UI_STATUS_COUNT_TIMES") % 1)
	t.show_status(_data("frenzy", "광폭", "x", Tag.BUFF, false), 1)
	assert_false(t.get_node("%Count").visible)

func test_tip_hides_empty_description_and_uses_id_without_name():
	var t := _tip()
	t.show_status(_data("weak", "", ""), 1)
	assert_eq(t.get_node("%Title").text, "weak")
	assert_false(t.get_node("%Body").visible)

func test_tip_notes_come_from_the_live_status_and_mark_the_current_one():
	var u := Fixture.unit(BattleTypes.Side.ALLY, Vector2i.ZERO)
	var d := _data("eye", "혈안", "x", Tag.PASSIVE)
	var inst := u.add_status(d, 3, u)
	inst.notes = PackedStringArray(["미몽: [b]이동 -1", "반개: 공격 +10%"])
	inst.highlighted_note = 1
	var t := _tip()
	t.show_status(d, 3, u)
	assert_true(t.get_node("%NotesBox").visible)
	assert_eq(_lines(t), ["미몽: [b]이동 -1", "반개: 공격 +10%"])
	var on := t.get_node("%Notes").get_children().map(func(n): return n.current)
	assert_eq(on, [false, true])
	# 다시 부르면 줄이 겹치지 않는다
	t.show_status(d, 3, u)
	assert_eq(_lines(t).size(), 2)

func test_tip_level_and_coins():
	var eye: StatusData = load("res://statuses/data/blood_eye.tres")
	assert_true(eye.show_level)
	var u := Fixture.unit(BattleTypes.Side.ALLY, Vector2i.ZERO)
	var inst := u.add_status(eye, 2, u)
	inst.level = 1
	var t := _tip()
	t.show_status(eye, 2, u)
	assert_eq(t.get_node("%Count").text, tr("UI_STATUS_LEVEL").format({"level": 1, "coins": 2, "next": 4}))
	inst.level = 4
	t.show_status(eye, 0, u)
	assert_eq(t.get_node("%Count").text, tr("UI_STATUS_LEVEL_MAX") % 4)

func test_plain_tip():
	var t := _tip()
	t.show_text("비", "모든 유닛 공격력 −10%", null, UiInk.BLUE)
	assert_eq(t.get_node("%Title").text, "비")
	assert_false(t.get_node("%Kind").visible)
	assert_false(t.get_node("%Count").visible)
	assert_false(t.get_node("%Symbol").visible)

func test_tip_stays_inside_the_screen():
	var t := _tip()
	t.show_text("제목", "본문")
	var screen := t.get_viewport_rect().size
	t.place(Vector2(5000, 5000))
	assert_true(Rect2(Vector2.ZERO, screen).encloses(Rect2(t.position, t.size)), str(t.position, t.size))
	t.place(Vector2(-50, -50))
	assert_true(Rect2(Vector2.ZERO, screen).encloses(Rect2(t.position, t.size)))
