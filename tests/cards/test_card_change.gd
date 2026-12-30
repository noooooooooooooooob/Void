extends GutTest
# 강화 전후로 달라지는 것 (CardChange): 카드 강화 화면이 카드 밑에 두 줄까지 적는다.

func _card(percent := 0.0, bleed := 0, area: Array[Vector2i] = [], sp := 1) -> CardData:
	var c := CardData.new()
	c.sp = sp
	c.area = area
	if percent > 0.0:
		var d := DamageEffect.new()
		d.percent = percent
		c.effects.append(d)
	if bleed > 0:
		var a := ApplyStatusEffect.new()
		a.status = load("res://statuses/data/blood.tres")
		a.stacks = bleed
		c.effects.append(a)
	return c


func test_only_what_differs():
	assert_eq(CardChange.lines(_card(60, 3), _card(50, 5)), PackedStringArray(["피해 60% ▸ 50%", "출혈 3 ▸ 5"]))
	assert_eq(CardChange.lines(_card(60, 3), _card(60, 5)), PackedStringArray(["출혈 3 ▸ 5"]))

func test_area_counts_cells():
	var one: Array[Vector2i] = []
	var three: Array[Vector2i] = [Vector2i.ZERO, Vector2i(0, 1), Vector2i(0, -1)]
	assert_eq(CardChange.lines(_card(60, 0, one), _card(60, 0, three)), PackedStringArray(["맞는 칸 1 ▸ 3"]))

func test_cost():
	assert_eq(CardChange.lines(_card(60), _card(60, 0, [], 0)), PackedStringArray(["SP 1 ▸ 0"]))

func test_new_number_starts_from_nothing():
	assert_eq(CardChange.lines(_card(60), _card(60, 2)), PackedStringArray(["출혈 0 ▸ 2"]))

func test_two_lines_at_most():
	assert_eq(CardChange.lines(_card(60, 3), _card(50, 5, [], 2)).size(), 2)

func test_same_numbers_point_to_the_text():
	var other := _card(60)
	other.description_loc = {"ko": "광폭이면 두 번"}
	assert_eq(CardChange.lines(_card(60), other), PackedStringArray([tr("UI_CHANGE_TEXT")]))
	assert_eq(CardChange.lines(_card(60), _card(60)), PackedStringArray())
