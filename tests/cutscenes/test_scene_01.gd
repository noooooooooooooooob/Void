extends GutTest
# 씬 1 고아원 컷신: 씬이 열리고, 대사 22줄이 표와 타임라인 say 키에 모두 있고, 화자마다 배우·SpeakerData 가 있다.

const SCENE := "res://Scenes/cutscenes/scene_01_orphanage.tscn"
const COUNT := 22

func _keys() -> Array[String]:
	var out: Array[String] = []
	for i in range(1, COUNT + 1):
		out.append("S01_%03d" % i)
	return out

func _say_keys(anim: Animation) -> Array[String]:
	var out: Array[String] = []
	for t in anim.get_track_count():
		if anim.track_get_type(t) != Animation.TYPE_METHOD:
			continue
		for k in anim.track_get_key_count(t):
			if anim.method_track_get_name(t, k) == &"say":
				out.append(anim.method_track_get_params(t, k)[0])
	return out

func test_scene_opens() -> void:
	var cs := (load(SCENE) as PackedScene).instantiate() as Cutscene
	assert_not_null(cs)
	assert_eq(cs.dialogue_csv, "res://dialogue/scene_01.csv")
	assert_eq(cs.next_scene, "res://Scenes/ui/office_screen/office_screen.tscn")
	assert_true(FileAccess.file_exists(cs.next_scene))
	cs.free()

func test_all_keys_in_table_and_timeline_in_order() -> void:
	var cs := (load(SCENE) as PackedScene).instantiate() as Cutscene
	var table := DialogueTable.load_csv(cs.dialogue_csv)
	var anim := cs.get_node("%AnimationPlayer").get_animation(Cutscene.ANIM) as Animation
	var said := _say_keys(anim)
	for key in _keys():
		assert_true(table.has_line(key), "표에 없음: %s" % key)
		assert_true(said.has(key), "say 키 없음: %s" % key)
	assert_eq(said.size(), COUNT, "say 키 개수")
	var sorted := said.duplicate()
	sorted.sort()
	assert_eq(said, _keys(), "say 키 순서")
	cs.free()

func test_every_speaker_has_actor_and_data() -> void:
	var cs := (load(SCENE) as PackedScene).instantiate() as Cutscene
	var table := DialogueTable.load_csv(cs.dialogue_csv)
	var actors := {}
	for a in cs.find_children("*", "CutsceneActor", true, false):
		actors[(a as CutsceneActor).speaker_id] = true
	for key in _keys():
		var sp := table.speaker_of(key)
		assert_true(actors.has(sp), "배우 없음: %s" % sp)
		assert_not_null(SpeakerData.find(SpeakerData.DIR, sp), "SpeakerData 없음: %s" % sp)
	cs.free()

func test_translations_registered() -> void:
	var list: PackedStringArray = ProjectSettings.get_setting("internationalization/locale/translations")
	assert_true(list.has("res://dialogue/scene_01.ko.translation"))
	# en 열이 통째로 비어 있으면 Godot 이 en 번역 파일을 만들지 않는다 (한국어 fallback 으로 보임)
	assert_true(list.has("res://dialogue/names.ko.translation"))

# say 키 트랙은 마지막이어야 한다: 말하는 중 pause 가 트랙 캐시를 비워, 뒤 트랙이 있으면 엔진이 죽는다 (실제 실행에서 확인)
func test_say_track_is_last() -> void:
	var cs := (load(SCENE) as PackedScene).instantiate() as Cutscene
	var anim := cs.get_node("%AnimationPlayer").get_animation(Cutscene.ANIM) as Animation
	var last := anim.get_track_count() - 1
	assert_eq(anim.track_get_type(last), Animation.TYPE_METHOD)
	for t in last:
		assert_ne(anim.track_get_type(t), Animation.TYPE_METHOD, "method 트랙은 하나, 마지막에")
	cs.free()
