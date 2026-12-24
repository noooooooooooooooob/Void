extends GutTest
# 산 신사 새 떼(산 뒤·산 앞 번갈아)와 바닥 낙엽 반응 (2026-12-25)

const SCENE := "res://Scenes/backgrounds/mountain_shrine.tscn"

var bg: Control

func before_each():
	bg = load(SCENE).instantiate()
	add_child_autofree(bg)
	bg.get_node("BattleMood").time_flows = false
	bg.get_node("BattleMood").time_of_day = 11.0
	bg.get_node("Rain").amount = 0.0

func _far() -> BirdFlock:
	return bg.get_node("BirdsFar")

func _near() -> BirdFlock:
	return bg.get_node("Birds")

func test_order_behind_and_in_front_of_peaks():
	assert_lt(_far().get_index(), bg.get_node("Peaks").get_index())
	assert_gt(_near().get_index(), bg.get_node("CloudsFar").get_index())
	assert_lt(_near().get_index(), bg.get_node("Clouds").get_index())
	assert_lt(bg.get_node("GroundLeaves").get_index(), bg.get_node("Ally Board").get_index())

func test_flocks_take_turns():
	assert_true(_far().my_turn)
	assert_false(_near().my_turn)
	for pair in [[_far(), _near()], [_near(), _far()]]:
		pair[0]._process(1000.0)   # 쉬는 시간이 끝나 날아오름
		assert_between(pair[0].birds.size(), 5, 8)
		pair[1]._process(1000.0)
		assert_eq(pair[1].birds.size(), 0, "차례가 아니면 안 난다")
		pair[0]._process(1000.0)   # 화면을 벗어남
		assert_eq(pair[0].birds.size(), 0)
		assert_false(pair[0].my_turn)
		assert_true(pair[1].my_turn)

func test_birds_only_in_clear_daytime():
	assert_true(_far().can_fly())
	bg.get_node("Rain").amount = 0.3
	assert_false(_far().can_fly())
	bg.get_node("Rain").amount = 0.0
	bg.get_node("BattleMood").time_of_day = 22.0
	assert_false(_far().can_fly())
	_far()._process(1000.0)
	assert_eq(_far().birds.size(), 0)

func test_leaves_rise_and_disappear():
	var gl: GroundLeaves = bg.get_node("GroundLeaves")
	gl.kick(Vector2(900, 700), Vector2.RIGHT, 1.0)
	assert_eq(gl.leaves.size(), 14)
	gl._process(0.1)
	assert_gt(gl.leaves[0].up, 0.0)
	for i in 100:
		gl._process(0.1)
	assert_eq(gl.leaves.size(), 0)

func test_wet_leaves_kick_less_and_count_is_capped():
	var gl: GroundLeaves = bg.get_node("GroundLeaves")
	bg.get_node("Rain").amount = 1.0
	gl.kick(Vector2(900, 700), Vector2.RIGHT, 1.0)
	assert_lt(gl.leaves.size(), 14)
	bg.get_node("Rain").amount = 0.0
	for i in 20:
		gl.kick(Vector2(900, 700), Vector2.RIGHT, 1.0)
	assert_eq(gl.leaves.size(), GroundLeaves.LIMIT)
