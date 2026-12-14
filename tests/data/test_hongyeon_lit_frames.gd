extends GutTest

const FRAMES := "res://entities/units/hongyeon_frames.tres"

func test_idle_frames_use_lit_canvas_texture():
	var frames: SpriteFrames = load(FRAMES)
	assert_eq(frames.get_frame_count(&"idle"), 8)
	for i in 8:
		var tex := frames.get_frame_texture(&"idle", i) as AtlasTexture
		assert_not_null(tex, "프레임 %d 은 AtlasTexture" % i)
		if tex == null:
			continue
		assert_eq(tex.region, Rect2(i * 128, 0, 128, 128))
		var canvas := tex.atlas as CanvasTexture
		assert_not_null(canvas, "프레임 %d 의 atlas 는 CanvasTexture" % i)
		if canvas == null:
			continue
		assert_not_null(canvas.diffuse_texture)
		assert_not_null(canvas.normal_texture)
		assert_not_null(canvas.specular_texture)
		assert_true(canvas.diffuse_texture.resource_path.ends_with("hongyeon_idle.png"))
		assert_true(canvas.normal_texture.resource_path.ends_with("hongyeon_idle_normal.png"))
		assert_true(canvas.specular_texture.resource_path.ends_with("hongyeon_idle_specular.png"))


## 공격(스트레이트) 10프레임: 타격 카드의 animation 이 "attack". 한 번만 재생, 마지막 프레임은 1초 유지
func test_attack_frames_use_lit_canvas_texture():
	var frames: SpriteFrames = load(FRAMES)
	assert_true(frames.has_animation(&"attack"))
	if not frames.has_animation(&"attack"):
		return
	assert_eq(frames.get_frame_count(&"attack"), 10)
	assert_false(frames.get_animation_loop(&"attack"), "공격은 한 번만 재생 (끝나면 idle 로)")
	assert_eq(frames.get_animation_speed(&"attack"), 10.0)
	for i in 10:
		assert_eq(frames.get_frame_duration(&"attack", i), 10.0 if i == 9 else 1.0)
		var tex := frames.get_frame_texture(&"attack", i) as AtlasTexture
		assert_not_null(tex, "프레임 %d 은 AtlasTexture" % i)
		if tex == null:
			continue
		assert_eq(tex.region, Rect2(i * 128, 0, 128, 128))
		var canvas := tex.atlas as CanvasTexture
		assert_not_null(canvas, "프레임 %d 의 atlas 는 CanvasTexture" % i)
		if canvas == null:
			continue
		assert_true(canvas.diffuse_texture.resource_path.ends_with("hongyeon_attack.png"))
		assert_true(canvas.normal_texture.resource_path.ends_with("hongyeon_attack_normal.png"))
		assert_true(canvas.specular_texture.resource_path.ends_with("hongyeon_attack_specular.png"))


## 표식 10프레임: Aseprite hongyeon_pyosik (100,70×5,60,60,80,1000ms). 한 번만 재생, 마지막 프레임 1초 유지
func test_mark_frames_use_lit_canvas_texture():
	var frames: SpriteFrames = load(FRAMES)
	assert_true(frames.has_animation(&"mark"))
	if not frames.has_animation(&"mark"):
		return
	assert_eq(frames.get_frame_count(&"mark"), 10)
	assert_false(frames.get_animation_loop(&"mark"), "표식은 한 번만 재생 (끝나면 idle 로)")
	assert_eq(frames.get_animation_speed(&"mark"), 10.0)
	var durations := [1.0, 0.7, 0.7, 0.7, 0.7, 0.7, 0.6, 0.6, 0.8, 10.0]
	for i in 10:
		assert_almost_eq(frames.get_frame_duration(&"mark", i), durations[i], 0.001)
		var tex := frames.get_frame_texture(&"mark", i) as AtlasTexture
		assert_not_null(tex, "프레임 %d 은 AtlasTexture" % i)
		if tex == null:
			continue
		assert_eq(tex.region, Rect2(i * 128, 0, 128, 128))
		var canvas := tex.atlas as CanvasTexture
		assert_not_null(canvas, "프레임 %d 의 atlas 는 CanvasTexture" % i)
		if canvas == null:
			continue
		assert_true(canvas.diffuse_texture.resource_path.ends_with("hongyeon_mark.png"))
		assert_true(canvas.normal_texture.resource_path.ends_with("hongyeon_mark_normal.png"))
		assert_true(canvas.specular_texture.resource_path.ends_with("hongyeon_mark_specular.png"))


## 할퀴기 7프레임: Aseprite hongyeon_harqui 의 harqui 태그(2~8장, 90,90,110,50,50,60,90ms). 한 번만 재생
func test_harqui_frames_use_lit_canvas_texture():
	var frames: SpriteFrames = load(FRAMES)
	assert_true(frames.has_animation(&"harqui"))
	if not frames.has_animation(&"harqui"):
		return
	assert_eq(frames.get_frame_count(&"harqui"), 7)
	assert_false(frames.get_animation_loop(&"harqui"), "할퀴기는 한 번만 재생 (끝나면 idle 로)")
	assert_eq(frames.get_animation_speed(&"harqui"), 10.0)
	var durations := [0.9, 0.9, 1.1, 0.5, 0.5, 0.6, 0.9]
	for i in 7:
		assert_almost_eq(frames.get_frame_duration(&"harqui", i), durations[i], 0.001)
		var tex := frames.get_frame_texture(&"harqui", i) as AtlasTexture
		assert_not_null(tex, "프레임 %d 은 AtlasTexture" % i)
		if tex == null:
			continue
		assert_eq(tex.region, Rect2(i * 128, 0, 128, 128))
		var canvas := tex.atlas as CanvasTexture
		assert_not_null(canvas, "프레임 %d 의 atlas 는 CanvasTexture" % i)
		if canvas == null:
			continue
		assert_true(canvas.diffuse_texture.resource_path.ends_with("hongyeon_harqui.png"))
		assert_true(canvas.normal_texture.resource_path.ends_with("hongyeon_harqui_normal.png"))
		assert_true(canvas.specular_texture.resource_path.ends_with("hongyeon_harqui_specular.png"))
