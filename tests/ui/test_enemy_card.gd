extends GutTest
# 적의 카드 (EnemyCard): 할 일 딱지에 마우스를 올리면 뜨는 이름·숫자·하는 일

const SCENE := preload("res://Scenes/ui/battle_screen/enemy_card.tscn")

func _card(text: String, effects: Array) -> CardData:
	var c := CardData.new()
	c.name_loc = {"ko": "할퀴는 손"}
	c.description_loc = {"ko": text}
	c.category = "attack"
	c.effects.assign(effects)
	return c

func _hit(percent := 100) -> DamageEffect:
	var d := DamageEffect.new()
	d.percent = percent
	return d

func _bleed() -> ApplyStatusEffect:
	var b := ApplyStatusEffect.new()
	b.status = StatusData.find("bleed")
	b.stacks = 3
	return b

func _shown(card: CardData) -> EnemyCard:
	var v: EnemyCard = add_child_autofree(SCENE.instantiate())
	v.show_card(card, null, null, CardNumbers.of_card(card))
	return v


func test_shows_name_numbers_and_text():
	var v := _shown(_card("앞줄을 할퀸다", [_hit(), _bleed()]))
	assert_eq(v.get_node("%Name").text, "할퀴는 손")
	assert_eq(v.get_node("%Text").text, "앞줄을 할퀸다")
	assert_eq(v.number_texts(), ["100%", "3"])
	assert_eq(v.number_text(), "100%", "첫 숫자 = 가장 큰 일")

func test_numbers_can_change_while_open():
	var card := _card("앞줄을 할퀸다", [_hit()])
	var v := _shown(card)
	card.effects.assign([_hit(150)])
	v.show_numbers(CardNumbers.of_card(card))
	assert_eq(v.number_texts(), ["150%"])

func test_height_follows_the_text():
	var short := _shown(_card("짧다", [_hit()]))
	var long := _shown(_card("가나다라마 ".repeat(8), [_hit()]))
	var text: Label = long.get_node("%Text")
	assert_gt(long.size.y, short.size.y)
	assert_lte(text.position.y + text.size.y, long.size.y)
	assert_gt(text.get_line_count(), 1)

func test_card_without_numbers_closes_the_gap():
	var v := _shown(_card("아무 일도 없다", []))
	var with := _shown(_card("아무 일도 없다", [_hit()]))
	assert_false(v.get_node("%Numbers").visible)
	assert_lt(v.size.y, with.size.y)

func test_never_catches_the_mouse():
	var v := _shown(_card("짧다", [_hit()]))
	var todo: Array[Node] = [v]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		todo.append_array(n.get_children())
		if n is Control:
			assert_eq(n.mouse_filter, Control.MOUSE_FILTER_IGNORE, str(v.get_path_to(n)))

func test_picture_can_be_left_out():
	var v := _shown(_card("앞줄을 할퀸다", [_hit()]))
	var full := v.size.y
	v.with_picture = false
	assert_false(v.get_node("%Picture").visible)
	assert_almost_eq(full - v.size.y, v.get_node("%Picture").size.y, 6.0, "그림 높이만큼 낮아진다")
	assert_lt(v.get_node("%Name").global_position.y - v.global_position.y, 30.0)
	v.with_picture = true
	assert_true(v.get_node("%Picture").visible)
	assert_eq(v.size.y, full)

func test_face_shift_of_the_unit_moves_the_picture():
	# 얼굴이 아래쪽에 있는 적(연기 덩어리 등)도 그림 띠에 얼굴이 보인다
	var im := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	im.fill_rect(Rect2i(16, 8, 32, 56), Color.WHITE)
	var frames := SpriteFrames.new()
	frames.add_animation(&"idle")
	frames.add_frame(&"idle", ImageTexture.create_from_image(im))
	var u := UnitData.new()
	u.battle_frames = frames
	var card := _card("짧다", [_hit()])
	var v := _shown(card)
	v.show_card(card, u, null, CardNumbers.of_card(card))
	var y: float = v.get_node("%Picture/%Pose").position.y
	u.portrait_shift = Vector2i(5, 12)
	v.show_card(card, u, null, CardNumbers.of_card(card))
	assert_eq(v.get_node("%Picture/%Pose").position.y, y - 12 * 3.0)
