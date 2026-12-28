extends GutTest
# 홍연 궁극기 핏빛 비 연출 씬과 연결

const SCENE := "res://Scenes/performances/hongyeon/hongyeon_blood_rain.tscn"
const UNIT := "res://entities/units/hongyeon/hongyeon.tres"
const BACKGROUNDS := ["blue_palace", "castle", "factory_town", "mines", "mountain_shrine", "neon_city", "purple_room", "village_square"]

var anim: Animation

func before_each():
	var p: Node = load(SCENE).instantiate()
	anim = p.get_node("AnimationPlayer").get_animation("perform")
	p.free()

func _track(path: String) -> int:
	return anim.find_track(NodePath(path), Animation.TYPE_VALUE)

func test_linked_to_unit():
	assert_eq((load(UNIT) as UnitData).ultimate_performance, load(SCENE))

func test_ult_frames_match_emission():
	var u: UnitData = load(UNIT)
	for f: SpriteFrames in [u.battle_frames, u.battle_emission_frames]:
		assert_eq(f.get_frame_count("ult"), 12)
		assert_false(f.get_animation_loop("ult"))
	for i in 12:
		assert_eq(u.battle_frames.get_frame_duration("ult", i), u.battle_emission_frames.get_frame_duration("ult", i))

func test_frame_keys_match_frame_durations():
	var f: SpriteFrames = (load(UNIT) as UnitData).battle_frames
	var t := _track("Actor:frame")
	var at := 0.30
	for i in 11:
		var key := anim.track_find_key(t, at, Animation.FIND_MODE_APPROX)
		assert_ne(key, -1, "%d번 장 %.2f초" % [i + 1, at])
		assert_eq(anim.track_get_key_value(t, key), i)
		at += f.get_frame_duration("ult", i) / f.get_animation_speed("ult")

func test_starts_blurred_and_ends_clear():
	var t := _track("Focus:amount")
	assert_eq(anim.value_track_interpolate(t, 0.0), 0.0)
	assert_almost_eq(float(anim.value_track_interpolate(t, 0.4)), 1.0, 0.01)
	assert_almost_eq(float(anim.value_track_interpolate(t, anim.length)), 0.0, 0.01)

func test_effects_follow_time():
	for path in ["BloodRain:time", "BloodShot:time"]:
		var t := _track(path)
		assert_almost_eq(float(anim.value_track_interpolate(t, 2.0)), 2.0, 0.001, path)

func test_rain_stays_after_performance():
	var p: CardPerformance = load(SCENE).instantiate()
	add_child_autofree(p)
	assert_true(p.get_node(p.stay) is BloodRain)

func test_every_background_has_floor():
	for b in BACKGROUNDS:
		var bg: Node = load("res://Scenes/backgrounds/%s.tscn" % b).instantiate()
		var area := bg.get_node_or_null("FloorArea") as Polygon2D
		assert_not_null(area, b)
		if area:
			assert_true(area.is_in_group(BloodRain.FLOOR_GROUP), b)
			assert_false(area.visible, b)
		bg.free()

# 핏빛 비는 날씨를 바꾸는 것이라, 첫 방울 전에 원래 날씨가 다 걷혀야 한다
func test_old_weather_clears_before_first_drop():
	var rain: BloodRain = load("res://Scenes/performances/blood_rain.tscn").instantiate()
	var found := false
	for t in anim.get_track_count():
		if anim.track_get_type(t) != Animation.TYPE_METHOD:
			continue
		for k in anim.track_get_key_count(t):
			if anim.method_track_get_name(t, k) == &"clear_weather":
				found = true
				assert_lt(anim.track_get_key_time(t, k) + float(anim.method_track_get_params(t, k)[0]), rain.drop_time)
	assert_true(found)
	rain.free()
