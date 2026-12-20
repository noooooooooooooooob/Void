extends GutTest
# 발광 겹침 그림 (2026-12-21, docs/superpowers/specs/2026-12-21-emission-overlay-design.md)

const SCENE := "res://Scenes/ui/battle_screen/emission_overlay.tscn"


func _frames(anims: Dictionary) -> SpriteFrames:
	var f := SpriteFrames.new()
	f.remove_animation(&"default")
	for a in anims:
		f.add_animation(a)
		for i in anims[a]:
			var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
			f.add_frame(a, ImageTexture.create_from_image(img))
	return f


## 부모(본체) 그림과 그 자식 발광 그림. 본체 묶음 idle 2장·hit 1장, 발광 묶음 idle 2장
func _pair() -> Array:
	var body := AnimatedSprite2D.new()
	body.sprite_frames = _frames({&"idle": 2, &"hit": 1})
	body.animation = &"idle"
	add_child_autofree(body)
	var o: EmissionOverlay = load(SCENE).instantiate()
	body.add_child(o)
	o.set_frames(_frames({&"idle": 2}))
	return [body, o]


func test_follows_parent_frame():
	var p := _pair()
	p[0].frame = 1
	p[1].sync()
	assert_eq(p[1].animation, &"idle")
	assert_eq(p[1].frame, 1)
	assert_true(p[1].visible)


func test_follows_flip_and_offset():
	var p := _pair()
	p[0].flip_h = true
	p[0].offset = Vector2(3, -5)
	p[0].centered = false
	p[1].sync()
	assert_true(p[1].flip_h)
	assert_eq(p[1].offset, Vector2(3, -5))
	assert_false(p[1].centered)


func test_hidden_when_anim_missing():
	var p := _pair()
	p[0].play(&"hit")
	p[1].sync()
	assert_false(p[1].visible)
	p[0].play(&"idle")
	p[1].sync()
	assert_true(p[1].visible)


func test_hidden_without_frames():
	var p := _pair()
	p[1].set_frames(null)
	assert_false(p[1].visible)


func test_material_unshaded_mix():
	var o: EmissionOverlay = load(SCENE).instantiate()
	autofree(o)
	var m := o.material as CanvasItemMaterial
	assert_not_null(m)
	if m:
		assert_eq(m.light_mode, CanvasItemMaterial.LIGHT_MODE_UNSHADED)
		assert_eq(m.blend_mode, CanvasItemMaterial.BLEND_MODE_MIX)
	assert_false(o.use_parent_material)


func test_strength_sets_alpha():
	var p := _pair()
	p[1].strength = 0.5
	assert_almost_eq(p[1].self_modulate.a, 0.5, 0.001)


func test_syncs_on_parent_frame_changed():
	var p := _pair()
	p[0].frame = 1
	assert_eq(p[1].frame, 1)
	p[0].play(&"hit")
	assert_false(p[1].visible)


## 리뷰 (2026-12-21): 임팩트 프레임 실루엣이 씌워진 동안은 발광을 숨긴다 (원래 색이 실루엣 위에 뜨지 않게)
func test_hidden_under_impact_silhouette():
	var p := _pair()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://Scripts/performances/impact_silhouette.gdshader")
	p[0].material = mat
	p[1].sync()
	assert_false(p[1].visible)
	p[0].material = null
	p[1].sync()
	assert_true(p[1].visible)


## 리뷰 (2026-12-21): offset·반전은 신호가 없어 그리기 직전(frame_pre_draw)에 맞춘다 — 넉백 트윈에서 한 프레임 늦지 않게
func test_syncs_offset_before_draw():
	var p := _pair()
	p[0].offset = Vector2(7, 0)
	p[0].flip_h = true
	RenderingServer.frame_pre_draw.emit()
	assert_eq(p[1].offset, Vector2(7, 0))
	assert_true(p[1].flip_h)
