extends GutTest

const PREVIEW := preload("res://Scenes/previews/shrine_garden_battle.tscn")
const SERIAN: UnitData = preload("res://entities/units/serian/serian.tres")


func _garden() -> BattleScreen:
	var screen: BattleScreen = PREVIEW.instantiate()
	screen.enemy_delay = 0.0
	screen.draw_fly_time = 0.0
	add_child_autofree(screen)
	return screen


func test_background_and_actors_keep_native_pixel_dimensions():
	var original := SERIAN.battle_frames
	var screen := _garden()
	var garden := screen.find_child("ShrineGarden", true, false)
	for layer in ["FarLayer", "NearLayer"]:
		assert_eq(garden.get_node(layer).texture.get_size(), Vector2(640, 360))
	assert_eq(screen._tokens.size(), 5)
	var overrides := 0
	for unit in screen._tokens:
		var token: UnitToken = screen._tokens[unit]
		var sprite := token.sprite()
		var frames := sprite.sprite_frames
		var idle := frames.get_frame_texture(&"idle", 0)
		assert_almost_eq(idle.get_width() * sprite.scale.x, 192.0, 0.01)
		if unit.data.resource_path.ends_with("/hongyeon.tres"):
			assert_null(token.stage_frames)
			assert_same(frames, unit.data.battle_frames)
			continue
		overrides += 1
		assert_same(frames, token.stage_frames)
		for anim in [&"idle", &"attack", &"hit"]:
			assert_true(frames.has_animation(anim))
			for i in frames.get_frame_count(anim):
				assert_eq(frames.get_frame_texture(anim, i).get_size(), Vector2(64, 64))
	assert_eq(overrides, 4)
	assert_same(SERIAN.battle_frames, original)


func test_serian_palette_before_scene_lighting():
	var sheet := preload("res://Art/shrine_garden/serian.png").get_image()
	# Neutral silver hair and a blue iris in the opening idle frame.
	assert_eq(sheet.get_pixel(33, 13).to_html(false), "e9edf2")
	assert_eq(sheet.get_pixel(34, 24).to_html(false), "4376cd")
	for i in 7:
		assert_true(sheet.get_region(Rect2i(i * 64 + 63, 0, 1, 64)).is_invisible())


func test_restart_rebuilds_local_visuals_without_editing_the_request():
	var original := SERIAN.battle_frames
	var screen := _garden()
	screen.restart()
	assert_eq(screen._tokens.size(), 5)
	assert_eq(screen._rows.size(), 5)
	assert_same(SERIAN.battle_frames, original)
	for unit in screen._tokens:
		if unit.data == SERIAN:
			assert_not_same(screen._tokens[unit].sprite().sprite_frames, original)
			return
	fail_test("Missing Serian in the shrine party")


func test_the_preview_can_play_a_card():
	var screen := _garden()
	screen.shield_effect = null  # 적 차례를 막 연출을 기다리지 않고 바로 이어서 진행한다
	for i in 8:
		if not screen.session.is_enemy_turn():
			break
		screen.session.step_enemy()
	var hero := screen.session.active
	assert_not_null(hero)
	if hero == null:
		return
	var guard := hero.hand.find(preload("res://cards/data/common/방어.tres"))
	assert_gte(guard, 0)
	var before := hero.block
	assert_true(screen.select_card(guard))
	assert_true(screen.select_card(guard))
	assert_gt(hero.block, before)
