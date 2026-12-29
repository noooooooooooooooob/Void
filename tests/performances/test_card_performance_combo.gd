extends GutTest
# 연타 연출 (본능의 발톱 2026-12-28): combo_start → 가운데 구간을 번갈아 (횟수 − 1)번 → combo_finish

const PerfBuild := preload("res://tests/performances/test_card_performance.gd")

# names: 넣을 구간 → 길이. 구간마다 절반에 hit (start 제외), finish 는 hit 와 같은 시각에 show_results
static func build(names := {&"combo_start": 0.1, &"combo_1": 0.18, &"combo_2": 0.18, &"combo_finish": 0.2}) -> CardPerformance:
	var p: CardPerformance = PerfBuild.build([], 0.1)
	var lib: AnimationLibrary = p.get_node("AnimationPlayer").get_animation_library(&"")
	lib.remove_animation(&"perform")
	for n in names:
		var a := Animation.new()
		a.length = names[n]
		var t := a.add_track(Animation.TYPE_METHOD)
		a.track_set_path(t, NodePath("."))
		if n != &"combo_start":
			a.track_insert_key(t, a.length * 0.5, {"method": &"hit", "args": []})
		if n == &"combo_finish":
			var r := a.add_track(Animation.TYPE_METHOD)
			a.track_set_path(r, NodePath("."))
			a.track_insert_key(r, a.length * 0.5, {"method": &"show_results", "args": []})
		lib.add_animation(n, a)
	return p

var clips: Array = []
var hits: Array = []

func _play(p: CardPerformance, n: int) -> float:
	add_child_autofree(p)
	clips = []
	hits = []
	p.get_node("AnimationPlayer").animation_started.connect(func(a): clips.append(String(a)))
	p.hit_reached.connect(func(): hits.append([p.hit_index, p.is_last_hit()]))
	var from := Time.get_ticks_msec()
	p.play(null, null, n)
	await wait_for_signal(p.done, 3.0)
	assert_signal_emitted(p, "done")
	return (Time.get_ticks_msec() - from) / 1000.0

func _run(n: int, p := build()) -> float:
	watch_signals(p)
	return await _play(p, n)


func test_one_hit_goes_straight_to_finish():
	await _run(1)
	assert_eq(clips, ["combo_start", "combo_finish"])
	assert_eq(hits, [[0, true]])

func test_middle_clips_alternate():
	await _run(5)
	assert_eq(clips, ["combo_start", "combo_1", "combo_2", "combo_1", "combo_2", "combo_finish"])
	assert_eq(hits, [[0, false], [1, false], [2, false], [3, false], [4, true]])

func test_zero_hits_plays_like_one():
	await _run(0)
	assert_eq(clips, ["combo_start", "combo_finish"])

func test_missing_middle_clips_still_ends():
	await _run(4, build({&"combo_start": 0.1, &"combo_finish": 0.2}))
	assert_eq(clips, ["combo_start", "combo_finish"])

func test_hit_time_shrinks_from_first_to_last():
	var p := build()
	autofree(p)
	assert_eq(p.combo_first_time, 0.18)
	assert_eq(p.combo_last_time, 0.12)
	assert_almost_eq(p.combo_time(0, 5), 0.18, 0.001)
	assert_almost_eq(p.combo_time(3, 5), 0.12, 0.001)
	assert_almost_eq(p.combo_time(0, 2), 0.18, 0.001, "가운데 한 번이면 첫 간격")

func test_total_time_follows_hit_times():
	# 0.1 + (0.18 + 0.16 + 0.14 + 0.12) + 0.2 = 0.9
	assert_almost_eq(await _run(5), 0.9, 0.15)

func test_combo_speed_survives_hitstop():
	var p := build()
	add_child_autofree(p)
	p.play(null, null, 6)
	await wait_until(func(): return p.hit_index == 3, 2.0)
	var ap: AnimationPlayer = p.get_node("AnimationPlayer")
	var before := ap.get_playing_speed()
	p.set_paused(true)
	p.set_paused(false)
	assert_almost_eq(ap.get_playing_speed(), before, 0.001)
	assert_gt(before, 1.0)

func test_single_perform_is_not_combo():
	var p: CardPerformance = PerfBuild.build([[0.05, "hit", []]], 0.1)
	watch_signals(p)
	assert_false(p.is_combo())
	await _play(p, 5)
	assert_eq(clips, ["perform"])
	assert_eq(hits, [[0, true]])
