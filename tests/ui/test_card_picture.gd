extends GutTest
# 카드의 그림 칸 (CardPicture): 카드 그림 → 주인의 동작 한 장 → 색 바탕 순서로 고르고, 도트 크기 그대로 놓는다

const SCENE := preload("res://Scenes/ui/card_view/card_picture.tscn")

# 64 도트 그림. 칠한 자리 = rect
func _tex(rect: Rect2i, k := 1) -> Texture2D:
	var im := Image.create_empty(64 * k, 64 * k, false, Image.FORMAT_RGBA8)
	im.fill_rect(Rect2i(rect.position * k, rect.size * k), Color.RED)
	return ImageTexture.create_from_image(im)

func _frames(anims: Dictionary) -> SpriteFrames:
	var f := SpriteFrames.new()
	for a in anims:
		f.add_animation(a)
		for t in anims[a]:
			f.add_frame(a, t)
	return f

func _unit(frames: SpriteFrames) -> UnitData:
	var d := UnitData.new()
	d.battle_frames = frames
	return d

func _pose(anim: StringName, frame := 0, top := 4, side := 0, from_bottom := false) -> CardPose:
	var p := CardPose.new()
	p.animation = anim
	p.frame = frame
	p.top = top
	p.side = side
	p.from_bottom = from_bottom
	return p

func _card(category := "attack") -> CardData:
	var c := CardData.new()
	c.id = "c1"
	c.category = category
	return c

# 66×34 도트 그림 칸
func _picture(size_ := Vector2(198, 102)) -> CardPicture:
	var p: CardPicture = add_child_autofree(SCENE.instantiate())
	p.size = size_
	return p

func _pose_rect(p: CardPicture) -> TextureRect:
	return p.get_node("%Pose")


func test_background_follows_the_kind():
	var p := _picture()
	p.show_card(_card("attack"))
	assert_eq(p.colors(), [p.attack_color, p.attack_shade])
	p.show_card(_card("skill"))
	assert_eq(p.colors(), [p.skill_color, p.skill_shade])
	p.show_card(_card("special"))
	assert_eq(p.colors(), [p.special_color, p.special_shade])
	p.show_card(_card("enemy"))
	assert_eq(p.colors(), [p.enemy_color, p.enemy_shade])

func test_pose_sits_by_its_drawn_part_in_dots():
	# 그려진 자리: x 20..40 (가운데 30), y 10..60
	var p := _picture()
	var c := _card()
	c.pose = _pose(&"claws", 0, 4)
	p.show_card(c, _unit(_frames({&"claws": [_tex(Rect2i(20, 10, 20, 50))]})))
	var r := _pose_rect(p)
	assert_eq(r.size, Vector2(192, 192), "도트 하나 = 3px")
	assert_eq(r.position.x, (33 - 30 + 2) * 3.0, "칸 가운데에서 2도트 오른쪽")
	assert_eq(r.position.y, (4 - 10) * 3.0, "머리 끝이 칸 위에서 4도트")

func test_double_size_pictures_keep_the_same_dots():
	var p := _picture()
	var c := _card()
	c.pose = _pose(&"claws")
	p.show_card(c, _unit(_frames({&"claws": [_tex(Rect2i(20, 10, 20, 50), 2)]})))
	assert_eq(_pose_rect(p).size, Vector2(192, 192))
	assert_eq(_pose_rect(p).position, Vector2(15, -18))

func test_low_pose_is_cut_from_above():
	# 누운 그림 (키 47): 34도트 칸이면 아래에 맞추고, 62도트 칸이면 가운데
	var frames := _frames({&"yawn": [_tex(Rect2i(4, 17, 56, 47))]})
	var c := _card("skill")
	c.pose = _pose(&"yawn", 0, 4, 0, true)
	var p := _picture()
	p.show_card(c, _unit(frames))
	assert_eq(_pose_rect(p).position.y, (-13 - 17) * 3.0)
	p = _picture(Vector2(384, 186))
	p.show_card(c, _unit(frames))
	assert_eq(_pose_rect(p).position.y, (8 - 17) * 3.0)

func test_units_own_pose_for_shared_cards_comes_first():
	var a := _tex(Rect2i(0, 0, 10, 10))
	var b := _tex(Rect2i(0, 0, 20, 20))
	var u := _unit(_frames({&"attack": [a, b]}))
	var c := _card()
	c.pose = _pose(&"attack", 0)
	u.card_poses["c1"] = _pose(&"attack", 1)
	var p := _picture()
	p.show_card(c, u)
	assert_eq(_pose_rect(p).texture, b)

func test_battle_pictures_win_when_they_have_that_frame():
	var own := _tex(Rect2i(0, 0, 10, 10))
	var stage := _tex(Rect2i(0, 0, 12, 12))
	var u := _unit(_frames({&"attack": [own, own, own]}))
	var c := _card()
	c.pose = _pose(&"attack", 0)
	var p := _picture()
	p.show_card(c, u, _frames({&"attack": [stage]}))
	assert_eq(_pose_rect(p).texture, stage)
	c.pose = _pose(&"attack", 2)
	p.show_card(c, u, _frames({&"attack": [stage]}))
	assert_eq(_pose_rect(p).texture, own, "그 장이 없으면 유닛의 원래 그림")

func test_without_a_pose_uses_card_animation_then_attack_then_idle():
	var idle := _tex(Rect2i(0, 0, 5, 5))
	var a0 := _tex(Rect2i(0, 0, 6, 6))
	var a1 := _tex(Rect2i(0, 0, 7, 7))
	var punch := _tex(Rect2i(0, 0, 8, 8))
	var u := _unit(_frames({&"idle": [idle], &"attack": [a0, a1], &"punch": [punch]}))
	var p := _picture()
	p.show_card(_card("attack"), u)
	assert_eq(_pose_rect(p).texture, a1, "공격 = 공격 동작의 마지막 장")
	p.show_card(_card("skill"), u)
	assert_eq(_pose_rect(p).texture, idle)
	var c := _card("skill")
	c.animation = &"punch"
	p.show_card(c, u)
	assert_eq(_pose_rect(p).texture, punch)

func test_no_owner_shows_only_the_background():
	var p := _picture()
	p.show_card(_card())
	assert_false(_pose_rect(p).visible)
	assert_false(p.get_node("%Art").visible)

func test_card_art_comes_first():
	var c := _card()
	c.art = "res://Art/ui/ink/icons/atk.png"
	c.pose = _pose(&"idle")
	var p := _picture()
	p.show_card(c, _unit(_frames({&"idle": [_tex(Rect2i(0, 0, 5, 5))]})))
	assert_true(p.get_node("%Art").visible)
	assert_not_null(p.get_node("%Art").texture)
	assert_false(_pose_rect(p).visible)

func test_dimmed_is_dark():
	var p := _picture()
	p.show_card(_card())
	assert_false(p.get_node("%Dim").visible)
	p.dimmed = true
	assert_true(p.get_node("%Dim").visible)
	assert_eq(p.colors(), [p.dimmed_color, p.dimmed_color])

func test_size_change_moves_the_pose():
	var c := _card()
	c.pose = _pose(&"claws")
	var p := _picture()
	p.show_card(c, _unit(_frames({&"claws": [_tex(Rect2i(20, 10, 20, 50))]})))
	p.size = Vector2(288, 144)
	assert_eq(_pose_rect(p).position.x, (48 - 30 + 2) * 3.0)

func test_every_character_card_has_a_picture():
	# 카드마다 고른 동작이 그 캐릭터의 그림에 정말 있는지
	var units := {}
	for id in ["hongyeon/hongyeon", "bram_welburn/bram_welburn"]:
		var u: UnitData = load("res://entities/units/%s.tres" % id)
		for deck in CardPool.deck_ids_of(u):
			units[deck] = u
	var checked := 0
	for card in CardPool.load_all():
		if not units.has(card.deck_id):
			continue
		var u: UnitData = units[card.deck_id]
		for c in [card] + card.upgrades:
			assert_not_null(c.pose, c.loc_name())
			if c.pose:
				assert_true(u.battle_frames.has_animation(c.pose.animation) and c.pose.frame < u.battle_frames.get_frame_count(c.pose.animation), "%s: %s %d" % [c.loc_name(), c.pose.animation, c.pose.frame])
				checked += 1
	assert_gt(checked, 50)

func test_shared_cards_have_a_pose_for_every_member():
	for id in ["hongyeon/hongyeon", "bram_welburn/bram_welburn", "serian/serian", "protagonist/protagonist", "kasper_holt/kasper_holt", "wes_brandt/wes_brandt", "ines_halver/ines_halver"]:
		var u: UnitData = load("res://entities/units/%s.tres" % id)
		for path in ResDir.tres_paths("res://cards/data/common"):
			var c: CardData = load(path)
			var pose: CardPose = u.card_poses.get(c.id)
			assert_not_null(pose, "%s: %s" % [u.loc_name(), c.loc_name()])
			if pose:
				assert_true(u.battle_frames.has_animation(pose.animation) and pose.frame < u.battle_frames.get_frame_count(pose.animation), "%s: %s" % [u.loc_name(), c.loc_name()])

# 적의 카드는 어떤 카드든 그 적이 서 있는 모습과 적의 색으로
func test_fixed_look_ignores_the_card():
	var idle := _tex(Rect2i(20, 10, 20, 50))
	var frames := _frames({&"idle": [idle], &"attack": [_tex(Rect2i(0, 0, 64, 64))]})
	var p := _picture()
	p.fixed_pose = _pose(&"idle", 0, -1)
	p.fixed_category = "enemy"
	p.show_card(_card("attack"), _unit(frames))
	assert_eq(p.colors(), [p.enemy_color, p.enemy_shade])
	assert_eq(_pose_rect(p).texture, idle)
	assert_eq(_pose_rect(p).position.y, (-1 - 10) * 3.0)
