extends GutTest
# 대기는 홍연과 같은 8장과 기본 속도를 쓴다. 첫 사무소는 장별 시간을 따로 맞춘다.

const NAMES := ["bram", "serian"] + FirstFloor.KEYS

func test_idle_matches_hongyeon():
	var hong: SpriteFrames = load("res://entities/units/hongyeon_frames.tres")
	for n in NAMES:
		var f: SpriteFrames = load("res://entities/units/%s_frames.tres" % n)
		assert_eq(f.get_frame_count(&"idle"), hong.get_frame_count(&"idle"), n + " idle 장 수")
		assert_eq(f.get_animation_speed(&"idle"), hong.get_animation_speed(&"idle"), n + " idle 속도")
		var office := FirstFloor.KEYS.has(n)
		assert_eq(f.get_frame_count(&"hit"), 6 if office else 1, n + " hit")
		assert_eq(f.get_frame_count(&"attack"), 8 if office else 2, n + " attack")


func test_first_office_shares_full_resolution_frames():
	var clips := [&"idle", &"attack", &"hit"]
	for i in FirstFloor.KEYS.size():
		var key: String = FirstFloor.KEYS[i]
		var frames := CrewArt.frames(key)
		assert_same(frames, FirstFloor.CREW[i].battle_frames, key)
		for row in clips.size():
			var anim: StringName = clips[row]
			assert_eq(frames.get_animation_loop(anim), row == 0)
			for j in frames.get_frame_count(anim):
				var tex := frames.get_frame_texture(anim, j) as AtlasTexture
				assert_eq(tex.atlas.get_size(), Vector2(512, 192), key)
				assert_eq(tex.region, Rect2(j * 64, row * 64, 64, 64), key)


func test_first_office_actions_restart_and_return_to_idle():
	for i in FirstFloor.KEYS.size():
		var token: UnitToken = add_child_autofree(preload("res://Scenes/ui/battle_screen/unit_token.tscn").instantiate())
		token.stage_frame_size = 192.0
		token.set_unit(BattleUnit.new(FirstFloor.CREW[i], BattleTypes.Side.ALLY, Vector2i.ZERO))
		var sprite := token.sprite()
		assert_eq(sprite.offset, Vector2(0, -32))
		assert_eq(sprite.scale, Vector2(3, 3))
		var card := FirstFloor.special(i)
		token.play_card_animation(card)
		assert_eq(sprite.animation, &"attack")
		var contacts := []
		token.on_attack_contact(func(): contacts.append(sprite.frame))
		sprite.frame = 2
		assert_true(contacts.is_empty())
		sprite.frame = 3
		sprite.frame = 5
		assert_eq(contacts, [3])
		token.play_card_animation(card)
		assert_eq(sprite.frame, 0)
		sprite.animation_finished.emit()
		assert_eq(sprite.animation, &"idle")
		token.play_card_animation(card)
		token.on_attack_contact(func(): contacts.append(-1))
		token.play_hit()
		assert_eq(contacts, [3, -1], "끊긴 공격도 피해 표시는 한 번")
		assert_eq(sprite.animation, &"hit")
		sprite.frame = 3
		token.play_hit()
		assert_eq(sprite.frame, 0)
		sprite.animation_finished.emit()
		assert_eq(sprite.animation, &"idle")
