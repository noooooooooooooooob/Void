extends GutTest
# 말풍선(SpeechBubble): 조연형/일러스트형 선택, 글자 찍기, 줄 끝 신호, 화면 안으로 밀기.

func _bubble() -> SpeechBubble:
	var b: SpeechBubble = load("res://Scenes/ui/speech_bubble/speech_bubble.tscn").instantiate()
	add_child_autofree(b)
	return b

func _tex() -> Texture2D:
	return ImageTexture.create_from_image(Image.create(64, 96, false, Image.FORMAT_RGBA8))

func test_plain_when_no_portrait():
	var b := _bubble(); b.show_line("아이 A", "안녕", null, Vector2(500, 300))
	assert_true(b.get_node("%Plain").visible); assert_false(b.get_node("%Portrait").visible)

func test_portrait_when_texture():
	var b := _bubble(); b.show_line("주인공", "안녕", _tex(), Vector2(500, 300))
	assert_true(b.get_node("%Portrait").visible); assert_false(b.get_node("%Plain").visible)

func test_types_over_time():
	var b := _bubble(); b.chars_per_second = 10.0; b.show_line("A", "0123456789", null, Vector2(500, 300))
	await wait_seconds(0.35)
	assert_true(b.is_typing())
	assert_lt(b.get_node("%PlainText").visible_characters, 10)

func test_finish_typing_shows_all_and_mark():
	var b := _bubble(); b.show_line("A", "0123456789", null, Vector2(500, 300))
	assert_false(b.get_node("%NextMark").visible)
	b.finish_typing()
	assert_false(b.is_typing()); assert_true(b.get_node("%NextMark").visible)
	assert_eq(b.get_node("%PlainText").visible_ratio, 1.0)

func test_finish_typing_emits_once():
	var b := _bubble(); watch_signals(b); b.show_line("A", "0123456789", null, Vector2(500, 300))
	b.finish_typing(); b.finish_typing()
	assert_signal_emit_count(b, "typing_finished", 1)

func test_typing_ends_by_itself():
	var b := _bubble(); watch_signals(b); b.chars_per_second = 100.0
	b.show_line("A", "0123456789", null, Vector2(500, 300))
	await wait_seconds(0.4)
	assert_signal_emit_count(b, "typing_finished", 1)
	assert_true(b.get_node("%NextMark").visible)

func test_portrait_lead_delays_box():
	var b := _bubble(); b.portrait_lead = 0.3
	b.show_line("주인공", "안녕", _tex(), Vector2(500, 300))
	assert_true(b.get_node("%PortraitArt").visible)
	assert_false(b.get_node("%PortraitBox").visible)
	await wait_seconds(0.45)
	assert_true(b.get_node("%PortraitBox").visible)

func test_portrait_side_follows_anchor():
	var b := _bubble()
	var w := b.get_viewport_rect().size.x
	b.show_line("주인공", "안녕", _tex(), Vector2(w * 0.25, 400))
	var left_x: float = b.get_node("%PortraitArt").position.x
	b.show_line("주인공", "안녕", _tex(), Vector2(w * 0.75, 400))
	var right_x: float = b.get_node("%PortraitArt").position.x
	assert_lt(left_x, right_x)

func test_both_variants_have_nonzero_boxes():
	var b := _bubble()
	b.show_line("아이 A", "긴 대사입니다. 긴 대사입니다. 긴 대사입니다. 긴 대사입니다. 긴 대사입니다.", null, Vector2(500, 300))
	assert_gt(b.get_node("%PlainBox").size.x, 0.0); assert_gt(b.get_node("%PlainBox").size.y, 0.0)
	assert_gt(b.get_node("%Tail").size.x, 0.0)
	b.show_line("주인공", "안녕", _tex(), Vector2(500, 300))
	b.finish_typing()
	assert_gt(b.get_node("%PortraitBox").size.x, 0.0); assert_gt(b.get_node("%PortraitBox").size.y, 0.0)
	assert_gt(b.get_node("%PortraitArt").size.x, 0.0)

func test_box_stays_inside_screen():
	var b := _bubble()
	b.show_line("A", "안녕", null, Vector2(5, 5))
	var r := Rect2(b.get_node("%PlainBox").position, b.get_node("%PlainBox").size)
	assert_true(Rect2(Vector2.ZERO, b.get_viewport_rect().size).encloses(r))

func test_clamp_into_screen():
	var r := SpeechBubble.clamp_into(Rect2(1900, -20, 200, 80), Rect2(0, 0, 1920, 1080), 16.0)
	assert_eq(r.position, Vector2(1704, 16))

func test_name_and_text_sit_inside_and_clear_of_mark():
	var b := _bubble()
	for long in [false, true]:
		b.show_line("A", "안녕하세요. ".repeat(12 if long else 1), null, Vector2(700, 600))
		b.finish_typing()
		await wait_process_frames(2)
		var box: Rect2 = b.get_node("%PlainBox").get_global_rect()
		var text: Rect2 = b.get_node("%PlainText").get_global_rect()
		var mark: Rect2 = b.get_node("%NextMark").get_global_rect()
		assert_true(box.encloses(b.get_node("%PlainName").get_global_rect()))
		assert_true(box.encloses(text))
		assert_true(box.encloses(mark))
		assert_false(text.intersects(mark))
		assert_eq(b.get_node("%PlainName").get_global_rect().intersects(text), false)

func test_box_width_is_fixed_and_height_follows_lines():
	var b := _bubble()
	b.show_line("A", "안녕", null, Vector2(700, 600))
	var one: Vector2 = b.get_node("%PlainBox").size
	b.show_line("A", "긴 대사입니다. ".repeat(12), null, Vector2(700, 600))
	var many: Vector2 = b.get_node("%PlainBox").size
	assert_eq(one, Vector2(708, 144))
	assert_eq(many.x, one.x)
	assert_eq(fmod(many.y - one.y, 51.0), 0.0)
	assert_gt(many.y, one.y)

func test_mark_can_be_left_out():
	var b := _bubble(); b.show_mark = false
	b.show_line("A", "안녕", null, Vector2(500, 300)); b.finish_typing()
	assert_false(b.get_node("%NextMark").visible)

func test_show_line_shows_hidden_bubble():
	var b := _bubble(); b.hide()
	b.show_line("A", "안녕", null, Vector2(500, 300))
	assert_true(b.visible)

func test_empty_line_signal_is_deferred():
	var b := _bubble(); watch_signals(b)
	b.show_line("A", "", null, Vector2(500, 300))
	assert_signal_emit_count(b, "typing_finished", 0)
	await wait_process_frames(2)
	assert_signal_emit_count(b, "typing_finished", 1)

func test_tail_flips_below_when_no_room_above():
	var b := _bubble()
	b.show_line("A", "안녕", null, Vector2(500, 10))
	var tail: TextureRect = b.get_node("%Tail"); var box: Control = b.get_node("%PlainBox")
	assert_true(tail.flip_v)
	assert_gte(tail.position.y, 10.0)
	assert_gte(box.position.y, tail.position.y + tail.size.y - 0.01)
	b.show_line("A", "안녕", null, Vector2(500, 600))
	assert_false(tail.flip_v)
	assert_lte(tail.position.y + tail.size.y, 600.0)
