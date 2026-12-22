extends GutTest
# 젖은 바닥(WetFloor): 웅덩이는 늘, 돌바닥은 젖음만큼 배경을 비춘다 (설계 2026-12-22-wet-floor-reflection-design.md)

const SCENE := "res://Scenes/backgrounds/parts/wet_floor.tscn"
const SHRINE := "res://Scenes/backgrounds/mountain_shrine.tscn"
const MASK := "res://Art/backgrounds/battle/mountain_shrine/mountain_shrine_4_terrace_wet.png"


func test_mask_matches_terrace():
	var img := (load(MASK) as Texture2D).get_image()
	assert_eq(img.get_size(), Vector2i(640, 360))
	var axes := {Vector2i(120, 211): 185, Vector2i(600, 275): 214, Vector2i(150, 322): 205}
	for p in axes:
		var c := img.get_pixelv(p)
		assert_eq(c.r8, 255, str(p))
		assert_eq(c.b8, axes[p], str(p))
	var above := 0
	var both := 0
	for y in 360:
		for x in 640:
			var c := img.get_pixel(x, y)
			if y < 195 and (c.r8 > 0 or c.g8 > 0):
				above += 1
			if c.r8 > 0 and c.g8 > 0:
				both += 1
	assert_eq(above, 0, "난간 위는 안 비침")
	assert_eq(both, 0, "웅덩이와 돌은 안 겹침")


func test_cover_rect():
	assert_eq(WetFloor.cover_rect(Vector2(1920, 1080), Vector2(640, 360)), Rect2(0, 0, 1920, 1080))
	# 16:10 화면: 세로에 맞추고 가로는 가운데 맞춤으로 잘림
	var r := WetFloor.cover_rect(Vector2(1920, 1200), Vector2(640, 360))
	assert_almost_eq(r.size.y, 1200.0, 0.01)
	assert_almost_eq(r.size.x, 1200.0 * 16.0 / 9.0, 0.01)
	assert_almost_eq(r.get_center().x, 960.0, 0.01)


func test_mask_rect_follows_parent_zoom():
	var root := Control.new()
	add_child_autofree(root)
	var f: WetFloor = load(SCENE).instantiate()
	root.add_child(f)
	f.texture = load(MASK)
	f.set_anchors_preset(Control.PRESET_TOP_LEFT)
	f.size = Vector2(1920, 1080)
	root.scale = Vector2(2, 2)
	root.position = Vector2(10, 20)
	assert_almost_eq(f.mask_rect().position, Vector2(10, 20), Vector2(0.01, 0.01))
	assert_almost_eq(f.mask_rect().size, Vector2(3840, 2160), Vector2(0.01, 0.01))


func test_dry_by_default_and_values_reach_shader():
	var f: WetFloor = load(SCENE).instantiate()
	add_child_autofree(f)
	assert_eq(f.wetness, 0.0)
	assert_true(f.is_in_group(WetFloor.GROUP))
	var m := f.material as ShaderMaterial
	assert_almost_eq(float(m.get_shader_parameter(&"puddle_strength")), 0.8, 0.001)
	assert_almost_eq(float(m.get_shader_parameter(&"stone_strength")), 0.0, 0.001, "마르면 돌은 안 비침")
	assert_almost_eq(float(m.get_shader_parameter(&"blur")), 0.0, 0.001, "기본은 또렷하게")
	f.blur = 2.5
	assert_almost_eq(float(m.get_shader_parameter(&"blur")), 2.5, 0.001)
	f.wetness = 0.5
	assert_almost_eq(float(m.get_shader_parameter(&"stone_strength")), 0.09, 0.001)
	assert_almost_eq(float(m.get_shader_parameter(&"stone_darken")), 0.09, 0.001)


# 밤에만 밝은 빛을 누른다. 낮에는 하늘이 그대로 비쳐야 한다
func test_glare_cut_only_at_night():
	var bg: Node = load(SHRINE).instantiate()
	add_child_autofree(bg)
	var f := bg.get_node("WetFloor") as WetFloor
	var mood := bg.get_node("BattleMood") as BattleMood
	var m := f.material as ShaderMaterial
	assert_almost_eq(f.glare_cut, 0.88, 0.001, "많이 약하게 (사용자 결정)")
	assert_almost_eq(f.glare_from, 0.15, 0.001)
	for pair in [[12.0, 0.0], [17.0, 0.0], [18.5, 0.44], [22.0, 0.88], [2.0, 0.88], [7.0, 0.0]]:
		mood.time_of_day = pair[0]
		f._process(0.0)
		assert_almost_eq(float(m.get_shader_parameter(&"glare_cut")), pair[1], 0.001, "%.1f시" % pair[0])


# 바닥 안개는 16:9 보다 옆으로 넓은 화면(21:9 까지)에서도 끊기지 않는다
func test_ground_fog_covers_wide_screens():
	var bg: Node = load(SHRINE).instantiate()
	add_child_autofree(bg)
	var fog := bg.get_node("GroundFog") as Sprite2D
	var area := fog.transform * fog.get_rect()
	assert_almost_eq(area.position.x, 0.0, 0.01)
	assert_gt(area.end.x, 1080.0 * 64.0 / 27.0)


# 테라스 바로 다음에 그려야 격자·안개가 반사에 안 섞인다
func test_mountain_shrine_has_wet_floor_after_terrace():
	var bg: Node = load(SHRINE).instantiate()
	add_child_autofree(bg)
	var f := bg.get_node_or_null("WetFloor") as WetFloor
	assert_not_null(f)
	if f == null:
		return
	assert_eq(f.get_index(), bg.get_node("Terrace").get_index() + 1)
	assert_eq(f.texture, load(MASK))
	assert_almost_eq(f.wetness, 0.35, 0.001, "평소에도 돌바닥이 살짝 비침 (사용자 결정)")
	assert_almost_eq(f.blur, 3.0, 0.001, "물에 번진 것처럼 조금 흐리게 (사용자 결정)")
	assert_almost_eq(f.puddle_strength, 0.8, 0.001, "세기는 그대로 (사용자 결정)")
	assert_eq((f.material as ShaderMaterial).get_shader_parameter(&"mask"), load(MASK))
