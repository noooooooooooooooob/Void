extends GutTest
# 컷신 재생기: say 로 멈춤 → 입력으로 찍기 완료/재개, 말풍선 앵커·초상화, 경고, 끝 신호.
# 노드는 코드로 조립한다 (테스트 예외). CSV 는 user:// 에 쓴다.

const CSV := "keys,_speaker,_expression,_memo,ko,en\nL1,kid_a,,,안녕하세요 반갑습니다,Hello\nL2,hero,,,주인공 말,\nL3,ghost,,,유령 말,Boo\nL4,kid_a,,,한국어만,\n"
const TMP := "user://test_cutscene.csv"

var _cs: Cutscene
var _actor: CutsceneActor
var _old_locale := ""

func before_each() -> void:
	_old_locale = TranslationServer.get_locale()
	var f := FileAccess.open(TMP, FileAccess.WRITE)
	f.store_string(CSV)
	f.close()

func after_each() -> void:
	TranslationServer.set_locale(_old_locale)
	if FileAccess.file_exists(TMP):
		DirAccess.remove_absolute(TMP)

# 컷신 + 애니메이션(길이 length) + 말풍선 층 + 배우 kid_a(300, 500) 를 조립해 트리에 넣는다
func _build(length := 5.0) -> void:
	_cs = Cutscene.new()
	_cs.dialogue_csv = TMP
	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	ap.unique_name_in_owner = true
	_cs.add_child(ap)
	ap.owner = _cs
	var anim := Animation.new()
	anim.length = length
	var lib := AnimationLibrary.new()
	lib.add_animation(Cutscene.ANIM, anim)
	ap.add_animation_library("", lib)
	var layer := CanvasLayer.new()
	layer.name = "BubbleLayer"
	layer.unique_name_in_owner = true
	_cs.add_child(layer)
	layer.owner = _cs
	_actor = CutsceneActor.new()
	_actor.speaker_id = "kid_a"
	_actor.position = Vector2(300, 500)
	_cs.add_child(_actor)
	add_child_autofree(_cs)

func _bubble() -> SpeechBubble:
	return _cs.get_node("%BubbleLayer").get_child(0) as SpeechBubble if _cs.get_node("%BubbleLayer").get_child_count() > 0 else null

func test_say_pauses_animation() -> void:
	_build()
	await get_tree().process_frame
	assert_true(_cs.get_node("%AnimationPlayer").is_playing())
	_cs.say("L1")
	assert_true(_cs.is_waiting())
	await get_tree().process_frame  # pause 는 콜백이 끝난 뒤(지연)에 걸린다
	assert_false(_cs.get_node("%AnimationPlayer").is_playing())

func test_advance_while_typing_finishes_line() -> void:
	_build()
	_cs.say("L1")
	assert_true(_bubble().is_typing())
	_cs.advance()
	assert_true(_cs.is_waiting())
	assert_false(_bubble().is_typing())

func test_second_advance_resumes() -> void:
	_build()
	_cs.say("L1")
	_cs.advance()
	_cs.advance()
	assert_false(_cs.is_waiting())
	assert_true(_cs.get_node("%AnimationPlayer").is_playing())
	await get_tree().process_frame
	assert_null(_bubble())

func test_unknown_key_warns_and_continues() -> void:
	_build()
	await get_tree().process_frame
	_cs.say("NOPE")
	assert_true(_cs.get_node("%AnimationPlayer").is_playing())
	assert_false(_cs.is_waiting())
	assert_null(_bubble())
	assert_string_contains(_cs.last_warning, "NOPE")

func test_bubble_uses_speaker_actor() -> void:
	_build()
	_cs.say("L1")
	assert_almost_eq(_cs.last_anchor, _actor.head_screen_position(), Vector2(0.5, 0.5))
	assert_eq(_actor.head_screen_position(), Vector2(300, 500) + _actor.bubble_offset)

func test_portrait_speaker_gets_portrait_bubble() -> void:
	_build()
	_cs.say("L2")
	assert_true(_bubble().get_node("%Portrait").visible)
	# 배우가 없는 화자: 경고 + 화면 위 가운데
	_cs.advance()
	_cs.advance()
	assert_string_contains(_cs.last_warning, "hero")

func test_plain_speaker_gets_plain_bubble() -> void:
	_build()
	_cs.say("L1")
	assert_true(_bubble().get_node("%Plain").visible)
	assert_false(_bubble().get_node("%Portrait").visible)

func test_missing_speaker_data_uses_id_and_plain() -> void:
	_build()
	_cs.say("L3")
	assert_eq(_bubble().get_node("%PlainName").text, "ghost")
	assert_true(_bubble().get_node("%Plain").visible)

func test_blank_locale_warns() -> void:
	_build()
	TranslationServer.set_locale("en")
	_cs.say("L4")
	assert_string_contains(_cs.last_warning, "L4")
	assert_true(_cs.is_waiting())

func test_finished_when_animation_ends() -> void:
	_build(0.1)
	watch_signals(_cs)
	await wait_for_signal(_cs.finished, 2.0)
	assert_signal_emitted(_cs, "finished")

# 진짜 Call Method 트랙: 0.1·0.2 초와 끝(0.3 초)에 say
func _add_say_track(keys: Array) -> void:
	var anim: Animation = _cs.get_node("%AnimationPlayer").get_animation(Cutscene.ANIM)
	var t := anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(t, NodePath("."))
	for k in keys:
		anim.track_insert_key(t, k[0], {"method": "say", "args": [k[1]]})

func test_method_track_say_keys_fire_once_and_finish_once() -> void:
	_build(0.3)
	_add_say_track([[0.1, "L1"], [0.2, "L4"], [0.3, "L1"]])
	_cs._player.stop()
	_cs._player.play(Cutscene.ANIM)
	var layer: Node = _cs.get_node("%BubbleLayer")
	watch_signals(_cs)
	var steps := 0
	var spoken := 0
	# 프레임을 돌리며 말풍선이 뜨면 한 줄씩 넘긴다 (각 say 는 한 번만)
	while steps < 200 and get_signal_emit_count(_cs, "finished") == 0:
		await get_tree().process_frame
		steps += 1
		assert_lte(layer.get_child_count(), 2, "말풍선은 한 번에 하나(닫힌 것은 지연 삭제)")
		if _cs.is_waiting():
			spoken += 1
			_cs.advance()
			_cs.advance()
	await get_tree().process_frame
	assert_eq(spoken, 3, "say 키 3개가 각각 한 번씩")
	assert_signal_emit_count(_cs, "finished", 1)
	assert_eq(layer.get_child_count(), 0, "끝나면 말풍선 없음")

# 엔진이 죽던 경우: say 트랙 "뒤"에 값 트랙이 있다 (실제 Call Method 트랙)
func test_value_track_after_say_track_does_not_crash() -> void:
	_build(0.4)
	_add_say_track([[0.1, "L1"], [0.2, "L4"]])
	var anim: Animation = _cs.get_node("%AnimationPlayer").get_animation(Cutscene.ANIM)
	var vt := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(vt, NodePath("%s:position:x" % _cs.get_path_to(_actor)))
	anim.track_insert_key(vt, 0.0, 0.0)
	anim.track_insert_key(vt, 0.4, 100.0)
	_cs._player.stop()
	_cs._player.play(Cutscene.ANIM)
	watch_signals(_cs)
	var spoken := 0
	var steps := 0
	while steps < 200 and get_signal_emit_count(_cs, "finished") == 0:
		await get_tree().process_frame
		steps += 1
		if _cs.is_waiting():
			spoken += 1
			_cs.advance()
			_cs.advance()
	assert_eq(spoken, 2)
	assert_signal_emit_count(_cs, "finished", 1)

# 같은 시각의 say 두 개: 트랙 둘이 정확히 0.1 에 키를 가져 같은 프레임에 불린다. 둘 다 순서대로, 한 번에 말풍선 하나
func test_two_says_in_one_frame_are_both_spoken() -> void:
	_build(0.3)
	_add_say_track([[0.1, "L1"]])
	_add_say_track([[0.1, "L4"]])
	_cs._player.stop()
	_cs._player.play(Cutscene.ANIM)
	var layer: Node = _cs.get_node("%BubbleLayer")
	var seen: Array[String] = []
	var steps := 0
	while steps < 200 and not _cs.is_waiting():
		await get_tree().process_frame
		steps += 1
	watch_signals(_cs)
	while steps < 400 and get_signal_emit_count(_cs, "finished") == 0:
		if _cs.is_waiting():
			seen.append(_cs._bubble._text_label.text)
			_cs._bubble.finish_typing()
			_cs.advance()
		await get_tree().process_frame
		steps += 1
		var open := 0
		for c in layer.get_children():
			if not c.is_queued_for_deletion():
				open += 1
		assert_lte(open, 1, "말풍선은 한 번에 하나")
	assert_eq(seen.size(), 2, "두 줄 모두 한 번씩")
	if seen.size() == 2:
		assert_eq(seen[0], "L1")
		assert_eq(seen[1], "L4")
	assert_signal_emit_count(_cs, "finished", 1)

# 끝 시각의 say: 지연 pause 사이에 animation_finished 가 와도 마지막 advance 까지 기다린다
func test_say_at_very_end_still_waits_for_advance() -> void:
	_build(0.2)
	_add_say_track([[0.2, "L1"]])
	_cs._player.stop()
	_cs._player.play(Cutscene.ANIM)
	watch_signals(_cs)
	var steps := 0
	while steps < 200 and not _cs.is_waiting():
		await get_tree().process_frame
		steps += 1
	for i in 5:
		await get_tree().process_frame
	assert_signal_emit_count(_cs, "finished", 0)
	assert_true(_cs.is_waiting())
	_cs.advance()
	_cs.advance()
	assert_signal_emit_count(_cs, "finished", 1)

# 프레임이 say 키 시각에 정확히 멈추면 재개할 때 같은 키가 다시 불린다 → 같은 줄이 끝없이 반복되면 안 된다
func test_resume_exactly_on_key_does_not_repeat_line() -> void:
	_build(0.5)
	_add_say_track([[0.25, "L1"]])
	_cs._player.stop()
	_cs._player.play(Cutscene.ANIM)
	_cs._player.seek(0.0, true)
	_cs._player.advance(0.25)
	assert_true(_cs.is_waiting())
	await get_tree().process_frame
	assert_eq(_cs._player.current_animation_position, 0.25)
	_cs.advance()
	_cs.advance()
	_cs._player.advance(0.0)
	assert_false(_cs.is_waiting(), "같은 줄이 다시 뜨지 않음")
	await wait_for_signal(_cs.finished, 2.0)
	assert_true(_cs._finished_emitted)

# --- 숨기기·자동·기록·건너뛰기 ---

func test_auto_advances_after_line_is_shown() -> void:
	_build()
	_cs.auto_delay = 0.5
	_cs.auto_delay_per_char = 0.0
	_cs.set_auto(true)
	_cs.say("L1")
	_cs._process(1.0)
	assert_true(_cs.is_waiting(), "찍는 중에는 넘기지 않음")
	_bubble().finish_typing()
	_cs._process(0.3)
	assert_true(_cs.is_waiting())
	_cs._process(0.3)
	assert_false(_cs.is_waiting())

func test_auto_off_never_advances() -> void:
	_build()
	_cs.say("L1")
	_bubble().finish_typing()
	_cs._process(100.0)
	assert_true(_cs.is_waiting())

func test_hidden_ui_stops_auto_and_first_click_only_restores() -> void:
	_build()
	_cs.set_auto(true)
	_cs.say("L1")
	_bubble().finish_typing()
	_cs.set_ui_hidden(true)
	assert_false(_cs.get_node("%BubbleLayer").visible)
	_cs._process(100.0)
	assert_true(_cs.is_waiting(), "숨긴 동안은 넘기지 않음")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	_cs._unhandled_input(click)
	assert_false(_cs.is_ui_hidden())
	assert_true(_cs.get_node("%BubbleLayer").visible)
	assert_true(_cs.is_waiting(), "되돌리는 클릭은 대사를 넘기지 않음")

func test_history_keeps_spoken_lines_in_order() -> void:
	_build()
	_cs.say("L3")
	_cs.advance()
	_cs.advance()
	_cs.say("NOPE")
	_cs.say("L4")
	assert_eq(_cs.history().size(), 2)
	assert_eq(_cs.history()[0], {"name": "ghost", "text": "L3"})
	assert_eq(_cs.history()[1]["text"], "L4")

func test_skip_finishes_once_and_drops_queued_lines() -> void:
	_build()
	watch_signals(_cs)
	_cs.say("L1")
	_cs.say("L4")
	_cs.skip()
	_cs.skip()
	await get_tree().process_frame
	assert_signal_emit_count(_cs, "finished", 1)
	assert_false(_cs.is_waiting())
	assert_null(_bubble())
	assert_false(_cs.get_node("%AnimationPlayer").is_playing())

# 같은 화자의 배우가 둘이면 보이는 쪽 머리 위에 (배경에 그려진 인물용 배우)
func test_visible_actor_wins_over_hidden_one() -> void:
	_build()
	var other := CutsceneActor.new()
	other.speaker_id = "kid_a"
	other.position = Vector2(800, 600)
	_cs.add_child(other)
	_actor.hide()
	_cs.say("L1")
	assert_almost_eq(_cs.last_anchor, other.head_screen_position(), Vector2(0.5, 0.5))
