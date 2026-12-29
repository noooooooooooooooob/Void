extends GutTest
# 얼굴 칸: 전투 그림(idle 첫 장)의 머리를 저절로 찾아 도트 크기 그대로 보인다

const SCENE := "res://Scenes/ui/unit_portrait/unit_portrait.tscn"

func _portrait(size_: Vector2) -> UnitPortrait:
	var p: UnitPortrait = load(SCENE).instantiate()
	add_child_autofree(p)
	p.size = size_
	return p

# 캔버스 가운데에서 벗어난 자리에 머리(20×20)와 몸통이 있는 그림
func _data(canvas: int) -> UnitData:
	var k := canvas / 64
	var im := Image.create_empty(canvas, canvas, false, Image.FORMAT_RGBA8)
	im.fill_rect(Rect2i(30 * k, 10 * k, 20 * k, 20 * k), Color.RED)
	im.fill_rect(Rect2i(10 * k, 30 * k, 44 * k, 34 * k), Color.BLUE)
	var f := SpriteFrames.new()
	f.add_animation("idle")
	f.add_frame("idle", ImageTexture.create_from_image(im))
	var d := UnitData.new()
	d.battle_frames = f
	return d

func test_finds_the_head_and_keeps_dot_size():
	for canvas in [64, 128]:
		var p := _portrait(Vector2(90, 78))
		p.set_unit(_data(canvas), true)
		var face: TextureRect = p.get_node("%Face")
		assert_eq(face.size, Vector2(192, 192), "64 도트 × 3 (%d)" % canvas)
		# 머리 가운데(40)가 칸 가운데, 머리 끝(10)은 칸 위에서 한 도트 아래
		assert_almost_eq(face.position.x + 40 * 3, 45.0, 1.6)
		assert_eq(face.position.y + 10 * 3, 3.0)

func test_shift_moves_the_picture_by_dots():
	var d := _data(64)
	var p := _portrait(Vector2(90, 78))
	p.set_unit(d, true)
	var before: Vector2 = p.get_node("%Face").position
	d.portrait_shift = Vector2i(4, -2)
	p.set_unit(d, true)
	assert_eq(p.get_node("%Face").position - before, Vector2(-12, 6))

func test_side_color_and_frame():
	var p := _portrait(Vector2(90, 78))
	p.set_unit(_data(64), true)
	assert_eq(p.get_node("%Back").color, UiInk.ALLY_BACK)
	p.set_unit(_data(64), false)
	assert_eq(p.get_node("%Back").color, UiInk.ENEMY_BACK)
	p.frame_color = UiInk.LAMP
	assert_eq(p.get_node("%Frame").color, UiInk.LAMP)

func test_unit_without_pictures_is_just_the_back():
	var p := _portrait(Vector2(90, 78))
	p.set_unit(UnitData.new(), true)
	assert_null(p.get_node("%Face").texture)

func test_real_units_show_something_opaque_in_the_middle():
	for path in ["hongyeon/hongyeon", "serian/serian", "protagonist/protagonist", "enemies/void_mirror/void_hound/void_hound"]:
		var d: UnitData = load("res://entities/units/%s.tres" % path)
		var p := _portrait(Vector2(90, 78))
		p.set_unit(d, true)
		var face: TextureRect = p.get_node("%Face")
		var im := face.texture.get_image()
		if im.is_compressed():
			im.decompress()
		var at := (Vector2(45, 45) - face.position) / face.size * Vector2(im.get_size())
		assert_gt(im.get_pixelv(Vector2i(at)).a, 0.5, path)
