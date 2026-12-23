extends GutTest
# 공중 입자(AirParticles): 신사 정원 낮 단풍잎·밤 반딧불. 시각에 따라 나타나고 사라진다 (설계 2026-12-23-air-particles-design.md)

const GARDEN := "res://Scenes/backgrounds/shrine_garden.tscn"

var bg: Control
var mood: BattleMood
var leaves: AirParticles
var flies: AirParticles


func before_each():
	bg = load(GARDEN).instantiate()
	add_child_autofree(bg)
	mood = bg.get_node("BattleMood")
	mood.time_flows = false
	leaves = bg.get_node("FallingLeaves")
	flies = bg.get_node("Fireflies")


func _at(hour: float) -> void:
	mood.time_of_day = hour
	leaves._process(0.0)
	flies._process(0.0)


func _param(p: AirParticles, layer: String, key: StringName):
	return ((p.get_node(layer) as CanvasItem).material as ShaderMaterial).get_shader_parameter(key)


func test_garden_amounts():
	assert_almost_eq(leaves.amount, 0.4, 0.001, "사용자 결정")
	assert_almost_eq(flies.amount, 0.4, 0.001, "사용자 결정")


func test_fireflies_are_white():
	assert_eq(flies.color, Color.WHITE, "사용자 결정")
	assert_eq(flies.shade_color, Color.WHITE)


func test_leaves_by_day_fireflies_by_night():
	_at(10.0)
	assert_true(leaves.visible)
	assert_false(flies.visible)
	assert_almost_eq(_param(leaves, "Far", &"density"), 0.4, 0.001)
	_at(23.0)
	assert_false(leaves.visible)
	assert_true(flies.visible)
	assert_almost_eq(_param(flies, "Near", &"density"), 0.4, 0.001)
	_at(2.0)
	assert_true(flies.visible, "자정을 넘어도 이어진다")


func test_dusk_fades_gradually():
	_at(18.2)
	var before: float = _param(leaves, "Far", &"density")
	assert_between(before, 0.01, 0.39)
	_at(18.6)
	assert_lt(_param(leaves, "Far", &"density"), before)


func test_hour_strength():
	assert_eq(AirParticles.hour_strength(12.0, 5.0, 19.0, 1.5), 1.0)
	assert_eq(AirParticles.hour_strength(20.0, 5.0, 19.0, 1.5), 0.0)
	assert_almost_eq(AirParticles.hour_strength(5.75, 5.0, 19.0, 1.5), 0.5, 0.001)
	assert_eq(AirParticles.hour_strength(0.0, 18.5, 5.0, 1.5), 1.0, "자정을 넘는 시간대")
	assert_eq(AirParticles.hour_strength(3.0, 0.0, 0.0, 1.5), 1.0, "시작 = 끝이면 하루 종일")
	assert_eq(AirParticles.hour_strength(5.0, 5.0, 19.0, 0.0), 1.0, "페이드 0 이면 바로")


func test_amount_and_colors_reach_both_layers():
	_at(10.0)
	leaves.amount = 0.8
	leaves.color = Color.BLUE
	leaves.shade_color = Color.BLACK
	for layer in ["Far", "Near"]:
		assert_almost_eq(_param(leaves, layer, &"density"), 0.8, 0.001)
		assert_eq(_param(leaves, layer, &"light"), Color.BLUE)
		assert_eq(_param(leaves, layer, &"dark"), Color.BLACK)
	leaves.amount = 0.0
	assert_false(leaves.visible)


func test_works_without_mood():
	var part: AirParticles = load("res://Scenes/backgrounds/parts/fireflies.tscn").instantiate()
	add_child_autofree(part)
	assert_true(part.visible, "시간대가 없는 배경에선 늘 보인다")


func test_layers_sit_behind_and_in_front_of_units_and_ignore_mouse():
	for p in [leaves, flies]:
		assert_eq((p.get_node("Far") as CanvasItem).z_index, 0)
		assert_eq((p.get_node("Near") as CanvasItem).z_index, 3)
		for c in [p, p.get_node("Far"), p.get_node("Near")]:
			assert_eq((c as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE)


# 산 신사: 단풍잎은 비가 셀수록 준다 (젖은 잎은 덜 날린다)
func test_shrine_leaves_thin_out_in_rain():
	var shrine: Control = load("res://Scenes/backgrounds/mountain_shrine.tscn").instantiate()
	add_child_autofree(shrine)
	var m: BattleMood = shrine.get_node("BattleMood")
	m.time_flows = false
	m.time_of_day = 10.0
	var part: AirParticles = shrine.get_node("FallingLeaves")
	var rain: Rain = shrine.get_node("Rain")
	assert_almost_eq(part.amount, 0.4, 0.001)
	assert_almost_eq(part.rain_cut, 0.5, 0.001)
	for pair in [[0.0, 0.4], [0.25, 0.3], [0.5, 0.2], [1.0, 0.2]]:
		rain.amount = pair[0]
		part._process(0.0)
		assert_almost_eq(_param(part, "Far", &"density"), pair[1], 0.001, "비 %s" % pair[0])


# 산 신사 반딧불 (정원 의뢰도 이 배경을 쓴다): 맑은 밤에만. 산 신사 의뢰의 비(0.3)에서는 안 나온다
func test_shrine_fireflies_only_on_clear_nights():
	var shrine: Control = load("res://Scenes/backgrounds/mountain_shrine.tscn").instantiate()
	add_child_autofree(shrine)
	var m: BattleMood = shrine.get_node("BattleMood")
	m.time_flows = false
	var part: AirParticles = shrine.get_node("Fireflies")
	var rain: Rain = shrine.get_node("Rain")
	assert_eq(part.color, Color.WHITE)
	for c in [[23.0, 0.0, true], [23.0, 0.3, false], [23.0, 1.0, false], [10.0, 0.0, false]]:
		m.time_of_day = c[0]
		rain.amount = c[1]
		part._process(0.0)
		assert_eq(part.visible, c[2], "%s시, 비 %s" % [c[0], c[1]])
		assert_gte(_param(part, "Far", &"density"), 0.0)
