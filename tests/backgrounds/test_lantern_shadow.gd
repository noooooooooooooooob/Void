extends GutTest
# 석등 유닛 그림자 (LanternShadow, 설계 2026-12-24-lantern-shadow-design.md)

const SHADOW := "res://Scenes/backgrounds/parts/lantern_shadow.tscn"
const LAMP := "res://Scenes/backgrounds/parts/lantern_light.tscn"
const MOOD := "res://Scenes/backgrounds/parts/battle_mood.tscn"

var mood: BattleMood
var lamps: Array[MoodLight] = []
var unit: Sprite2D


## 밤 22시, 석등 둘(발밑 y 600, x 100·1800), 유닛 (700, 700)
func before_each():
	var root := Node2D.new()
	add_child_autofree(root)
	mood = load(MOOD).instantiate()
	mood.time_flows = false
	root.add_child(mood)
	mood.time_of_day = 22.0
	lamps.clear()
	for x in [100.0, 1800.0]:
		var l: MoodLight = load(LAMP).instantiate()
		l.position = Vector2(x, 435)
		l.floor_offset = Vector2(0, 165)
		l.unit_shadow = 0.5
		l.unit_shadow_range = 1300.0
		root.add_child(l)
		lamps.append(l)
	unit = Sprite2D.new()
	unit.texture = ImageTexture.create_from_image(Image.create(4, 8, false, Image.FORMAT_RGBA8))
	unit.position = Vector2(700, 700)
	root.add_child(unit)


func _shadow(index: int) -> LanternShadow:
	var s: LanternShadow = load(SHADOW).instantiate()
	s.lamp_index = index
	unit.add_child(s)
	s.update()
	return s


func _alpha(s: LanternShadow) -> float:
	return s.get_instance_shader_parameter(&"shadow_color").a if s.visible else 0.0


# 그림자 끝은 석등 반대쪽이고 화면 아래로 눕는다
func test_points_away_from_each_lamp():
	var left := _shadow(0)
	var right := _shadow(1)
	assert_gt((left.transform * Vector2(0, -100)).x, 0.0, "왼쪽 석등 → 오른쪽으로")
	assert_lt((right.transform * Vector2(0, -100)).x, 0.0, "오른쪽 석등 → 왼쪽으로")
	assert_gt((left.transform * Vector2(0, -100)).y, 0.0)


func test_nearer_lamp_is_darker():
	assert_gt(_alpha(_shadow(0)), _alpha(_shadow(1)))


func test_gone_by_day_and_out_of_range():
	var s := _shadow(0)
	assert_true(s.visible)
	mood.time_of_day = 12.0
	s.update()
	assert_false(s.visible, "낮")
	mood.time_of_day = 22.0
	lamps[0].unit_shadow_range = 300.0
	s.update()
	assert_false(s.visible, "멀다")


# 부품 기본값은 0: 켜지 않은 배경과 석등이 없는 배경에는 안 생긴다
func test_off_by_default():
	var plain: MoodLight = load(LAMP).instantiate()
	assert_eq(plain.unit_shadow, 0.0)
	plain.free()
	for l in lamps:
		l.unit_shadow = 0.0
	assert_false(_shadow(0).visible)
	assert_false(_shadow(1).visible)


func test_more_shadows_than_lamps():
	assert_false(_shadow(2).visible)


# 석등과 같은 높이나 뒤에 서도 그림자가 납작하게 사라지거나 뒤집히지 않는다
func test_never_flat_when_level_with_lamp():
	for y in [600.0, 560.0]:
		unit.position.y = y
		assert_gt((_shadow(0).transform * Vector2(0, -100)).y, 5.0)


func test_standing_on_the_lamp_foot():
	unit.position = Vector2(100, 600)
	assert_true(_shadow(0).transform.is_finite())


func test_flicker_changes_only_darkness():
	var s := _shadow(0)
	var before := s.transform
	var a := _alpha(s)
	lamps[0].glow = 0.8
	s.update()
	assert_almost_eq(_alpha(s), a * 0.8, 0.001)
	assert_eq(s.transform, before)


func test_unit_token_has_one_per_lamp():
	var t: Node = load("res://Scenes/ui/battle_screen/unit_token.tscn").instantiate()
	add_child_autofree(t)
	var found := t.get_node("%Sprite").get_children().filter(func(n): return n is LanternShadow)
	assert_eq(found.map(func(n): return n.lamp_index), [0, 1])


func test_shrine_lanterns_cast_them():
	var bg: Node = load("res://Scenes/backgrounds/mountain_shrine.tscn").instantiate()
	add_child_autofree(bg)
	for n in ["LanternLightLeft", "LanternLightRight"]:
		assert_gt(bg.get_node("Terrace/" + n).unit_shadow, 0.0, n)
