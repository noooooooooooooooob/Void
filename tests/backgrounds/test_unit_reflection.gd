extends GutTest
# 유닛 반사(UnitReflection): 유닛 그림을 발밑에서 뒤집어 젖은 바닥 안에만 그린다 (설계 2026-12-22-wet-floor-reflection-design.md)

const REFLECTION := "res://Scenes/backgrounds/parts/unit_reflection.tscn"
const FLOOR := "res://Scenes/backgrounds/parts/wet_floor.tscn"
const SILHOUETTE := preload("res://Scripts/performances/impact_silhouette.gdshader")


func _tex(c: Color) -> ImageTexture:
	var img := Image.create(4, 8, false, Image.FORMAT_RGBA8)
	img.fill(c)
	return ImageTexture.create_from_image(img)


func _unit() -> AnimatedSprite2D:
	var f := SpriteFrames.new()
	f.add_frame(&"default", _tex(Color.RED))
	f.add_frame(&"default", _tex(Color.BLUE))
	var a := AnimatedSprite2D.new()
	a.sprite_frames = f
	a.offset = Vector2(0, -4)
	return a


func _floor() -> WetFloor:
	var f: WetFloor = load(FLOOR).instantiate()
	f.texture = _tex(Color.RED)
	add_child_autofree(f)
	return f


func _with_reflection(target: Node2D) -> UnitReflection:
	add_child_autofree(target)
	var r: UnitReflection = load(REFLECTION).instantiate()
	target.add_child(r)
	return r


func test_copies_frame_and_flips_at_feet():
	_floor()
	var a := _unit()
	a.flip_h = true
	a.light_mask = 3
	var r := _with_reflection(a)
	a.frame = 1
	r.sync()
	assert_true(r.visible)
	assert_eq(r.texture, a.sprite_frames.get_frame_texture(&"default", 1))
	assert_eq(r.offset, Vector2(0, -4))
	assert_true(r.flip_h)
	assert_eq(r.light_mask, 3)
	# 발밑(원점)은 그대로, 머리는 발밑 아래로
	assert_eq(r.transform * Vector2.ZERO, Vector2.ZERO)
	assert_eq(r.transform * Vector2(3, -8), Vector2(3, 8))
	assert_true(r.show_behind_parent)


func test_floor_values_reach_shader():
	var f := _floor()
	f.wetness = 0.5
	var r := _with_reflection(_unit())
	r.sync()
	var m := r.material as ShaderMaterial
	assert_eq(m.get_shader_parameter(&"mask"), f.texture)
	assert_almost_eq(float(m.get_shader_parameter(&"puddle_strength")), 0.6, 0.001)
	assert_almost_eq(float(m.get_shader_parameter(&"stone_strength")), 0.125, 0.001)


# 배경 반사와 같은 폭으로 번진다: 마스크 픽셀 → 화면에 놓인 크기
func test_blur_matches_the_floor():
	var f := _floor()
	f.set_anchors_preset(Control.PRESET_TOP_LEFT)
	f.size = Vector2(40, 80)  # 마스크 4×8 의 10배
	f.blur = 3.0
	var r := _with_reflection(_unit())
	r.sync()
	assert_almost_eq(float((r.material as ShaderMaterial).get_shader_parameter(&"blur")), 30.0, 0.01)


func test_hidden_without_wet_floor():
	var r := _with_reflection(_unit())
	r.sync()
	assert_false(r.visible)


func test_hidden_after_floor_removed():
	var f := _floor()
	var r := _with_reflection(_unit())
	r.sync()
	assert_true(r.visible)
	f.get_parent().remove_child(f)
	r.sync()
	assert_false(r.visible)
	f.free()


func test_hidden_without_picture():
	_floor()
	var r := _with_reflection(AnimatedSprite2D.new())
	r.sync()
	assert_false(r.visible)


func test_hidden_under_impact():
	_floor()
	var a := _unit()
	var r := _with_reflection(a)
	var m := ShaderMaterial.new()
	m.shader = SILHOUETTE
	a.material = m
	r.sync()
	assert_false(r.visible)
	a.material = null
	r.sync()
	assert_true(r.visible)


func test_unit_token_has_one_behind_shadow():
	var t: Node = load("res://Scenes/ui/battle_screen/unit_token.tscn").instantiate()
	add_child_autofree(t)
	var kids := t.get_node("%Sprite").get_children()
	var rs := kids.filter(func(n): return n is UnitReflection)
	var ss := kids.filter(func(n): return n is GroundShadow)
	assert_eq(rs.size(), 1)
	if rs.size() == 1:
		assert_lt(rs[0].get_index(), ss[0].get_index(), "그림자보다 뒤")


# 젖은 바닥이 없는 배경에서도 핏빛 비의 핏물에는 비친다 (첫 방울이 떨어진 뒤부터)
func test_reflects_in_blood_pool_without_wet_floor():
	var rain: BloodRain = load("res://Scenes/performances/blood_rain.tscn").instantiate()
	add_child_autofree(rain)
	var r := _with_reflection(_unit())
	rain.time = 1.0
	r.sync()
	assert_false(r.visible)
	rain.time = 6.0
	r.sync()
	assert_true(r.visible)
	var m := r.material as ShaderMaterial
	assert_eq(m.get_shader_parameter(&"blood_shape"), rain.shape_texture())
	assert_almost_eq(float(m.get_shader_parameter(&"blood_strength")), rain.unit_reflection, 0.001)


# 핏빛 비가 없으면 핏물 반사는 꺼진다
func test_no_blood_reflection_on_plain_wet_floor():
	_floor()
	var r := _with_reflection(_unit())
	r.sync()
	assert_eq(float((r.material as ShaderMaterial).get_shader_parameter(&"blood_strength")), 0.0)
