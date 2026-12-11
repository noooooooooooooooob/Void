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
	assert_false(_cs.get_node("%AnimationPlayer").is_playing())
	assert_true(_cs.is_waiting())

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

func test_say_at_animation_end_still_finishes() -> void:
	_build(0.05)
	watch_signals(_cs)
	_cs.say("L1")
	# 애니메이션이 말하는 동안 끝에 닿아도 입력 전엔 끝나지 않고, 입력 뒤에 끝난다
	await get_tree().create_timer(0.2).timeout
	assert_signal_not_emitted(_cs, "finished")
	_cs.advance()
	_cs.advance()
	await wait_for_signal(_cs.finished, 1.0)
	assert_signal_emitted(_cs, "finished")
