extends GutTest
# 한 번 재생하고 지워지는 이펙트 (2026-12-09) — 피격 불꽃 hit_spark.tscn

const SPARK := "res://Scenes/performances/hit_spark.tscn"

func test_spark_plays_from_first_frame_without_loop():
	var e: OneShotEffect = load(SPARK).instantiate()
	add_child_autofree(e)
	assert_true(e.is_playing())
	assert_eq(e.frame, 0)
	assert_false(e.sprite_frames.get_animation_loop(e.animation))
	assert_eq(e.sprite_frames.get_frame_count(e.animation), 8)

func test_freed_when_finished():
	var e: OneShotEffect = load(SPARK).instantiate()
	add_child(e)
	e.animation_finished.emit()
	await wait_physics_frames(2)
	assert_false(is_instance_valid(e))
