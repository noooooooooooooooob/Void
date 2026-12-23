extends GutTest
# 유닛 박스의 발광 겹침 그림 (2026-12-21)

const TOKEN := "res://Scenes/ui/battle_screen/unit_token.tscn"


func _token(data_path: String) -> UnitToken:
	var t: UnitToken = add_child_autofree(load(TOKEN).instantiate())
	var u := Fixture.unit(BattleTypes.Side.ALLY, Vector2i(0, 0), {"max_hp": 30})
	var src: UnitData = load(data_path)
	u.data.battle_frames = src.battle_frames
	u.data.battle_emission_frames = src.battle_emission_frames
	u.data.battle_scale = src.battle_scale
	u.data.battle_pixel_art = src.battle_pixel_art
	t.set_unit(u)
	return t


func _emission(t: UnitToken) -> EmissionOverlay:
	return t.sprite().get_node_or_null(^"Emission") as EmissionOverlay


func test_hongyeon_token_shows_emission():
	var t := _token("res://entities/units/hongyeon/hongyeon.tres")
	var e := _emission(t)
	assert_not_null(e, "Sprite 아래 Emission")
	if e == null:
		return
	assert_true(e.visible)
	assert_eq(e.sprite_frames, load("res://entities/units/hongyeon/hongyeon.tres").battle_emission_frames)
	assert_eq(e.animation, t.sprite().animation)
	assert_eq(e.frame, t.sprite().frame)


func test_unit_without_emission_hides_it():
	var t := _token("res://entities/units/bram_welburn/bram_welburn.tres")
	var e := _emission(t)
	assert_not_null(e)
	if e:
		assert_false(e.visible)


func test_emission_hides_on_missing_animation():
	var t := _token("res://entities/units/hongyeon/hongyeon.tres")
	var e := _emission(t)
	if e == null:
		fail_test("Emission 없음")
		return
	# 발광 묶음에 없는 동작으로 바꾸면 숨김 (본체 묶음에도 없으면 시험용으로 추가)
	var frames := t.sprite().sprite_frames.duplicate() as SpriteFrames
	frames.add_animation(&"only_body")
	frames.add_frame(&"only_body", frames.get_frame_texture(&"idle", 0))
	t.sprite().sprite_frames = frames
	t.sprite().play(&"only_body")
	assert_false(e.visible)
