extends GutTest
# 에너지 쉴드 이펙트 부품 (2026-12-28): 얻을 때 0.8초, 막을 때 0.25초, 유닛 크기에 맞춘 막, 끝나면 스스로 지워짐

const SCENE := "res://Scenes/performances/shield_effect.tscn"


func _fx() -> ShieldEffect:
	return add_child_autofree(load(SCENE).instantiate())

func _param(fx: ShieldEffect, n: String) -> Variant:
	return (fx.get_node("%Panel").material as ShaderMaterial).get_shader_parameter(n)


func test_times():
	var fx := _fx()
	assert_eq(fx.gain_time, 0.8)
	assert_eq(fx.block_time, 0.25)

func test_gain_and_block_free_themselves():
	var a: ShieldEffect = load(SCENE).instantiate()
	add_child(a)
	a.play_gain(Vector2(130, 300))
	await wait_seconds(0.5)
	assert_true(is_instance_valid(a), "0.8초 전에는 남아 있다")
	await wait_seconds(0.5)
	assert_false(is_instance_valid(a))
	var b: ShieldEffect = load(SCENE).instantiate()
	add_child(b)
	b.play_block(Vector2(130, 300), 1.0)
	await wait_seconds(0.45)
	assert_false(is_instance_valid(b))

func test_panel_covers_body_and_is_centered():
	var fx := _fx()
	fx.play_gain(Vector2(400, 360))
	var p: Control = fx.get_node("%Panel")
	assert_gt(p.size.x, 400.0)
	assert_gt(p.size.y, 360.0)
	assert_almost_eq(p.position + p.size / 2.0, Vector2.ZERO, Vector2(0.01, 0.01))

func test_block_side_and_mode():
	var fx := _fx()
	fx.play_block(Vector2(130, 300), -1.0)
	assert_eq(_param(fx, "side"), -1.0)
	assert_eq(_param(fx, "blocking"), true)

func test_two_effects_do_not_share_material():
	var a := _fx()
	var b := _fx()
	a.play_block(Vector2(130, 300), -1.0)
	b.play_block(Vector2(130, 300), 1.0)
	assert_eq(_param(a, "side"), -1.0)
