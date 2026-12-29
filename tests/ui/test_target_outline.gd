extends GutTest
# 조준 아웃라인 부품과 유닛 박스의 어둡기 (2026-12-29 aim-focus)

const TOKEN := preload("res://Scenes/ui/battle_screen/unit_token.tscn")

func _token(path: String) -> UnitToken:
	var t: UnitToken = TOKEN.instantiate()
	add_child_autofree(t)
	t.set_unit(BattleUnit.new(load(path), BattleTypes.Side.ALLY, Vector2i.ZERO) if path else BattleUnit.new(UnitData.new(), BattleTypes.Side.ALLY, Vector2i.ZERO))
	return t

func _outline(t: UnitToken) -> TargetOutline:
	return t.get_node("Sprite/Outline")

func test_hidden_until_color_given():
	var t := _token("res://entities/units/hongyeon/hongyeon.tres")
	assert_false(_outline(t).visible)
	t.set_outline(Color.RED)
	assert_true(_outline(t).visible)
	assert_eq(_outline(t).color, Color.RED)
	t.set_outline(Color.TRANSPARENT)
	assert_false(_outline(t).visible)

func test_same_screen_width_for_any_sprite_scale():
	for path in ["res://entities/units/hongyeon/hongyeon.tres", "res://entities/units/enemies/mountain_shrine/vengeful_miko/vengeful_miko.tres"]:
		var t := _token(path)
		var o := _outline(t)
		assert_almost_eq(o.offset_px() * absf(t.sprite().get_global_transform().get_scale().x), 3.0, 0.01, path)

func test_unit_without_art_shows_no_outline():
	var t := _token("")
	t.set_outline(Color.RED)
	t.dim = 0.2
	assert_false(t.sprite().is_visible_in_tree())
	assert_true(_outline(t).copies().is_empty())

func test_four_copies_follow_current_frame():
	var t := _token("res://entities/units/hongyeon/hongyeon.tres")
	t.set_outline(Color.RED)
	assert_eq(_outline(t).copies().size(), 4)

func test_dim_does_not_touch_modulate():
	var t := _token("res://entities/units/hongyeon/hongyeon.tres")
	t.sprite().modulate = Color(3, 3, 3)
	t.dim = 0.2
	assert_eq(t.sprite().modulate, Color(3, 3, 3))
	assert_eq(t.modulate.a, 1.0)
	assert_almost_eq(t.sprite().self_modulate.r, 0.8, 0.001)
	t.dim = 0.0
	assert_eq(t.sprite().self_modulate, Color.WHITE)
