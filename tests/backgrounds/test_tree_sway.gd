extends GutTest
# 산 신사 나무 흔들림 (TreeSway, 설계 2026-12-23-tree-sway-design.md)

const ART := "res://Art/backgrounds/battle/mountain_shrine/mountain_shrine_4_terrace"

var bg: Control
var tree: TreeSway


func before_each():
	bg = load("res://Scenes/backgrounds/mountain_shrine.tscn").instantiate()
	add_child_autofree(bg)
	tree = bg.get_node("Terrace/TreeSway")
	tree.set_process(false)


func _param(path: String, key: StringName):
	return (bg.get_node(path).material as ShaderMaterial).get_shader_parameter(key)


func test_chosen_values():
	assert_almost_eq(tree.branch, 1.5, 0.001, "사용자 결정: 바람마다 살짝")
	assert_eq(tree.leaves, 1.0)
	assert_not_null(tree.leaf_map)


# 바람 한 번: 밀렸다가 작게 되돌며 멎는다. 계속 흔들리지 않는다
func test_one_puff_pushes_then_settles():
	var at := func(t: float) -> float: return TreeSway.swing(PackedVector2Array([Vector2(t, 1.0)]))
	assert_eq(at.call(0.0), 0.0)
	assert_eq(at.call(-1.0), 0.0, "아직 안 분 바람")
	assert_gt(at.call(0.7), 0.7, "먼저 한쪽으로 밀리고")
	assert_lt(at.call(1.9), -0.1, "작게 되돌아왔다가")
	assert_gt(at.call(1.9), -0.5)
	for t in [4.0, 5.0, 8.0]:
		assert_almost_eq(at.call(t), 0.0, 0.05, "%s초 뒤엔 멎는다" % t)


func test_puffs_vary_and_never_push_too_far():
	var powers := {}
	var most := 0.0
	var last := TreeSway.swing(TreeSway.puffs(0.0, 3.8))
	for i in range(1, 18000):  # 10분, 1/30초씩
		var list := TreeSway.puffs(i / 30.0, 3.8)
		var now := TreeSway.swing(list)
		most = maxf(most, absf(now))
		if absf(now - last) > 0.2:  # 가장 빠를 때도 한 장에 0.13 (그림 픽셀 0.2)
			fail_test("%.2f초에 갑자기 튄다" % (i / 30.0))
			return
		last = now
		powers[snappedf(list[1].y, 0.01)] = true
	assert_lt(most, 1.4)
	assert_gt(powers.size(), 10, "세기가 매번 다르다")


# 가지에 걸린 줄과 바닥 그림자도 같은 만큼. 나무와 상관없는 천은 그대로
func test_ropes_and_shadow_follow_the_branch():
	tree._time = 9.0
	tree.update()
	var turn: float = _param("Terrace", &"tree_turn")
	assert_almost_eq(turn, 1.5 * TreeSway.swing(TreeSway.puffs(9.0, 3.8)), 0.0001)
	assert_eq(_param("Terrace/TreeRopes", &"tree_turn"), turn)
	assert_eq(_param("Terrace/PropShadow", &"tree_turn"), turn)
	for n in ["FlagLeft", "FlagMiddle", "FlagRight", "ToriiCloth", "ToriiTassels"]:
		assert_true(_param("Terrace/" + n, &"tree_turn") in [null, 0.0], n)


func test_can_be_turned_off():
	tree.branch = 0.0
	tree.leaves = 0.0
	tree._time = 9.0
	tree.update()
	assert_eq(_param("Terrace", &"tree_turn"), 0.0)
	assert_eq(_param("Terrace", &"leaf_amount"), 0.0)
	tree.leaves = 1.0
	tree.leaf_map = null
	tree.update()
	assert_eq(_param("Terrace", &"leaf_amount"), 0.0, "지도가 없으면 잎은 안 움직인다")


# 잎 지도: 그림이 있는 곳에만, 굵은 줄기·토리이·바닥엔 없음
func test_leaf_map_marks_only_leaves():
	var art := (load(ART + "_no_cloth.png") as Texture2D).get_image()
	var map := (load(ART + "_leaves.png") as Texture2D).get_image()
	assert_eq(map.get_size(), art.get_size())
	var count := 0
	for y in map.get_height():
		for x in map.get_width():
			if map.get_pixel(x, y).b > 0.5:
				count += 1
				if art.get_pixel(x, y).a == 0.0 or x >= 350 or y >= 92:
					fail_test("잎이 아닌 곳 (%d, %d)" % [x, y])
					return
	assert_between(count, 4000, 8000)
	for at in [Vector2i(100, 30), Vector2i(70, 60), Vector2i(210, 68)]:
		assert_eq(map.get_pixelv(at).b, 0.0, "줄기·가지 %s" % at)
