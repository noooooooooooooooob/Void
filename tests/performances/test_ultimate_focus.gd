extends GutTest
# 궁극기 공통 시작: 유닛만 빼고 배경·UI 를 흐리고 어둡게

const SCENE := "res://Scenes/performances/ultimate_focus.tscn"

var layer: CanvasLayer
var f: UltimateFocus

func before_each():
	layer = CanvasLayer.new()
	layer.add_to_group(UltimateFocus.UI_GROUP)
	layer.add_child(Label.new())
	add_child_autofree(layer)
	f = load(SCENE).instantiate()
	add_child_autofree(f)

func test_does_nothing_at_zero():
	assert_false(f.is_ui_grouped())
	assert_false(f.get_node("Veil").visible)

func test_groups_ui_only_while_on():
	f.amount = 0.5
	assert_true(f.is_ui_grouped())
	assert_true(f.get_node("Veil").visible)
	f.amount = 0.0
	assert_false(f.is_ui_grouped())

func test_leaving_tree_restores_ui():
	f.amount = 1.0
	remove_child(f)
	assert_false(f.is_ui_grouped())
	add_child(f)

func test_survives_ui_node_freed_meanwhile():
	f.amount = 1.0
	layer.get_child(0).free()
	f.amount = 0.0
	assert_false(f.is_ui_grouped())

func test_draws_below_units():
	assert_eq(f.z_index, -2, "연출 층(z 2)에서 배경 높이로")

func test_battle_screen_ui_is_in_group():
	var s: Node = load("res://Scenes/ui/battle_screen/battle_screen.tscn").instantiate()
	add_child_autofree(s)
	for n in ["UiLayer", "OverlayLayer"]:
		assert_true(s.get_node(n).is_in_group(UltimateFocus.UI_GROUP), n)
