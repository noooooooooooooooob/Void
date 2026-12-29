extends GutTest
# 카드 연출의 발광 겹침 그림 (2026-12-21): 홍연 연출 씬 Actor 아래 Emission, play 가 행위자의 발광 묶음을 넣는다

const SCENES := [
	"res://Scenes/performances/hongyeon/hongyeon_harqui.tscn",
	"res://Scenes/performances/hongyeon/hongyeon_flykick.tscn",
	"res://Scenes/performances/hongyeon/hongyeon_mark.tscn",
	"res://Scenes/performances/hongyeon/hongyeon_wound.tscn",
	"res://Scenes/performances/hongyeon/hongyeon_rip.tscn",
	"res://Scenes/performances/hongyeon/hongyeon_drain.tscn",
	"res://Scenes/performances/hongyeon/hongyeon_yawn.tscn",
	"res://Scenes/performances/hongyeon/hongyeon_claws.tscn",
	"res://Scenes/performances/hongyeon/hongyeon_bloodlet.tscn",
	"res://Scenes/performances/hongyeon/hongyeon_frenzy.tscn",
	"res://Scenes/performances/hongyeon/hongyeon_awaken.tscn",
]


func _hong() -> UnitData:
	return load("res://entities/units/hongyeon/hongyeon.tres")


func _emission(p: CardPerformance) -> EmissionOverlay:
	return p.get_node_or_null(^"Actor/Emission") as EmissionOverlay


func test_scenes_have_emission_under_actor():
	for s in SCENES:
		var p: CardPerformance = load(s).instantiate()
		assert_not_null(_emission(p), s)
		p.free()


func test_play_sets_emission_frames():
	for s in SCENES:
		var p: CardPerformance = add_child_autofree(load(s).instantiate())
		p.play(_hong().battle_frames, _hong().battle_emission_frames)
		var e := _emission(p)
		if e == null:
			fail_test(s + " Emission 없음")
			continue
		assert_eq(e.sprite_frames, _hong().battle_emission_frames, s)
		assert_eq(e.animation, p.get_node("Actor").animation, s)
		assert_true(e.visible, s)


func test_play_without_emission_hides_it():
	var p: CardPerformance = add_child_autofree(load(SCENES[0]).instantiate())
	p.play(_hong().battle_frames)
	var e := _emission(p)
	assert_not_null(e)
	if e:
		assert_false(e.visible)


## 발광 노드가 없는 연출 씬(다른 캐릭터)에 발광 묶음을 넘겨도 문제없다
func test_scene_without_emission_node_ignores_it():
	var p: CardPerformance = add_child_autofree(load("res://Scenes/performances/bram_welburn/bram_stone_fist.tscn").instantiate())
	p.play(load("res://entities/units/bram_welburn/bram_frames.tres"), _hong().battle_emission_frames)
	assert_null(_emission(p))
