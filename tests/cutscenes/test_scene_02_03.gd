extends GutTest
# 튜토리얼 씬 2(첫 사무소)·씬 3(기차): 대사가 표·타임라인에 순서대로 다 있고, 화자마다 배우·SpeakerData 가 있고,
# 끝나면 (다음 씬이 아니라) 사무소로 돌아가고, {player_name} 이 이름으로 바뀐다.

const SCENES := [
	["res://Scenes/cutscenes/scene_02_first_office.tscn", "S02", 19, "res://Scenes/ui/office_screen/office_screen.tscn"],
	["res://Scenes/cutscenes/scene_03_train.tscn", "S03", 14, "res://Scenes/ui/office_screen/office_screen.tscn"],
]

var _old_locale := ""

func before_each() -> void:
	_old_locale = TranslationServer.get_locale()

func after_each() -> void:
	TranslationServer.set_locale(_old_locale)

func _keys(prefix: String, count: int) -> Array[String]:
	var out: Array[String] = []
	for i in range(1, count + 1):
		out.append("%s_%03d" % [prefix, i])
	return out

func _said(cs: Cutscene) -> Array[String]:
	var found := []
	var anim := (cs.get_node("%AnimationPlayer") as AnimationPlayer).get_animation(Cutscene.ANIM)
	for t in anim.get_track_count():
		if anim.track_get_type(t) == Animation.TYPE_METHOD:
			for k in anim.track_get_key_count(t):
				if anim.method_track_get_name(t, k) == &"say":
					found.append([anim.track_get_key_time(t, k), anim.method_track_get_params(t, k)[0]])
	found.sort_custom(func(a, b): return a[0] < b[0])
	var out: Array[String] = []
	for f in found:
		out.append(f[1])
	return out

func test_lines_speakers_and_next_scene() -> void:
	for s in SCENES:
		var cs := (load(s[0]) as PackedScene).instantiate() as Cutscene
		assert_not_null(cs, s[0])
		if cs == null:
			continue
		var keys := _keys(s[1], s[2])
		var table := DialogueTable.load_csv(cs.dialogue_csv)
		assert_eq(_said(cs), keys, "say 키 순서")
		assert_false(table.has_line("%s_%03d" % [s[1], s[2] + 1]), "표의 줄 수")
		assert_eq(cs.next_scene, s[3])
		assert_true(ResourceLoader.exists(cs.next_scene))
		var actors := {}
		for a in cs.find_children("*", "CutsceneActor", true, false):
			actors[(a as CutsceneActor).speaker_id] = true
		for key in keys:
			var sp := table.speaker_of(key)
			assert_true(actors.has(sp), "배우 없음: %s" % sp)
			assert_not_null(SpeakerData.find(SpeakerData.DIR, sp), "SpeakerData 없음: %s" % sp)
		cs.free()

# 모든 트랙이 씬 안의 진짜 노드를 가리킨다 (이름을 바꾸면 조용히 안 움직이는 것 방지)
func test_tracks_point_to_existing_nodes() -> void:
	for s in SCENES:
		var cs := (load(s[0]) as PackedScene).instantiate() as Cutscene
		var anim := (cs.get_node("%AnimationPlayer") as AnimationPlayer).get_animation(Cutscene.ANIM)
		for t in anim.get_track_count():
			var path := NodePath(anim.track_get_path(t).get_concatenated_names())
			assert_true(cs.has_node(path), "%s: %s" % [s[1], path])
		cs.free()

func test_names_and_text_in_both_languages() -> void:
	for locale in ["ko", "en"]:
		TranslationServer.set_locale(locale)
		for id in ["hero", "kid_a", "kid_b", "holt", "brandt", "ines"]:
			var key := SpeakerData.find(SpeakerData.DIR, id).name_key
			assert_ne(tr(key), key, "%s 이름 %s" % [id, locale])
		for s in SCENES:
			for key in _keys(s[1], s[2]):
				assert_ne(tr(key), key, "%s %s" % [key, locale])

func test_player_name_is_filled_in() -> void:
	var cs := Cutscene.new()
	for locale in ["ko", "en"]:
		TranslationServer.set_locale(locale)
		assert_string_contains(tr("S02_003"), Cutscene.PLAYER_NAME_TAG)
		var line := cs.line_text("S02_003")
		assert_string_contains(line, tr("NAME_HERO"))
		assert_false(line.contains("{"), line)
	cs.free()
