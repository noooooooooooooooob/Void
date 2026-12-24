extends GutTest
# 산 신사의 흔들리는 천(ClothSway)과 배경 물체의 바닥 그림자(PropShadow) (설계 2026-12-23-cloth-and-prop-shadow-design.md)

const ART := "res://Art/backgrounds/battle/mountain_shrine/mountain_shrine_4_terrace"

const CLOTHS := ["FlagLeft", "FlagMiddle", "FlagRight", "ToriiCloth", "TreeRopes", "ToriiTassels"]

var bg: Control
var mood: BattleMood
var shadow: PropShadow


func before_each():
	bg = load("res://Scenes/backgrounds/mountain_shrine.tscn").instantiate()
	add_child_autofree(bg)
	mood = bg.get_node("BattleMood")
	mood.time_flows = false
	shadow = bg.get_node("Terrace/PropShadow")


func _cloth(n: String) -> ClothSway:
	return bg.get_node("Terrace/" + n)


func _param(n: CanvasItem, key: StringName):
	return (n.material as ShaderMaterial).get_shader_parameter(key)


func _image(suffix: String) -> Image:
	return (load(ART + suffix + ".png") as Texture2D).get_image()


func test_big_flags_flutter_small_cloths_drift():
	assert_eq(_cloth("FlagLeft").style, ClothSway.Style.FLUTTER, "사용자 결정: 방식 3")
	assert_eq(_cloth("FlagRight").style, ClothSway.Style.FLUTTER)
	assert_eq(_cloth("FlagMiddle").style, ClothSway.Style.DRIFT, "사용자 결정: 방식 1")
	assert_eq(_cloth("ToriiCloth").style, ClothSway.Style.DRIFT)


func test_cloth_values_reach_shader():
	var c := _cloth("FlagLeft")
	c.amount = 0.5
	c.speed = 3.0
	c.phase = 1.0
	assert_eq(_param(c, &"count"), 1)
	assert_eq(_param(c, &"motions")[0], Vector4(ClothSway.Style.FLUTTER, 0.5, 3.0, 1.0))
	assert_gt(_param(c, &"fold"), 0.0)
	c.amount = 0.0
	assert_eq(_param(c, &"fold"), 0.0, "안 흔들리면 명암도 멈춤")
	assert_ne(_param(_cloth("FlagRight"), &"motions")[0], _param(c, &"motions")[0], "재질을 나눠 쓰지 않는다")


# 천 그림 + 천을 뗀 앞마당 = 원래 그림. 천은 노드들의 칸 안에만 있다
func test_cut_pictures_add_up_to_original():
	var whole := _image("")
	var base := _image("_no_cloth")
	var only := _image("_cloth")
	var rects: Array[Rect2i] = []
	for n in CLOTHS:
		rects.append_array(_cloth(n).cloth_rects)
	var wrong := 0
	var outside := 0
	for y in whole.get_height():
		for x in whole.get_width():
			var c := only.get_pixel(x, y)
			if c.a > 0.0:
				if not rects.any(func(r): return r.has_point(Vector2i(x, y))):
					outside += 1
			else:
				c = base.get_pixel(x, y)
			var w := whole.get_pixel(x, y)
			if c.a != w.a or (w.a > 0.0 and not c.is_equal_approx(w)):
				wrong += 1
	assert_eq(wrong, 0)
	assert_eq(outside, 0)


func test_cloth_follows_depth_fog():
	mood.depth_fog = 0.4
	var c := _cloth("FlagLeft")
	c._process(0.0)
	assert_almost_eq(_param(c, &"haze_amount"), 0.4 * c.distance, 0.001)
	assert_lt(_cloth("TreeRopes").distance, c.distance, "나무는 깃발보다 가깝다")


func test_shadow_uses_unit_shadow_rules():
	mood.time_of_day = 12.0
	shadow.update()
	assert_true(_param(shadow, &"has_sun"))
	assert_almost_eq(_param(shadow, &"shadow_length"), lerpf(mood.shadow_no_sun_length, mood.shadow_length, mood.sky_factor()) * 2.6, 0.001, "사용자 결정 2.6배")
	assert_almost_eq(_param(shadow, &"shadow_color").a, mood.current_shadow_color().a, 0.001)
	shadow.amount = 0.5
	shadow.update()
	assert_almost_eq(_param(shadow, &"shadow_color").a, mood.current_shadow_color().a * 0.5, 0.001)
	mood.set_gloom(1.0, Color.GRAY)
	shadow.amount = 1.0
	shadow.update()
	assert_lt(_param(shadow, &"shadow_color").a, mood.shadow_color.a, "비로 흐리면 옅게")


# 울타리도 바닥에 그림자를 드리운다 (사용자 요청). 살 사이 빈틈은 비어 있다
func test_fence_casts_a_shadow():
	var c := _image("_casters")
	var yellow := Color(1, 1, 0)
	assert_eq(c.get_pixel(190, 170), yellow, "기둥")
	assert_eq(c.get_pixel(160, 171), yellow, "가로대")
	assert_eq(c.get_pixel(384, 150), yellow, "난간 깃대")
	assert_eq(c.get_pixel(160, 181), Color.BLACK, "살 사이 빈틈")
	assert_eq(c.get_pixel(190, 192), Color.WHITE, "바닥")
	shadow.update()
	assert_eq(_param(shadow, &"fence_foot"), shadow.fence_foot)


# 석등 몸통에도 나무·토리이 그늘이 걸린다 (바닥만 어두우면 석등이 떠 보인다)
func test_lanterns_take_the_shade():
	shadow.update()
	assert_eq(_param(shadow, &"lantern_shade"), 1.0, "사용자 결정: 바닥과 같은 진하기")
	shadow.lantern_shade = 0.4
	shadow.update()
	assert_almost_eq(_param(shadow, &"lantern_shade"), 0.4, 0.001)


func test_shadow_cloths_move_with_the_flags():
	shadow.update()
	assert_eq(_param(shadow, &"cloth_count"), 3 + 11 + 5, "난간 깃발은 울타리 모양에 들어 있어 천 목록에는 없음")
	assert_eq(_param(shadow, &"cloth_motions")[0], _cloth("FlagLeft").motions()[0])
	assert_lte(3 + 11 + 5, PropShadow.MAX_CLOTHS)
	_cloth("TreeRopes").visible = false
	shadow.update()
	assert_eq(_param(shadow, &"cloth_count"), 3 + 5)


func test_screen_to_art_with_cropped_picture():
	var holder := Control.new()
	holder.size = Vector2(2592, 1080)
	add_child_autofree(holder)
	bg.reparent(holder, false)
	await wait_process_frames(2)
	assert_almost_eq(shadow.to_art(Vector2(1296, 540)), Vector2(320, 180), Vector2.ONE * 0.01)
	assert_almost_eq(shadow.to_art(Vector2(0, 540)), Vector2(0, 180), Vector2.ONE * 0.01)


func test_parts_ignore_mouse_and_light():
	assert_eq(shadow.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(shadow.light_mask, 0)
	assert_eq(_cloth("FlagLeft").mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(_cloth("FlagLeft").light_mask, bg.get_node("Terrace").light_mask, "석등 빛은 앞마당처럼 받는다")


func test_tree_ropes_drift_each_on_its_own_beat():
	var c := _cloth("TreeRopes")
	assert_eq(c.style, ClothSway.Style.DRIFT)
	assert_eq(_param(c, &"count"), 11)
	assert_ne(_param(c, &"motions")[0].w, _param(c, &"motions")[1].w)


# 사용자 결정: 바람은 화면 오른쪽 → 왼쪽 (단풍잎·비·구름 그림자와 같게), 세게
func test_wind_leans_every_cloth_left():
	for n in CLOTHS:
		var c := _cloth(n)
		assert_lt(c.wind, 0.0, n)
		assert_almost_eq(_param(c, &"winds")[0], c.wind, 0.001, n)
		var height: int = c.cloth_rects[0].size.y
		var sum := 0.0
		for step in 400:
			sum += _offset(c, height - 1, height, step * 0.1)
		assert_gt(sum / 400.0, 0.5, n + " 끝이 평균적으로 왼쪽에 있다 (읽는 자리가 오른쪽)")


func test_shadow_leans_with_the_cloth():
	shadow.update()
	assert_almost_eq(_param(shadow, &"cloth_winds")[0], _cloth("FlagLeft").wind, 0.001)
	assert_almost_eq(_param(shadow, &"cloth_winds")[3], _cloth("TreeRopes").wind, 0.001)


# 흔들려 나간 천이 셰이더가 살피는 여유(MAX_REACH) 밖으로 나가면 끝이 잘린다
func test_cloth_stays_inside_drawn_margin():
	for n in CLOTHS:
		var c := _cloth(n)
		var height: int = c.cloth_rects[0].size.y
		var far := 0.0
		for step in 2000:
			far = maxf(far, absf(_offset(c, height - 1, height, step * 0.05)))
		assert_lt(far, ClothSway.MAX_REACH, n)


# 이웃한 줄·칸이 1픽셀 넘게 어긋나면 천이 찢어진 것처럼 보인다 (예전에 그래서 뺐음).
# 셰이더 식(cloth_sway.gdshaderinc)과 같은 계산으로 본다
func test_neighbour_rows_never_tear():
	for n in CLOTHS:
		var c := _cloth(n)
		var worst := 0.0
		for step in 200 * c.cloth_rects.size():
			var t := step * 0.05
			var height: int = c.cloth_rects[step % c.cloth_rects.size()].size.y
			var before := 0.0
			for y in height:
				var o := _offset(c, y, height, t)
				if y > 0:
					worst = maxf(worst, absf(o - before))
				before = o
		assert_lte(worst, 1.0, n)


func _offset(c: ClothSway, y: int, height: int, t: float) -> float:
	var down := y / float(height)
	var gust := 0.65 + 0.35 * sin(t * c.speed * 0.3 + c.phase)
	var lean := -c.wind * gust * down
	if c.style == ClothSway.Style.DRIFT:
		return sin(down * 3.0 + t * c.speed + c.phase) * c.amount * smoothstep(0.0, 0.2, down) + lean
	var a := y * 0.16 - t * c.speed + c.phase
	return (sin(a) + 0.5 * sin(a * 0.53 + 1.3)) * c.amount * gust * down + lean
