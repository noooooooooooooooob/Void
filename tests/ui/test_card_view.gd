extends GutTest
# 카드 한 장 (CardView): 접힌 모습 = 이름과 큰 숫자, 펼친 모습 = 설명까지. 비용은 불꽃, 분류는 그림 바탕색

const SCENE := preload("res://Scenes/ui/card_view/card_view.tscn")

var kw_dir: String

func before_each():
	kw_dir = "user://test_kw_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(kw_dir)
	var kw := KeywordData.new()
	kw.id = "k1"
	kw.name_loc = {"ko": "개전"}
	kw.description_loc = {"ko": "덱 맨 위에 올라간다"}
	ResourceSaver.save(kw, kw_dir.path_join("개전.tres"))

func after_each():
	DirAccess.remove_absolute(kw_dir.path_join("개전.tres"))
	DirAccess.remove_absolute(kw_dir)

func _status(id: String) -> StatusData:
	return StatusData.find(id)

func _hit(percent: float) -> DamageEffect:
	var d := DamageEffect.new()
	d.percent = percent
	return d

func _apply(id: String, stacks: int) -> ApplyStatusEffect:
	var a := ApplyStatusEffect.new()
	a.status = _status(id)
	a.stacks = stacks
	return a

func _card(effects: Array = [], text := "대상에게 ATK 60%, 출혈 3") -> CardData:
	var c := CardData.new()
	c.name_loc = {"ko": "피의 참격"}
	c.description_loc = {"ko": text}
	c.sp = 2
	c.category = "special"
	c.attack_type = "ranged"
	c.keywords = PackedStringArray(["k1", "deleted"])
	c.effects.assign(effects)
	return c

func _view(card: CardData, compact := false) -> CardView:
	var v: CardView = add_child_autofree(SCENE.instantiate())
	v.keyword_dir = kw_dir
	v.compact = compact
	v.set_card(card)
	return v

func _shown_flames(v: CardView) -> int:
	return v.get_node("%Flames").get_children().filter(func(f): return f.visible).size() if v.get_node("%Flames").visible else 0


# 카드 왼쪽 위에서 n 까지가 한 점(3px)의 배수인지
func _on_dots(v: CardView, n: Control) -> bool:
	var at := n.global_position - v.global_position
	return is_zero_approx(fposmod(at.x, 3.0)) and is_zero_approx(fposmod(at.y, 3.0))

# --- 글과 비용 ---

func test_name_and_description():
	var v := _view(_card())
	assert_eq(v.get_node("%Name").text, "피의 참격")
	assert_eq(v.get_node("%Text").get_parsed_text(), "대상에게 ATK 60%, 출혈 3")

func test_cost_is_flames():
	var v := _view(_card())
	assert_eq(_shown_flames(v), 2)
	assert_false(v.get_node("%CostText").visible)

func test_free_card_says_zero():
	var c := _card()
	c.sp = 0
	var v := _view(c)
	assert_eq(_shown_flames(v), 0)
	assert_true(v.get_node("%CostText").visible)
	assert_eq(v.get_node("%CostText").text, "0")

func test_expensive_card_uses_one_flame_and_a_number():
	var c := _card()
	c.sp = 9
	var v := _view(c)
	assert_eq(_shown_flames(v), 1)
	assert_eq(v.get_node("%CostText").text, "9")

func test_kind_is_the_picture_color():
	var v := _view(_card())
	var p: CardPicture = v.get_node("%Picture")
	assert_eq(p.colors()[0], p.special_color)

func test_unnamed_card():
	var c := _card()
	c.name_loc = {}
	assert_eq(_view(c).get_node("%Name").text, tr("UI_COMMON_UNNAMED"))

func test_brackets_in_text_are_not_eaten():
	var v := _view(_card([], "[광폭]이면 2회"))
	assert_eq(v.get_node("%Text").get_parsed_text(), "[광폭]이면 2회")


# --- 큰 숫자 ---

func test_numbers_are_percent_until_battle_fills_them():
	var c := _card([_hit(60), _apply("bleed", 3)])
	var v := _view(c)
	assert_eq(v.number_texts(), ["60%", "3"])
	var n := CardNumbers.new()
	n.in_battle = true
	n.add(CardNumbers.Kind.DAMAGE, "9", null, 2)
	v.show_numbers(n)
	assert_eq(v.number_texts(), ["9×2"])

func test_card_without_numbers_moves_the_text_up():
	var with_numbers := _view(_card([_hit(60)]))
	var without := _view(_card())
	assert_false(without.get_node("%Numbers").visible)
	assert_lt(without.get_node("%Text").position.y, with_numbers.get_node("%Text").position.y)

func test_too_many_numbers_get_tighter_instead_of_sticking_out():
	var n := CardNumbers.new()
	n.in_battle = true
	n.add(CardNumbers.Kind.DAMAGE, "128", null, 5)
	n.add(CardNumbers.Kind.BLOCK, "150")
	n.add_status(_status("bleed"), 12)
	var v := _view(_card(), true)
	v.show_numbers(n)
	var row: Control = v.get_node("%Numbers")
	assert_lte(row.position.x + row.get_combined_minimum_size().x * row.scale.x, v.size.x)


# --- 접힌 모습 / 펼친 모습 ---

func test_numbers_sit_on_the_dot_grid():
	# 기호 높이(33·27·24)와 글씨 높이가 섞여도 픽셀이 반 칸씩 어긋나지 않는다
	var sp := GainSpEffect.new()
	for in_battle in [true, false]:
		var card := _card([_apply("bleed", 3), sp if in_battle else _hit(60)])
		for compact in [true, false]:
			var v := _view(card, compact)
			var numbers := CardNumbers.of_card(card)
			numbers.in_battle = in_battle
			v.show_numbers(numbers)
			await wait_physics_frames(2)
			for chip: CardChip in v.get_node("%Numbers").get_children():
				for part in ["%Symbol", "%Text"]:
					var n: Control = chip.get_node(part)
					if n.visible:
						assert_true(_on_dots(v, n), "%s %s %s" % [chip.text, part, n.global_position - v.global_position])


func test_compact_shows_only_name_and_numbers():
	var v := _view(_card([_hit(60)]), true)
	assert_eq(v.size, v.compact_size)
	assert_false(v.get_node("%Text").visible)
	assert_true(v.get_node("%Numbers").visible)
	v.compact = false
	assert_true(v.get_node("%Text").visible)
	assert_eq(v.size.x, v.full_width)

func test_longer_text_makes_the_card_taller():
	var short := _view(_card([], "짧다"))
	var long := _view(_card([], "한 줄\n두 줄\n세 줄"))
	assert_eq(long.size.x, short.size.x)
	assert_almost_eq(long.size.y - short.size.y, 2 * 39.0, 1.0)

func test_very_long_text_makes_the_card_wider_first():
	var v := _view(_card([], "가나다라 ".repeat(24)))
	assert_gt(v.size.x, v.full_width)
	assert_lte(v.size.x, v.widest)

func test_text_stays_inside_the_card():
	for c in [_card([], "가나다라 ".repeat(30)), _card([_hit(60)], "한 줄")]:
		var v := _view(c)
		var t: RichTextLabel = v.get_node("%Text")
		await wait_process_frames(2)
		assert_lte(t.global_position.y + t.get_content_height(), v.global_position.y + v.size.y)

func test_fixed_height_shrinks_the_picture_before_growing():
	var v := _view(_card([_hit(60)], "한 줄"))
	v.full_width = 348
	v.full_height = 450
	v.set_card(v.card)
	assert_eq(v.size, Vector2(348, 450))
	var tall: float = v.get_node("%Picture").size.y
	v.set_card(_card([_hit(60)], "가나다라 ".repeat(10)))
	assert_eq(v.size, Vector2(348, 450))
	assert_lt(v.get_node("%Picture").size.y, tall)

func test_containers_get_the_size():
	var v := _view(_card())
	assert_eq(v.custom_minimum_size, v.size)


# --- 상태 ---

func test_dimmed_card_is_dark_and_back():
	var v := _view(_card([_hit(60)]))
	var usual: Color = v.get_node("%Name").get_theme_color("font_color")
	v.set_dimmed(true)
	assert_true(v.is_dimmed())
	assert_true(v.get_node("%Dark").visible)
	assert_true(v.get_node("%Picture").dimmed)
	assert_ne(v.get_node("%Name").get_theme_color("font_color"), usual)
	v.set_dimmed(false)
	assert_false(v.get_node("%Dark").visible)
	assert_eq(v.get_node("%Name").get_theme_color("font_color"), usual)

func test_selected_has_a_border():
	var v := _view(_card())
	assert_false(v.get_node("%Select").visible)
	v.selected = true
	assert_true(v.get_node("%Select").visible)

func test_is_upgraded_only_for_upgrade_versions():
	var base: CardData = load("res://cards/data/브람/돌주먹.tres")
	assert_false(CardView.is_upgraded(base))
	assert_true(CardView.is_upgraded(base.upgrades[0]))
	assert_false(CardView.is_upgraded(_card()))

func test_upgraded_card_looks_different_and_back():
	var base: CardData = load("res://cards/data/브람/돌주먹.tres")
	var v := _view(base)
	var sheet: CanvasItem = v.get_node("%Sheet")
	assert_eq(sheet.modulate, Color.WHITE)
	v.set_card(base.upgrades[0])
	assert_eq(sheet.modulate, v.upgraded_tint)
	v.set_card(base)
	assert_eq(sheet.modulate, Color.WHITE)

func test_face_down_toggles_back():
	var v := _view(_card())
	assert_false(v.is_face_down())
	assert_false(v.get_node("%Back").visible)
	v.set_face_down(true)
	assert_true(v.is_face_down())
	assert_true(v.get_node("%Back").visible)
	v.set_face_down(false)
	assert_false(v.get_node("%Back").visible)


# --- 옆에 뜨는 설명 ---

func test_tips_explain_statuses_and_keywords():
	var v := _view(_card([_hit(60), _apply("bleed", 3)]))
	assert_eq(v.tip_titles(), [_status("bleed").loc_name(), "개전"], "없어진 키워드는 건너뛴다")
	v.show_tips()
	var tips: Control = v.get_node("%Tips")
	assert_true(tips.visible)
	assert_eq(tips.get_child_count(), 2)
	assert_eq(tips.get_child(1).get_node("%Body").text, "덱 맨 위에 올라간다")
	v.hide_tips()
	assert_false(tips.visible)

func test_statuses_with_unknown_amounts_are_explained_too():
	var boil: CardData = load("res://cards/data/홍연/흡혈.tres").upgrades[2]
	assert_has(_view(boil).tip_titles(), _status("boiling_blood").loc_name())

func test_no_tips_without_statuses_and_keywords():
	var c := _card([_hit(60)])
	c.keywords = PackedStringArray()
	var v := _view(c)
	v.show_tips()
	assert_false(v.get_node("%Tips").visible)

func test_tips_go_right_and_left_when_there_is_no_room():
	var v := _view(_card())
	v.global_position = Vector2(300, 300)
	v.show_tips()
	var tips: Control = v.get_node("%Tips")
	assert_gte(tips.global_position.x, v.global_position.x + v.size.x)
	v.global_position = Vector2(v.get_viewport_rect().size.x - v.size.x - 10, 300)
	v.show_tips()
	assert_lte(tips.global_position.x + tips.size.x, v.global_position.x)

func test_mouse_over_shows_tips_unless_the_screen_does_it():
	var v := _view(_card())
	v.mouse_entered.emit()
	assert_true(v.get_node("%Tips").visible)
	v.mouse_exited.emit()
	assert_false(v.get_node("%Tips").visible)
	v.tips_on_hover = false
	v.mouse_entered.emit()
	assert_false(v.get_node("%Tips").visible)

# 못 쓰는 카드는 바탕이 어두워서 붉은 글씨가 안 보인다
func test_dimmed_text_has_no_red_marks():
	var v := _view(_card([_hit(60), _apply("bleed", 3)]))
	assert_string_contains(v.get_node("%Text").text, "[color")
	v.set_dimmed(true)
	assert_false(v.get_node("%Text").text.contains("[color"))
	assert_eq(v.get_node("%Text").get_parsed_text(), "대상에게 ATK 60%, 출혈 3")
	v.set_dimmed(false)
	assert_string_contains(v.get_node("%Text").text, "[color")

func test_a_word_is_explained_only_once():
	var kw := KeywordData.new()
	kw.id = "k2"
	kw.name_loc = {"ko": _status("bleed").loc_name()}
	ResourceSaver.save(kw, kw_dir.path_join("k2.tres"))
	var c := _card([_apply("bleed", 3)])
	c.keywords = PackedStringArray(["k2", "k1"])
	var v := _view(c)
	assert_eq(v.tip_titles(), [_status("bleed").loc_name(), "개전"])
	v.show_tips()
	assert_eq(v.get_node("%Tips").get_child_count(), 2)
	DirAccess.remove_absolute(kw_dir.path_join("k2.tres"))
