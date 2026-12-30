extends GutTest
# 도장: 글을 도트로 찍는다. 글이 길어지면 도장도 커지고, 크기는 늘 점(3px) 격자에 맞는다.

const STAMP := preload("res://Scenes/ui/stamp/stamp.tscn")
const BIG := preload("res://Scenes/ui/stamp/stamp_big.tscn")
const ROUND := preload("res://Scenes/ui/stamp/stamp_round.tscn")
const GRADE := preload("res://Scenes/ui/stamp/stamp_grade.tscn")


func _stamp(scene: PackedScene, word: String) -> Stamp:
	var s: Stamp = scene.instantiate()
	s.word = word
	add_child_autofree(s)
	return s


func test_word_is_translated():
	var s := _stamp(STAMP, "UI_STAMP_ACCEPTED")
	assert_eq(tr(s.get_node("%Word").text), "수락함")


func test_square_stamps_grow_with_the_word():
	for scene in [STAMP, BIG]:
		var short := _stamp(scene, "가")
		var long := _stamp(scene, "가나다라마")
		await wait_physics_frames(2)
		assert_gt(long.size.x, short.size.x + 60.0, scene.resource_path.get_file())


func test_round_stamp_keeps_its_size_and_shrinks_the_word():
	var short := _stamp(ROUND, "급함")
	var long := _stamp(ROUND, "가나다라마바사")
	await wait_physics_frames(2)
	assert_eq(long.size, short.size)
	var inside: float = long.get_node("%Body").size.x
	assert_lte(long.get_node("%Word").get_minimum_size().x, inside, "글이 고리 밖으로 나가지 않는다")


func test_stamps_are_printed_in_dots():
	for scene in [STAMP, BIG, ROUND, GRADE]:
		var s := _stamp(scene, "수락함")
		await wait_physics_frames(2)
		assert_true(s.stretch)
		assert_eq(Vector2(s.get_node("View").size), s.size, "도트 하나를 3×3 번 재서 가는 획도 남긴다")
		assert_eq(fposmod(s.size.x, 3.0), 0.0)
		assert_eq(fposmod(s.size.y, 3.0), 0.0)
