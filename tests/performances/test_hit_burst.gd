extends GutTest
# 피격 불똥 (2026-12-09) — 맞은 대상 뒤쪽(공격 방향)으로 픽셀 불똥이 한 번 튐

const BURST := "res://Scenes/performances/hit_burst.tscn"

func _sparks(b: Node) -> CPUParticles2D:
	return b.get_node("Sparks")

func test_bursts_once_on_ready():
	var b: HitBurst = load(BURST).instantiate()
	add_child_autofree(b)
	assert_true(_sparks(b).emitting)
	assert_true(_sparks(b).one_shot)

func test_direction_set_before_ready():
	var b: HitBurst = load(BURST).instantiate()
	b.set_direction(Vector2(-3, 0))
	add_child_autofree(b)
	assert_almost_eq(_sparks(b).direction, Vector2.LEFT, Vector2(0.001, 0.001))

func test_direction_set_after_ready():
	var b: HitBurst = load(BURST).instantiate()
	add_child_autofree(b)
	b.set_direction(Vector2(0, 2))
	assert_almost_eq(_sparks(b).direction, Vector2.DOWN, Vector2(0.001, 0.001))

func test_zero_direction_keeps_scene_direction():
	var b: HitBurst = load(BURST).instantiate()
	var before: Vector2 = _sparks(b).direction
	b.set_direction(Vector2.ZERO)
	add_child_autofree(b)
	assert_eq(_sparks(b).direction, before)

func test_freed_when_sparks_and_ring_both_finished():
	var b: HitBurst = load(BURST).instantiate()
	add_child(b)
	# 긴 프레임에 진짜 끝남 신호가 끼어들지 않게 멈추고, 끝남 신호는 손으로만 보낸다
	_sparks(b).set_process_internal(false)
	(b.get_node("AnimationPlayer") as AnimationPlayer).pause()
	_sparks(b).finished.emit()
	await wait_physics_frames(2)
	assert_true(is_instance_valid(b), "고리가 아직 재생 중")
	(b.get_node("AnimationPlayer") as AnimationPlayer).animation_finished.emit(&"ring")
	await wait_physics_frames(2)
	assert_false(is_instance_valid(b))

# 고리(링) 퍼짐 (2026-12-09): 타격 지점에서 부드러운 빛 고리가 빠르게 커지며 사라짐
func test_ring_plays_on_ready():
	var b: HitBurst = load(BURST).instantiate()
	add_child_autofree(b)
	var ap: AnimationPlayer = b.get_node("AnimationPlayer")
	assert_true(ap.is_playing())
	assert_eq(ap.current_animation, &"ring")
	assert_true(b.get_node("Ring") is Sprite2D)

func test_ring_grows_and_fades_quickly():
	var b: HitBurst = load(BURST).instantiate()
	var anim: Animation = (b.get_node("AnimationPlayer") as AnimationPlayer).get_animation(&"ring")
	assert_lt(anim.length, 0.3, "빠르게 사라짐")
	var sc := anim.find_track(^"Ring:scale", Animation.TYPE_VALUE)
	var al := anim.find_track(^"Ring:modulate", Animation.TYPE_VALUE)
	assert_ne(sc, -1)
	assert_ne(al, -1)
	if sc != -1 and al != -1:
		assert_lt((anim.value_track_interpolate(sc, 0.0) as Vector2).x, (anim.value_track_interpolate(sc, anim.length) as Vector2).x, "커짐")
		assert_almost_eq((anim.value_track_interpolate(al, anim.length) as Color).a, 0.0, 0.001, "사라짐")
	b.free()

func test_spark_amount():
	var b: HitBurst = load(BURST).instantiate()
	assert_eq(_sparks(b).amount, 35, "불똥 35개 (2026-12-10 충격파 느낌)")
	b.free()

func test_effect_direction_actor_to_target():
	assert_almost_eq(BattleScreen.effect_direction(Vector2(0, 0), Vector2(10, 0)), Vector2.RIGHT, Vector2(0.001, 0.001))
	assert_eq(BattleScreen.effect_direction(Vector2(5, 5), Vector2(5, 5)), Vector2.ZERO, "같은 자리면 방향 없음")

func test_battle_screen_uses_burst_as_common_hit_effect():
	var bs: Node = load("res://Scenes/ui/battle_screen/battle_screen.tscn").instantiate()
	assert_eq((bs.get(&"hit_effect") as PackedScene).resource_path, BURST)
	bs.free()

# 화면 배율이 걸린 곳(창 크기 조정·연출 화면 독)에서도 보이게 불똥은 로컬 좌표 (월드 좌표면 엉뚱한 자리에 그려져 안 보임, 2026-12-09)
func test_sparks_use_local_coords():
	var b: HitBurst = load(BURST).instantiate()
	assert_true(_sparks(b).local_coords)
	b.free()

# 피격 이펙트 자리 = 캐릭터 그림 가운데 (발밑 기준 그림이면 발밑에서 그림 높이 절반 위)
func test_center_of_sprite_uses_offset_and_scale():
	var s := Sprite2D.new()
	s.position = Vector2(100, 200)
	s.scale = Vector2(2, 2)
	s.offset = Vector2(0, -64)
	add_child_autofree(s)
	assert_almost_eq(UnitToken.center_of(s), Vector2(100, 72), Vector2(0.01, 0.01))

func test_sparks_burst_at_effect_origin():
	var b: HitBurst = load(BURST).instantiate()
	assert_eq(_sparks(b).position, Vector2.ZERO, "높이는 전투 화면이 캐릭터 가운데로 정함")
	b.free()

# 넉백·흔들림으로 잠깐 옮겨진 그림이어도 원래 자리의 가운데 (안 그러면 이펙트가 넉백 거리만큼 뒤에서 터짐)
func test_center_of_ignores_knockback_and_shake():
	var s := Sprite2D.new()
	s.position = Vector2(100, 200)
	s.offset = Vector2(0, -64)
	add_child_autofree(s)
	Shaker.begin(s)
	s.position = Vector2(107, 195)                # 흔들림 중
	s.set_meta(&"_kb_home", Vector2(0, -64))
	s.offset = Vector2(100, -64)                  # 넉백으로 밀림
	assert_almost_eq(UnitToken.center_of(s), Vector2(100, 136), Vector2(0.01, 0.01))

# 찌그러진 그림이어도 원래 크기의 가운데 (2026-12-09 — 안 그러면 연타 이펙트가 아래로 내려감)
func test_center_of_ignores_squash():
	var s := Sprite2D.new()
	s.position = Vector2(100, 200)
	s.offset = Vector2(0, -64)
	s.scale = Vector2(2, 2)
	add_child_autofree(s)
	s.set_meta(&"_sq_home", Vector2(2, 2))
	s.scale = Vector2(2.3, 1.7)                   # 찌그러짐 중
	assert_almost_eq(UnitToken.center_of(s), Vector2(100, 72), Vector2(0.01, 0.01))

# 불똥 모양 = 길쭉한 선 (2026-12-09 비교 후 B 안): 세로로 긴 그림 + 진행 방향 정렬 + 날아가며 가늘어짐
func test_sparks_are_streaks_along_velocity():
	var b: HitBurst = load(BURST).instantiate()
	var p := _sparks(b)
	assert_true(p.particle_flag_align_y, "진행 방향으로 돌림")
	assert_not_null(p.texture)
	if p.texture:
		assert_gt(p.texture.get_height(), p.texture.get_width(), "세로로 긴 그림")
	assert_not_null(p.scale_amount_curve, "날아가며 가늘어짐")
	b.free()
