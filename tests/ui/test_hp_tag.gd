extends GutTest
# 장면 속 사람의 발밑에 붙는 HP (숫자 + 막대). 보상·이벤트·휴식·상점처럼 양옆 유닛 줄이 없는 화면이 쓴다.

const TAG := preload("res://Scenes/ui/hp_tag/hp_tag.tscn")

func _tag(hp: int, max_hp: int) -> HpTag:
	var t: HpTag = TAG.instantiate()
	add_child_autofree(t)
	t.set_hp(hp, max_hp)
	return t


func test_shows_number_and_bar() -> void:
	var t := _tag(36, 100)
	assert_eq(t.get_node("%Number").text, "36")
	assert_almost_eq(t.fill_ratio(), 0.36, 0.01)
	assert_false(t.get_node("%After").visible)


func test_never_looks_empty_while_alive() -> void:
	assert_gt(_tag(1, 1000).fill_ratio(), 0.0)
	assert_eq(_tag(0, 100).fill_ratio(), 0.0)


func test_low_hp_turns_red() -> void:
	assert_eq(_tag(30, 100).number_color(), UiInk.BAD)
	assert_eq(_tag(31, 100).number_color(), UiInk.WHITE)


# 고르기 전에 "이렇게 된다"를 미리 보인다: 36 ▶ 30
func test_preview_loss_and_gain() -> void:
	var t := _tag(36, 100)
	t.preview(30)
	assert_true(t.get_node("%After").visible)
	assert_eq(t.get_node("%AfterNumber").text, "30")
	assert_eq(t.get_node("%AfterNumber").get_theme_color("font_color"), UiInk.BAD)
	assert_almost_eq(t.fill_ratio(), 0.30, 0.01, "남을 만큼만 차 있다")
	t.preview(66)
	assert_eq(t.get_node("%AfterNumber").get_theme_color("font_color"), UiInk.GOOD)
	t.clear_preview()
	assert_false(t.get_node("%After").visible)
	assert_almost_eq(t.fill_ratio(), 0.36, 0.01)


func test_preview_of_same_value_shows_nothing() -> void:
	var t := _tag(100, 100)
	t.preview(100)
	assert_false(t.get_node("%After").visible)


# 줄어들면 숫자는 바로, 막대는 잃은 만큼이 하얗게 남았다가 따라 줄어든다
func test_loss_drains_the_bar() -> void:
	var t := _tag(60, 100)
	t.move_to(30)
	assert_eq(t.get_node("%Number").text, "30")
	assert_almost_eq(t.fill_ratio(), 0.30, 0.02)
	assert_true(t.get_node("%Next").visible, "잃은 만큼이 남아 있다")
	assert_almost_eq(t.get_node("%Next").size.x / t.get_node("%Back").size.x, 0.30, 0.05)
	await wait_seconds(1.2)
	assert_false(t.get_node("%Next").visible)


# 늘어나면 숫자는 바로, 막대는 차오른다
func test_gain_fills_the_bar() -> void:
	var t := _tag(30, 100)
	t.move_to(60)
	assert_eq(t.get_node("%Number").text, "60")
	assert_lt(t.fill_ratio(), 0.4)
	await wait_seconds(1.2)
	assert_almost_eq(t.fill_ratio(), 0.60, 0.01)


func test_no_motion_when_ink_motion_is_off() -> void:
	GameSettings.ink_motion = false
	var t := _tag(60, 100)
	t.move_to(30)
	GameSettings.ink_motion = true
	assert_false(t.get_node("%Next").visible)
	assert_almost_eq(t.fill_ratio(), 0.30, 0.01)


# 자리에 맞춰 넓히면 막대도 같이 넓어진다
func test_bar_follows_the_width() -> void:
	var t: HpTag = TAG.instantiate()
	t.size.x = 120.0
	add_child_autofree(t)
	t.set_hp(50, 100)
	assert_almost_eq(t.get_node("%Back").size.x, 114.0, 0.01)
	assert_almost_eq(t.fill_ratio(), 0.5, 0.02)
