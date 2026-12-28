extends GutTest
# 홍연 전투 그림 (2026-12-21 교체): 64px 새 그림을 2배(nearest)로 키운 128 캔버스 4장 시트.
# 예전 128px attack 그림은 지웠고, 그 동작은 새 그림이 나올 때까지 idle 첫 장으로 자리만 지킨다
# (장 수·길이는 연출 타이밍 때문에 그대로). mark(표식)는 2026-12-21 새 64px 그림 10장 시트,
# flykick(날아차기, 덮치기)은 2026-12-26 11장 시트, harqui(오른손 할퀴기)는 2026-12-26 7장 시트,
# wound(덧난 상처)·rip(흡혈)는 2026-12-27 8장 시트, yawn(하품)은 16장 시트.

const FRAMES := "res://entities/units/hongyeon/hongyeon_frames.tres"


func _assert_idle_canvas(tex: AtlasTexture, label: String) -> void:
	assert_not_null(tex, label + " 은 AtlasTexture")
	if tex == null:
		return
	var canvas := tex.atlas as CanvasTexture
	assert_not_null(canvas, label + " 의 atlas 는 CanvasTexture")
	if canvas == null:
		return
	assert_not_null(canvas.diffuse_texture)
	assert_not_null(canvas.normal_texture)
	assert_not_null(canvas.specular_texture)
	assert_true(canvas.diffuse_texture.resource_path.ends_with("hongyeon_idle.png"))
	assert_true(canvas.normal_texture.resource_path.ends_with("hongyeon_idle_normal.png"))
	assert_true(canvas.specular_texture.resource_path.ends_with("hongyeon_idle_specular.png"))


## idle: 시트 4장(각 0.2초)을 장마다 두 번씩 8장·10fps (다른 캐릭터와 같은 규약)
func test_idle_frames_use_lit_canvas_texture():
	var frames: SpriteFrames = load(FRAMES)
	assert_eq(frames.get_frame_count(&"idle"), 8)
	assert_eq(frames.get_animation_speed(&"idle"), 10.0)
	for i in 8:
		var tex := frames.get_frame_texture(&"idle", i) as AtlasTexture
		_assert_idle_canvas(tex, "idle %d" % i)
		if tex:
			assert_eq(tex.region, Rect2((i / 2) * 128, 0, 128, 128))
		assert_eq(frames.get_frame_duration(&"idle", i), 1.0)


## 시트는 128×128 4장 (512×128)
func test_idle_sheet_size():
	var frames: SpriteFrames = load(FRAMES)
	var canvas := (frames.get_frame_texture(&"idle", 0) as AtlasTexture).atlas as CanvasTexture
	assert_eq(canvas.diffuse_texture.get_size(), Vector2(512, 128))
	assert_eq(canvas.normal_texture.get_size(), Vector2(512, 128))
	assert_eq(canvas.specular_texture.get_size(), Vector2(512, 128))


## 연출 동작은 장 수·길이를 지키고 그림은 idle 첫 장
func _assert_placeholder(anim: StringName, durations: Array) -> void:
	var frames: SpriteFrames = load(FRAMES)
	assert_true(frames.has_animation(anim))
	if not frames.has_animation(anim):
		return
	assert_eq(frames.get_frame_count(anim), durations.size())
	assert_false(frames.get_animation_loop(anim), "%s 은 한 번만 재생 (끝나면 idle 로)" % anim)
	assert_eq(frames.get_animation_speed(anim), 10.0)
	for i in durations.size():
		assert_almost_eq(frames.get_frame_duration(anim, i), durations[i], 0.001)
		var tex := frames.get_frame_texture(anim, i) as AtlasTexture
		_assert_idle_canvas(tex, "%s %d" % [anim, i])
		if tex:
			assert_eq(tex.region, Rect2(0, 0, 128, 128))


func test_attack_placeholder():
	_assert_placeholder(&"attack", [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 10.0])


## mark(표식): 새 그림 시트 10장(1280×128), 장 길이는 예전 연출 타이밍 그대로
func test_mark_frames_use_mark_sheet():
	var frames: SpriteFrames = load(FRAMES)
	var durations := [1.0, 0.7, 0.7, 0.7, 0.7, 0.7, 0.6, 0.6, 0.8, 10.0]
	assert_eq(frames.get_frame_count(&"mark"), 10)
	assert_false(frames.get_animation_loop(&"mark"), "mark 은 한 번만 재생 (끝나면 idle 로)")
	assert_eq(frames.get_animation_speed(&"mark"), 10.0)
	for i in 10:
		assert_almost_eq(frames.get_frame_duration(&"mark", i), durations[i], 0.001)
		var tex := frames.get_frame_texture(&"mark", i) as AtlasTexture
		assert_not_null(tex)
		if tex == null:
			continue
		assert_eq(tex.region, Rect2(i * 128, 0, 128, 128))
		var canvas := tex.atlas as CanvasTexture
		assert_not_null(canvas)
		if canvas == null:
			continue
		assert_true(canvas.diffuse_texture.resource_path.ends_with("hongyeon_mark.png"))
		assert_true(canvas.normal_texture.resource_path.ends_with("hongyeon_mark_normal.png"))
		assert_true(canvas.specular_texture.resource_path.ends_with("hongyeon_mark_specular.png"))
		assert_eq(canvas.diffuse_texture.get_size(), Vector2(1280, 128))
		assert_eq(canvas.normal_texture.get_size(), Vector2(1280, 128))
		assert_eq(canvas.specular_texture.get_size(), Vector2(1280, 128))


## flykick(날아차기): 11장(1408×128), 장 길이는 연출의 frame 키 간격과 같다
func test_flykick_frames_use_flykick_sheet():
	var frames: SpriteFrames = load(FRAMES)
	assert_true(frames.has_animation(&"flykick"))
	if not frames.has_animation(&"flykick"):
		return
	assert_eq(frames.get_frame_count(&"flykick"), 11)
	assert_false(frames.get_animation_loop(&"flykick"))
	assert_eq(frames.get_animation_speed(&"flykick"), 10.0)
	for i in 11:
		var tex := frames.get_frame_texture(&"flykick", i) as AtlasTexture
		assert_eq(tex.region, Rect2(i * 128, 0, 128, 128))
		var canvas := tex.atlas as CanvasTexture
		assert_true(canvas.diffuse_texture.resource_path.ends_with("hongyeon_flykick.png"))
		assert_true(canvas.normal_texture.resource_path.ends_with("hongyeon_flykick_normal.png"))
		assert_true(canvas.specular_texture.resource_path.ends_with("hongyeon_flykick_specular.png"))
		for t in [canvas.diffuse_texture, canvas.normal_texture, canvas.specular_texture]:
			assert_eq(t.get_size(), Vector2(1408, 128))


## harqui(오른손 할퀴기): 7장(896×128), 장 길이는 연출의 frame 키 간격과 같다
func test_harqui_frames_use_harqui_sheet():
	var frames: SpriteFrames = load(FRAMES)
	var durations := [0.9, 0.9, 2.6, 0.5, 0.5, 0.6, 4.5]
	assert_eq(frames.get_frame_count(&"harqui"), 7)
	assert_false(frames.get_animation_loop(&"harqui"))
	assert_eq(frames.get_animation_speed(&"harqui"), 10.0)
	for i in 7:
		assert_almost_eq(frames.get_frame_duration(&"harqui", i), durations[i], 0.001)
		var tex := frames.get_frame_texture(&"harqui", i) as AtlasTexture
		assert_eq(tex.region, Rect2(i * 128, 0, 128, 128))
		var canvas := tex.atlas as CanvasTexture
		assert_true(canvas.diffuse_texture.resource_path.ends_with("hongyeon_harqui.png"))
		assert_true(canvas.normal_texture.resource_path.ends_with("hongyeon_harqui_normal.png"))
		assert_true(canvas.specular_texture.resource_path.ends_with("hongyeon_harqui_specular.png"))
		for t in [canvas.diffuse_texture, canvas.normal_texture, canvas.specular_texture]:
			assert_eq(t.get_size(), Vector2(896, 128))


## wound(덧난 상처): 8장(1024×128), 장 길이는 연출의 frame 키 간격과 같다
func test_wound_frames_use_wound_sheet():
	var frames: SpriteFrames = load(FRAMES)
	var durations := [1.0, 0.7, 0.7, 0.7, 2.3, 0.6, 0.7, 5.0]
	assert_true(frames.has_animation(&"wound"))
	if not frames.has_animation(&"wound"):
		return
	assert_eq(frames.get_frame_count(&"wound"), 8)
	assert_false(frames.get_animation_loop(&"wound"))
	assert_eq(frames.get_animation_speed(&"wound"), 10.0)
	for i in 8:
		assert_almost_eq(frames.get_frame_duration(&"wound", i), durations[i], 0.001)
		var tex := frames.get_frame_texture(&"wound", i) as AtlasTexture
		assert_eq(tex.region, Rect2(i * 128, 0, 128, 128))
		var canvas := tex.atlas as CanvasTexture
		assert_true(canvas.diffuse_texture.resource_path.ends_with("hongyeon_wound.png"))
		assert_true(canvas.normal_texture.resource_path.ends_with("hongyeon_wound_normal.png"))
		assert_true(canvas.specular_texture.resource_path.ends_with("hongyeon_wound_specular.png"))
		for t in [canvas.diffuse_texture, canvas.normal_texture, canvas.specular_texture]:
			assert_eq(t.get_size(), Vector2(1024, 128))


## 예전 128px 그림 폴더는 지웠다
func test_old_art_removed():
	assert_false(DirAccess.dir_exists_absolute("res://Art/characters/hongyeon/attack"), "attack 폴더 없음")


## rip(흡혈): 8장(1024×128), 장 길이는 연출의 frame 키 간격과 같다
func test_rip_frames_use_rip_sheet():
	var frames: SpriteFrames = load(FRAMES)
	var durations := [0.6, 3.0, 1.6, 0.4, 0.6, 4.2, 1.0, 1.4]
	assert_true(frames.has_animation(&"rip"))
	if not frames.has_animation(&"rip"):
		return
	assert_eq(frames.get_frame_count(&"rip"), 8)
	assert_false(frames.get_animation_loop(&"rip"))
	assert_eq(frames.get_animation_speed(&"rip"), 10.0)
	for i in 8:
		assert_almost_eq(frames.get_frame_duration(&"rip", i), durations[i], 0.001)
		var tex := frames.get_frame_texture(&"rip", i) as AtlasTexture
		assert_eq(tex.region, Rect2(i * 128, 0, 128, 128))
		var canvas := tex.atlas as CanvasTexture
		assert_true(canvas.diffuse_texture.resource_path.ends_with("hongyeon_rip.png"))
		assert_true(canvas.normal_texture.resource_path.ends_with("hongyeon_rip_normal.png"))
		assert_true(canvas.specular_texture.resource_path.ends_with("hongyeon_rip_specular.png"))
		for t in [canvas.diffuse_texture, canvas.normal_texture, canvas.specular_texture]:
			assert_eq(t.get_size(), Vector2(1024, 128))


## yawn(하품): 16장(2048×128), 장 길이는 연출의 frame 키 간격과 같다
func test_yawn_frames_use_yawn_sheet():
	var frames: SpriteFrames = load(FRAMES)
	var durations := [1.1, 1.1, 0.8, 3.6, 1.3, 0.7, 1.3, 1.1, 1.3, 1.3, 1.3, 1.3, 1.3, 2.0, 0.9, 0.8]
	assert_true(frames.has_animation(&"yawn"))
	if not frames.has_animation(&"yawn"):
		return
	assert_eq(frames.get_frame_count(&"yawn"), 16)
	assert_false(frames.get_animation_loop(&"yawn"))
	assert_eq(frames.get_animation_speed(&"yawn"), 10.0)
	for i in 16:
		assert_almost_eq(frames.get_frame_duration(&"yawn", i), durations[i], 0.001)
		var tex := frames.get_frame_texture(&"yawn", i) as AtlasTexture
		assert_eq(tex.region, Rect2(i * 128, 0, 128, 128))
		var canvas := tex.atlas as CanvasTexture
		assert_true(canvas.diffuse_texture.resource_path.ends_with("hongyeon_yawn.png"))
		assert_true(canvas.normal_texture.resource_path.ends_with("hongyeon_yawn_normal.png"))
		assert_true(canvas.specular_texture.resource_path.ends_with("hongyeon_yawn_specular.png"))
		for t in [canvas.diffuse_texture, canvas.normal_texture, canvas.specular_texture]:
			assert_eq(t.get_size(), Vector2(2048, 128))


## claws(본능의 발톱 연타): 20장(2560×128). 구간을 이어 재생하며 배속이 바뀌므로 장은 연출의 frame 키만 넘긴다
## (장 길이를 넉넉히 둬서 스스로 다음 장으로 넘어가지 않게)
func test_claws_frames_use_claws_sheet():
	var frames: SpriteFrames = load(FRAMES)
	assert_true(frames.has_animation(&"claws"))
	if not frames.has_animation(&"claws"):
		return
	assert_eq(frames.get_frame_count(&"claws"), 20)
	assert_false(frames.get_animation_loop(&"claws"))
	assert_eq(frames.get_animation_speed(&"claws"), 10.0)
	for i in 20:
		assert_almost_eq(frames.get_frame_duration(&"claws", i), 5.0, 0.001)
		var tex := frames.get_frame_texture(&"claws", i) as AtlasTexture
		assert_eq(tex.region, Rect2(i * 128, 0, 128, 128))
		var canvas := tex.atlas as CanvasTexture
		assert_true(canvas.diffuse_texture.resource_path.ends_with("hongyeon_claws.png"))
		assert_true(canvas.normal_texture.resource_path.ends_with("hongyeon_claws_normal.png"))
		assert_true(canvas.specular_texture.resource_path.ends_with("hongyeon_claws_specular.png"))
		for t in [canvas.diffuse_texture, canvas.normal_texture, canvas.specular_texture]:
			assert_eq(t.get_size(), Vector2(2560, 128))


## bloodlet(사혈): 9장(1152×128), 장 길이는 연출의 frame 키 간격과 같다
func test_bloodlet_frames_use_bloodlet_sheet():
	var frames: SpriteFrames = load(FRAMES)
	var durations := [0.6, 1.1, 0.5, 0.6, 1.2, 2.9, 0.6, 0.6, 0.6]
	assert_true(frames.has_animation(&"bloodlet"))
	if not frames.has_animation(&"bloodlet"):
		return
	assert_eq(frames.get_frame_count(&"bloodlet"), 9)
	assert_false(frames.get_animation_loop(&"bloodlet"))
	assert_eq(frames.get_animation_speed(&"bloodlet"), 10.0)
	for i in 9:
		assert_almost_eq(frames.get_frame_duration(&"bloodlet", i), durations[i], 0.001)
		var tex := frames.get_frame_texture(&"bloodlet", i) as AtlasTexture
		assert_eq(tex.region, Rect2(i * 128, 0, 128, 128))
		var canvas := tex.atlas as CanvasTexture
		assert_true(canvas.diffuse_texture.resource_path.ends_with("hongyeon_bloodlet.png"))
		assert_true(canvas.normal_texture.resource_path.ends_with("hongyeon_bloodlet_normal.png"))
		assert_true(canvas.specular_texture.resource_path.ends_with("hongyeon_bloodlet_specular.png"))
		for t in [canvas.diffuse_texture, canvas.normal_texture, canvas.specular_texture]:
			assert_eq(t.get_size(), Vector2(1152, 128))


## frenzy(광란): 13장(1664×128), 장 길이는 연출의 frame 키 간격과 같다
func test_frenzy_frames_use_frenzy_sheet():
	var frames: SpriteFrames = load(FRAMES)
	var durations := [0.5, 0.5, 1.0, 0.5, 0.5, 0.5, 0.5, 2.2, 0.8, 0.5, 1.3, 2.4, 0.8]
	assert_true(frames.has_animation(&"frenzy"))
	if not frames.has_animation(&"frenzy"):
		return
	assert_eq(frames.get_frame_count(&"frenzy"), 13)
	assert_false(frames.get_animation_loop(&"frenzy"))
	assert_eq(frames.get_animation_speed(&"frenzy"), 10.0)
	for i in 13:
		assert_almost_eq(frames.get_frame_duration(&"frenzy", i), durations[i], 0.001)
		var tex := frames.get_frame_texture(&"frenzy", i) as AtlasTexture
		assert_eq(tex.region, Rect2(i * 128, 0, 128, 128))
		var canvas := tex.atlas as CanvasTexture
		assert_true(canvas.diffuse_texture.resource_path.ends_with("hongyeon_frenzy.png"))
		assert_true(canvas.normal_texture.resource_path.ends_with("hongyeon_frenzy_normal.png"))
		assert_true(canvas.specular_texture.resource_path.ends_with("hongyeon_frenzy_specular.png"))
		for t in [canvas.diffuse_texture, canvas.normal_texture, canvas.specular_texture]:
			assert_eq(t.get_size(), Vector2(1664, 128))


## 발광 그림 (2026-12-21): 본체와 동작 이름·장 수·속도·반복·장 길이가 같고, 그림만 발광 시트
func test_emission_frames_match_body():
	var unit: UnitData = load("res://entities/units/hongyeon/hongyeon.tres")
	var body := unit.battle_frames
	var emi := unit.battle_emission_frames
	assert_not_null(emi)
	if emi == null:
		return
	var a := Array(body.get_animation_names()); a.sort()
	var b := Array(emi.get_animation_names()); b.sort()
	assert_eq(b, a)
	for anim in body.get_animation_names():
		if not emi.has_animation(anim):
			continue
		assert_eq(emi.get_frame_count(anim), body.get_frame_count(anim), anim)
		assert_eq(emi.get_animation_speed(anim), body.get_animation_speed(anim), anim)
		assert_eq(emi.get_animation_loop(anim), body.get_animation_loop(anim), anim)
		for i in body.get_frame_count(anim):
			assert_almost_eq(emi.get_frame_duration(anim, i), body.get_frame_duration(anim, i), 0.001)
			var et := emi.get_frame_texture(anim, i) as AtlasTexture
			var bt := body.get_frame_texture(anim, i) as AtlasTexture
			assert_not_null(et)
			if et and bt:
				assert_eq(et.region, bt.region, "%s %d" % [anim, i])
				# 새 그림이 있는 동작만 자기 시트, 나머지는 idle 시트
				var own: Dictionary = {&"mark": 1280, &"flykick": 1408, &"harqui": 896, &"wound": 1024, &"rip": 1024, &"yawn": 2048, &"claws": 2560, &"bloodlet": 1152, &"frenzy": 1664, &"ult": 1536}
				var sheet := "hongyeon_%s_emission.png" % (anim if own.has(anim) else "idle")
				assert_true(et.atlas.resource_path.ends_with(sheet), "%s %d" % [anim, i])
				assert_eq(et.atlas.get_size(), Vector2(own.get(anim, 512), 128))
