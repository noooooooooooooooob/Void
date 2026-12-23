extends GutTest
# 무드 부품: 빛나는 물품(MoodLight)·해/달(SkyBody)·빛줄기(MoodRays)·안개가 자기 값대로 그려지는지.

const LANTERN := "res://Scenes/backgrounds/parts/lantern_light.tscn"

func test_mood_light_values():
	var l = load(LANTERN).instantiate()
	add_child_autofree(l)
	assert_true(l is MoodLight)
	assert_true(l.is_in_group("mood_light"))
	l.light_color = Color(0.2, 0.4, 1.0)
	l.brightness = 2.0
	l.mood_brightness_scale = 0.5
	l.halo_strength = 1.0
	l.mood_halo_scale = 2.0
	l.halo_size = 1.2
	assert_eq(l.color, Color(0.2, 0.4, 1.0))
	assert_almost_eq(l.energy, 1.0, 0.001)
	var h := l.get_node("Halo") as Sprite2D
	assert_eq(h.modulate, Color(0.4, 0.8, 2.0, 1.0))
	assert_eq(h.scale, Vector2(1.2, 1.2))
	assert_true(l.enabled)
	l.mood_brightness_scale = 0.0
	assert_false(l.enabled)

func test_mood_light_defaults_match_old_look():
	var l = load(LANTERN).instantiate()
	add_child_autofree(l)
	assert_almost_eq(l.energy, 2.2, 0.001)
	assert_almost_eq(l.texture_scale, 6.0, 0.001)
	assert_eq(l.color, Color(1, 0.62, 0.3))
	assert_eq((l.get_node("Halo") as Sprite2D).scale, Vector2(0.7, 0.7))

# 바닥 빛: 물품 밝기를 따라가고, 세기 0 이면 꺼진다 (기본은 없음)
func test_mood_light_floor():
	var l = load(LANTERN).instantiate()
	add_child_autofree(l)
	var ground := l.get_node("FloorLight") as PointLight2D
	assert_false(ground.enabled, "기본은 바닥 빛 없음")
	l.floor_strength = 1.5
	l.brightness = 2.0
	l.mood_brightness_scale = 0.5
	l.floor_offset = Vector2(3, 100)
	l.floor_size = Vector2(4, 2)
	assert_true(ground.enabled)
	assert_almost_eq(ground.energy, 1.5, 0.001)
	assert_eq(ground.position, Vector2(3, 100))
	assert_eq(ground.scale, Vector2(4, 2))
	assert_eq(ground.color, l.light_color)
	l.mood_brightness_scale = 0.0
	assert_false(ground.enabled, "물품이 꺼지면 바닥 빛도 꺼진다")

# 일렁임: 폭 안에서 천천히. 0 이면 그대로, 물품마다 박자가 다르다
func test_mood_light_flicker():
	assert_eq(MoodLight.flicker_scale(5.0, 144.0, 0.0), 1.0)
	var last := MoodLight.flicker_scale(0.0, 144.0, 0.12)
	var low := last
	var high := last
	var apart := 0.0
	for i in range(1, 3600):
		var now := MoodLight.flicker_scale(i / 60.0, 144.0, 0.12)
		if absf(now - last) > 0.035:
			fail_test("%.2f초에 번쩍인다" % (i / 60.0))
			return
		last = now
		low = minf(low, now)
		high = maxf(high, now)
		apart = maxf(apart, absf(now - MoodLight.flicker_scale(i / 60.0, 1800.0, 0.12)))
	assert_between(low, 0.8, 0.97)
	assert_between(high, 1.03, 1.2)
	assert_gt(apart, 0.03, "양쪽 석등이 같이 움직이지 않는다")

func test_mood_light_flicker_reaches_all_three():
	var l = load(LANTERN).instantiate()
	add_child_autofree(l)
	l.floor_strength = 1.0
	l.flicker = 0.3
	l._time = 7.3
	l._apply()
	var k := MoodLight.flicker_scale(7.3, l.position.x, 0.3)
	assert_almost_eq(l.energy, l.brightness * k, 0.001)
	assert_almost_eq((l.get_node("FloorLight") as PointLight2D).energy, l.brightness * k, 0.001)
	assert_almost_eq((l.get_node("Halo") as Sprite2D).modulate.r, l.light_color.r * l.halo_strength * k, 0.001)

func test_mood_light_saves_the_same_brightness():
	var l = load(LANTERN).instantiate()
	add_child_autofree(l)
	l.flicker = 0.3
	l._time = 0.0
	l._apply()
	var first: float = l.energy
	l._time = 7.3
	l._apply()
	assert_ne(l.energy, first)
	l.notification(Node.NOTIFICATION_EDITOR_PRE_SAVE)
	assert_almost_eq(l.energy, first, 0.0001)

func test_mountain_shrine_lanterns():
	var bg = load("res://Scenes/backgrounds/mountain_shrine.tscn").instantiate()
	add_child_autofree(bg)
	for n in ["LanternLightLeft", "LanternLightRight"]:
		var l := bg.get_node("Terrace/" + n) as MoodLight
		assert_almost_eq(l.floor_strength, 1.6, 0.001, "사용자 결정: 은은하게")
		assert_almost_eq(l.flicker, 0.12, 0.001, "사용자 결정: 살짝")

const SUN := "res://Scenes/backgrounds/parts/sun.tscn"
const MOON := "res://Scenes/backgrounds/parts/moon.tscn"

func test_sky_body_parts():
	for p in [SUN, MOON]:
		var s = load(p).instantiate()
		add_child_autofree(s)
		assert_true(s is SkyBody)
		assert_true(s.is_in_group("mood_sky_body"))
		assert_eq((s.get_node("Disc") as CanvasItem).light_mask, 0)
		assert_eq((s.get_node("Glow") as CanvasItem).light_mask, 0)

func test_sky_body_size_and_color():
	var s = load(SUN).instantiate()
	add_child_autofree(s)
	s.body_size = 200.0
	s.body_color = Color(1, 0, 0)
	var d := s.get_node("Disc") as Sprite2D
	assert_almost_eq(d.texture.get_width() * d.scale.x, 200.0, 0.5)
	assert_eq(d.modulate, Color(1, 0, 0))

func test_sun_and_moon_defaults_differ():
	var sun = load(SUN).instantiate()
	var moon = load(MOON).instantiate()
	add_child_autofree(sun)
	add_child_autofree(moon)
	assert_gt(sun.body_color.r, sun.body_color.b)    # 해는 따뜻한 색
	assert_gt(moon.body_color.b, moon.body_color.r)  # 달은 차가운 색

func test_sky_body_emits_moved():
	var s = load(SUN).instantiate()
	add_child_autofree(s)
	watch_signals(s)
	s.position = Vector2(100, 50)
	await wait_physics_frames(1)
	assert_signal_emitted(s, "moved")
	s.visible = false
	assert_signal_emit_count(s, "moved", 2)

const RAYS := "res://Scenes/backgrounds/parts/light_rays.tscn"

func _beams(r: Node) -> Array:
	return r.get_children().filter(func(c): return c is Polygon2D)

func _near_mid(b: Polygon2D) -> Vector2:
	return b.to_global((b.polygon[0] + b.polygon[1]) / 2)

func _far_mid(b: Polygon2D) -> Vector2:
	return b.to_global((b.polygon[3] + b.polygon[4]) / 2)

# 빛줄기는 해·달에서 나오지 않는다 (2026-12-01): 화면 위 바깥(SKY_TOP_Y)에서 시작해 닿는 곳까지
func test_beams_start_above_screen_and_land_at_position():
	var r = load(RAYS).instantiate()
	add_child_autofree(r)
	r.sway_px = 0.0
	r.pivot_height = 0.0
	assert_true(r is MoodRays)
	assert_true(r.is_in_group("mood_rays"))
	r.source = Vector2(1700, 100)
	r.has_source = true
	for b in _beams(r):
		var poly: PackedVector2Array = b.polygon
		assert_eq(poly.size(), 6)
		assert_almost_eq(_near_mid(b).y, MoodRays.SKY_TOP_Y, 0.5)
		assert_almost_eq(_far_mid(b).distance_to(b.global_position), 0.0, 0.5)
		assert_almost_eq(poly[0].distance_to(poly[1]), r.width_near, 0.5)
		assert_almost_eq(poly[3].distance_to(poly[4]), r.width_far, 0.5)
		# 레퍼런스: 위는 거의 안 보이고 땅 가까이(PEAK_AT)가 가장 밝고 닿는 곳에서 사라짐
		var a: Array = Array(b.vertex_colors).map(func(c): return c.a)
		assert_almost_eq(a[0], r.beam_alpha * MoodRays.TOP_FADE, 0.001)
		assert_almost_eq(a[1], r.beam_alpha * MoodRays.TOP_FADE, 0.001)
		assert_almost_eq(a[2], r.beam_alpha, 0.001)
		assert_almost_eq(a[5], r.beam_alpha, 0.001)
		assert_almost_eq(a[3], 0.0, 0.001)
		assert_almost_eq(a[4], 0.0, 0.001)
		# 가장 밝은 곳은 땅 쪽 (닿는 곳에서 빔 길이의 1 - PEAK_AT)
		var mid: Vector2 = b.to_global((poly[2] + poly[5]) / 2)
		var beam_len := _near_mid(b).distance_to(b.global_position)
		assert_almost_eq(mid.distance_to(b.global_position), beam_len * (1.0 - MoodRays.PEAK_AT), 0.5)

# 빔이 모두 나란하고, 해·달 쪽(오른쪽 위)에서 온다
func test_beams_parallel_from_sun_side():
	var r = load(RAYS).instantiate()
	add_child_autofree(r)
	r.source = Vector2(1700, 100)
	r.has_source = true
	var dirs := []
	for b in _beams(r):
		dirs.append((_far_mid(b) - _near_mid(b)).normalized())
	for d in dirs:
		assert_almost_eq(d.angle_to(dirs[0]), 0.0, 0.001)
	assert_lt(dirs[0].x, 0.0)  # 오른쪽 위에서 왼쪽 아래로
	assert_gt(dirs[0].y, 0.0)

# 해·달은 아주 높이 있다: 높이와 상관없이 옆으로 떨어진 만큼만 살짝 기운다 (2026-12-01)
func test_light_direction_mostly_from_above():
	# 가운데 위 → 똑바로 아래
	assert_almost_eq(MoodRays.light_direction(Vector2(700, 0), Vector2(700, 1000), true, 12.0), Vector2.DOWN, Vector2(0.001, 0.001))
	# 화면 너비 반만큼 왼쪽 → 최대 기울기(오른쪽 아래로), 높이가 달라도 같다
	var d := MoodRays.light_direction(Vector2(700 - 960, 990), Vector2(700, 1000), true, 12.0)
	assert_almost_eq(rad_to_deg(atan2(d.x, d.y)), 12.0, 0.01)
	var d2 := MoodRays.light_direction(Vector2(700 - 960, -500), Vector2(700, 1000), true, 12.0)
	assert_almost_eq(d2, d, Vector2(0.001, 0.001))
	# 그보다 멀어도 최대까지만, 반만 떨어지면 반만
	var far := MoodRays.light_direction(Vector2(-5000, 0), Vector2(700, 1000), true, 12.0)
	assert_almost_eq(rad_to_deg(atan2(far.x, far.y)), 12.0, 0.01)
	var half := MoodRays.light_direction(Vector2(700 + 480, 0), Vector2(700, 1000), true, 12.0)
	assert_almost_eq(rad_to_deg(atan2(half.x, half.y)), -6.0, 0.01)

# 빛줄기는 은은하게: 기본 진하기는 낮다
func test_beams_subtle_by_default():
	var r = load(RAYS).instantiate()
	add_child_autofree(r)
	assert_lt(r.beam_alpha, 0.5)

# 해·달이 옆으로 가면 닿는 곳이 반대쪽으로 밀린다 (높은 틈새를 지나는 빛, 2026-12-01)
func test_landing_shifts_with_sun():
	var r = load(RAYS).instantiate()
	add_child_autofree(r)
	r.sway_px = 0.0
	r.pivot_height = 700.0
	r.has_source = true
	var b := r.get_node("Beam1") as Polygon2D
	r.source = Vector2(710, -1000)  # 빔들 가운데 바로 위
	assert_almost_eq(_far_mid(b).distance_to(b.global_position), 0.0, 0.5)
	r.source = Vector2(710 + 960, -1000)  # 오른쪽 → 빛은 왼쪽 아래로, 닿는 곳은 왼쪽으로
	var expect := -700.0 * tan(deg_to_rad(r.max_tilt_deg))
	assert_almost_eq(_far_mid(b).x - b.global_position.x, expect, 0.5)
	assert_almost_eq(_far_mid(b).y, b.global_position.y, 0.5)

# 흔들림: 빔마다 따로, 시간에 따라 바뀌고 폭 안에서
func test_sway_differs_per_beam_and_time():
	var r = load(RAYS).instantiate()
	add_child_autofree(r)
	assert_gt(r.sway_px, 0.0)
	assert_ne(r.sway_offset(0, 3.0), r.sway_offset(1, 3.0))
	assert_ne(r.sway_offset(0, 3.0), r.sway_offset(0, 6.0))
	for t in [0.0, 1.3, 7.7, 30.0]:
		assert_lte(absf(r.sway_offset(2, t)), r.sway_px + 0.001)

func test_landings_kept_from_old_shape():
	var r = load(RAYS).instantiate()
	add_child_autofree(r)
	assert_eq(r.get_node("Beam1").position, Vector2(1100, 1000))
	assert_eq(r.get_node("Beam2").position, Vector2(840, 1000))
	assert_eq(r.get_node("Beam3").position, Vector2(580, 1000))
	assert_eq(r.get_node("Beam4").position, Vector2(320, 1000))

func test_no_source_points_straight_down():
	var r = load(RAYS).instantiate()
	add_child_autofree(r)
	r.has_source = false
	var b := r.get_node("Beam1") as Polygon2D
	var near_mid: Vector2 = (b.polygon[0] + b.polygon[1]) / 2
	assert_almost_eq(near_mid.x, 0.0, 0.5)
	assert_lt(near_mid.y, -500.0)

const FOG := "res://Scenes/backgrounds/parts/ground_fog.tscn"

# 안개 속도는 인스턴스 셰이더 값이라 재질은 하나를 같이 쓴다 (리뷰 Important 2: 배경 씬에 재질 사본이 저장되지 않게)
func test_fog_group_and_shared_material_with_instance_speed():
	var f1: Sprite2D = load(FOG).instantiate()
	var f2: Sprite2D = load(FOG).instantiate()
	add_child_autofree(f1)
	add_child_autofree(f2)
	assert_true(f1.is_in_group("mood_fog"))
	assert_eq(f1.material, f2.material)
	assert_false(f1.material.resource_local_to_scene)
	f1.set_instance_shader_parameter("speed", 0.05)
	f2.set_instance_shader_parameter("speed", -0.03)
	assert_almost_eq(f1.get_instance_shader_parameter("speed"), 0.05, 0.0001)
	assert_almost_eq(f2.get_instance_shader_parameter("speed"), -0.03, 0.0001)
