extends GutTest
# 전투 화면 + 연출 대기열: 연출 씬이 있는 카드는 연출이 끝날 때까지 결과·입력·결과 창을 미룬다.

const A := BattleTypes.Side.ALLY
const E := BattleTypes.Side.ENEMY
const PerfBuild := preload("res://tests/performances/test_card_performance.gd")

func _perf(keys: Array, length := 0.3) -> PackedScene:
	var p: CardPerformance = PerfBuild.build(keys, length)
	var ps := PackedScene.new()
	ps.pack(p)
	p.free()
	return ps

# 위치 트랙 연출: Actor x 키(에디터 Home 0 → Target 200), 길이 절반에 hit
func _perf_x(x_keys: Array, length: float) -> PackedScene:
	var p: CardPerformance = PerfBuild.build([[length * 0.5, "hit", []]], length, x_keys)
	var ps := PackedScene.new()
	ps.pack(p)
	p.free()
	return ps

# 카메라 연출: Camera:zoom 키, 길이 절반에 hit
func _perf_cam(zoom_keys: Array, length: float) -> PackedScene:
	var p: CardPerformance = PerfBuild.build([[length * 0.5, "hit", []]], length, [], [], zoom_keys)
	var ps := PackedScene.new()
	ps.pack(p)
	p.free()
	return ps

# 기본 연출: 0.1초 hit, 0.2초 show_results, 길이 0.3초
func _std_perf() -> PackedScene:
	return _perf([[0.1, "hit", []], [0.2, "show_results", []]])

func _card(name: String, attack_type: String, perf: PackedScene = null) -> CardData:
	var d := DamageEffect.new()
	d.percent = 100
	d.can_crit = false
	var c := CardData.new()
	c.name_loc = {"ko": name}
	c.attack_type = attack_type
	c.sp = 1
	c.effects.assign([d])
	c.performance = perf
	return c

func _unit_data(name: String, stats: Dictionary, deck: Array) -> UnitData:
	var d := UnitData.new()
	d.name_loc = {"ko": name}
	for k in stats:
		d.set(k, stats[k])
	d.deck.assign(deck)
	return d

func _slot(u: UnitData, cell: Vector2i) -> BattleSlot:
	var s := BattleSlot.new()
	s.unit = u
	s.cell = cell
	return s

# 아군 1 (속도 10, 공격 10), 적 둘 (HP enemy_hp, 같은 행: 적A 전열 → 적B). 아군 손패: 연출 타격 ×3 + 맨손 타격 ×2
func _data(enemy_hp := 45, enemy_perf: PackedScene = null, hero_perf: PackedScene = null) -> BattleData:
	if hero_perf == null:
		hero_perf = _std_perf()
	var hero := _unit_data("홍연", {"speed_min": 10, "speed_max": 10, "attack": 10},
		[_card("연출타격", "melee", hero_perf), _card("연출타격", "melee", hero_perf), _card("연출타격", "melee", hero_perf),
		 _card("타격", "melee"), _card("타격", "melee")])
	var e1 := _unit_data("적A", {"max_hp": enemy_hp, "speed_min": 2, "speed_max": 2, "attack": 7}, [_card("타격", "melee", enemy_perf)])
	var e2 := _unit_data("적B", {"max_hp": enemy_hp, "speed_min": 1, "speed_max": 1, "attack": 5}, [_card("사격", "ranged", enemy_perf)])
	var d := BattleData.new()
	d.allies.assign([_slot(hero, Vector2i(3, 1))])
	d.enemies.assign([_slot(e1, Vector2i(3, 1)), _slot(e2, Vector2i(2, 1))])
	return d

func _screen(data := _data()) -> BattleScreen:
	var s: BattleScreen = load("res://Scenes/ui/battle_screen/battle_screen.tscn").instantiate()
	s.battle_data = data
	s.enemy_delay = 0.0
	add_child_autofree(s)
	return s

func _index_of(s: BattleScreen, name: String) -> int:
	var hand := s.session.active.hand
	for i in hand.size():
		if hand[i].loc_name() == name:
			return i
	return -1

func _unit(s: BattleScreen, name: String) -> BattleUnit:
	for u in s.session.battle.units:
		if u.data.loc_name() == name:
			return u
	return null

func _hp_text(s: BattleScreen, u: BattleUnit) -> String:
	return s._rows[u].get_node("%Hp").text   # 그림 밑 글자는 없어서 옆 상태 패널로 본다

func _use(s: BattleScreen, name: String) -> void:
	var i := _index_of(s, name)
	s.select_card(i)
	s.select_card(i)  # 근접: 한 번 더 누르면 자동 대상에 사용

func _queue(s: BattleScreen) -> PerformanceQueue:
	return s.get_node("%PerformanceQueue")


func test_card_without_performance_is_immediate():
	var s := _screen()
	_use(s, "타격")
	assert_eq(_hp_text(s, _unit(s, "적A")), "35")
	assert_false(_queue(s).is_busy())

func test_hp_waits_for_show_results():
	var s := _screen()
	_use(s, "연출타격")
	assert_true(_queue(s).is_busy())
	assert_eq(_hp_text(s, _unit(s, "적A")), "45")
	await wait_for_signal(_queue(s).drained, 2.0)
	assert_eq(_hp_text(s, _unit(s, "적A")), "35")

func test_input_ignored_while_playing():
	var s := _screen()
	var hero := s.session.active
	_use(s, "연출타격")
	assert_false(s.select_card(0))
	s.press_end_turn()
	assert_same(s.session.active, hero)
	await wait_for_signal(_queue(s).drained, 2.0)
	assert_true(s.select_card(_index_of(s, "타격")))

func test_result_waits_for_queue():
	var s := _screen(_data(10))
	_use(s, "타격")  # 적A 처치 (연출 없음)
	_use(s, "연출타격")  # 다음 맨 앞 = 적B 처치 → 전투 끝
	assert_true(s.session.is_finished())
	assert_false(s.get_node("%RewardPanel").visible)
	await wait_for_signal(_queue(s).drained, 2.0)
	assert_true(s.get_node("%RewardPanel").visible)

func test_two_enemy_cards_show_their_own_hp():
	var s := _screen(_data(45, _std_perf()))
	var hero := s.session.active
	s.press_end_turn()
	var seen := []
	_queue(s).step_results.connect(func(step):
		if step.kind == PerformanceStep.Kind.CARD:
			seen.append([_hp_text(s, hero), step.state[hero].hp, s._rows[hero].get_node("%Hp").text]))
	s.session.step_enemy()
	s.session.step_enemy()
	await wait_for_signal(_queue(s).drained, 3.0)
	assert_eq(seen.size(), 2)
	for e in seen:
		assert_eq(e[0], str(e[1]))
		assert_eq(e[2], e[0])  # 옆 상태 패널도 같은 단계 값
	assert_gt(seen[0][1], seen[1][1])

func test_no_show_results_key_shows_at_end():
	var s := _screen(_data(45, null, _perf([[0.1, "hit", []]], 0.2)))
	_use(s, "연출타격")
	assert_eq(_hp_text(s, _unit(s, "적A")), "45")
	await wait_for_signal(_queue(s).drained, 2.0)
	assert_eq(_hp_text(s, _unit(s, "적A")), "35")

func test_auto_return_after_move():
	var s := _screen(_data(45, null, _perf_x([[0.0, 0.0], [0.05, 200.0]], 0.15)))
	var hero := s.session.active
	var sprite: AnimatedSprite2D = s._tokens[hero].sprite()
	var before := sprite.visible
	_use(s, "연출타격")
	assert_eq(s.get_node("%PerformanceLayer").get_child_count(), 1)
	assert_false(sprite.visible)
	await wait_for_signal(_queue(s).drained, 2.0)
	assert_eq(sprite.visible, before)
	await wait_frames(1)
	assert_eq(s.get_node("%PerformanceLayer").get_child_count(), 0)

func test_actor_starts_on_own_sprite():
	var s := _screen(_data(45, null, _perf_x([[0.0, 0.0], [0.2, 0.0], [0.3, 200.0]], 0.4)))
	await wait_process_frames(2)
	var hero_sprite: Node2D = s._tokens[s.session.active].sprite()
	var home := hero_sprite.global_position
	_use(s, "연출타격")
	await wait_frames(2)
	var actor: Node2D = s.get_node("%PerformanceLayer").get_child(0).get_node("%Actor")
	assert_almost_eq(actor.global_position.x, home.x, 3.0)

func test_actor_reaches_target_sprite():
	var s := _screen(_data(45, null, _perf_x([[0.0, 0.0], [0.05, 200.0]], 0.3)))
	await wait_process_frames(2)  # 격자 배치가 끝난 뒤 (실제 게임에서는 늘 끝나 있음)
	_use(s, "연출타격")
	await wait_seconds(0.1)  # hit(0.15초) 흔들림 전에 잰다
	var actor: Node2D = s.get_node("%PerformanceLayer").get_child(0).get_node("%Actor")
	var foe_sprite: Node2D = s._tokens[_unit(s, "적A")].sprite()
	assert_almost_eq(actor.global_position, foe_sprite.global_position, Vector2(2, 2))

func test_actor_walks_back_home_before_cleanup():
	var s := _screen(_data(45, null, _perf_x([[0.0, 0.0], [0.05, 200.0]], 0.1)))
	await wait_process_frames(2)
	var home: Vector2 = s._tokens[s.session.active].sprite().global_position
	_use(s, "연출타격")
	var perf: CardPerformance = s.get_node("%PerformanceLayer").get_child(0)
	var actor: Node2D = perf.get_node("%Actor")
	var far := 0.0  # 가장 멀리 간 거리
	var last := actor.global_position
	while is_instance_valid(perf) and not perf.is_queued_for_deletion():
		last = actor.global_position
		far = maxf(far, absf(last.x - home.x))
		await wait_process_frames(1)
	assert_gt(far, 100.0)  # 대상까지 갔다가
	assert_almost_eq(last.x, home.x, 5.0)  # 지워지기 직전에는 거의 제자리 (마지막 한 프레임 차이)

func test_hit_shakes_target_sprite():
	var s := _screen()
	var foe := _unit(s, "적A")
	var sprite: AnimatedSprite2D = s._tokens[foe].sprite()
	var sprite_home := sprite.position
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).hit, 1.0)
	await wait_frames(2)
	assert_ne(sprite.position, sprite_home)
	await wait_for_signal(_queue(s).drained, 2.0)
	await wait_seconds(0.3)
	assert_eq(sprite.position, sprite_home)

func test_hit_shakes_screen_and_plays_sound():
	var s := _screen()
	s.hit_sound = AudioStreamWAV.new()
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).hit, 1.0)
	await wait_frames(2)
	assert_ne(s.get_viewport().canvas_transform.origin, Vector2.ZERO)
	var snd: AudioStreamPlayer = s.get_node("%HitSound")
	assert_eq(snd.stream, s.hit_sound)
	assert_almost_eq(snd.pitch_scale, 1.0, s.pitch_jitter + 0.001)

func test_card_override_hit_sound():
	var ps := _perf([[0.1, "hit", []]], 0.2)
	var p: CardPerformance = ps.instantiate()
	p.hit_sound = AudioStreamWAV.new()
	var override_sound := p.hit_sound
	ps.pack(p)
	p.free()
	var s := _screen(_data(45, null, ps))
	s.hit_sound = AudioStreamWAV.new()
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).hit, 1.0)
	assert_eq(s.get_node("%HitSound").stream.get_class(), "AudioStreamWAV")
	assert_ne(s.get_node("%HitSound").stream, s.hit_sound)

func test_hit_spawns_effect_on_target():
	var fx := Node2D.new()
	var fx_scene := PackedScene.new()
	fx_scene.pack(fx)
	fx.free()
	var s := _screen()
	s.hit_effect = fx_scene
	var layer := s.get_node("%EffectLayer")
	_use(s, "연출타격")
	var before := layer.get_child_count()
	await wait_for_signal(_queue(s).hit, 1.0)
	assert_eq(layer.get_child_count(), before + 1)
	var foe_center: Vector2 = s._tokens[_unit(s, "적A")].get_global_rect().get_center()
	assert_almost_eq(layer.get_child(layer.get_child_count() - 1).global_position, foe_center, Vector2(1, 1))

# 전용 이펙트가 있는 연출은 공통 피격 이펙트를 끌 수 있다 (2026-12-27)
func test_no_hit_effect_skips_common_effect():
	var fx := Node2D.new()
	var fx_scene := PackedScene.new()
	fx_scene.pack(fx)
	fx.free()
	var ps := _perf([[0.1, "hit", []]], 0.2)
	var p: CardPerformance = ps.instantiate()
	p.no_hit_effect = true
	ps.pack(p)
	p.free()
	var s := _screen(_data(45, null, ps))
	s.hit_effect = fx_scene
	var layer := s.get_node("%EffectLayer")
	_use(s, "연출타격")
	var before := layer.get_child_count()
	await wait_for_signal(_queue(s).hit, 1.0)
	assert_eq(layer.get_child_count(), before)

func test_hitstop_pauses_performance_and_target():
	var s := _screen()
	s.hitstop_time = 0.1
	s.hitstop_speed = 0.0  # 0 배속 = 예전 정지
	var foe_sprite: AnimatedSprite2D = s._tokens[_unit(s, "적A")].sprite()
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).hit, 1.0)
	var perf := _queue(s).current_performance()
	assert_eq(perf.get_node("%AnimationPlayer").speed_scale, 0.0)
	assert_eq(foe_sprite.speed_scale, 0.0)
	# 멈춤(0.1초)이 끝난 뒤, 연출이 끝나 지워지기 전
	await wait_seconds(0.14)
	assert_eq(perf.get_node("%AnimationPlayer").speed_scale, 1.0)
	assert_eq(foe_sprite.speed_scale, 1.0)

# 슬로우모션 (2026-11-21): 기본은 멈추지 않고 hitstop_speed 배속으로 느리게
func test_hitstop_slows_performance_and_target():
	var s := _screen()
	s.hitstop_time = 0.4  # 신호를 기다렸다 깨어나는 사이에 끝나지 않게 넉넉히
	s.hitstop_speed = 0.2
	var foe_sprite: AnimatedSprite2D = s._tokens[_unit(s, "적A")].sprite()
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).hit, 1.0)
	var perf := _queue(s).current_performance()
	assert_almost_eq(perf.get_node("%AnimationPlayer").speed_scale, 0.2, 0.001)
	assert_almost_eq(foe_sprite.speed_scale, 0.2, 0.001)
	await wait_seconds(0.5)
	if is_instance_valid(perf):  # 연출이 끝나 지워졌을 수 있음
		assert_eq(perf.get_node("%AnimationPlayer").speed_scale, 1.0)
	assert_eq(foe_sprite.speed_scale, 1.0)

func test_hitstop_defaults_slow_motion():
	var s: BattleScreen = load("res://Scenes/ui/battle_screen/battle_screen.tscn").instantiate()
	assert_almost_eq(s.hitstop_speed, 0.2, 0.001)
	assert_almost_eq(s.hitstop_time, 0.15, 0.001)
	s.free()

func test_card_override_hitstop_speed():
	var ps := _perf([[0.1, "hit", []]], 0.4)
	var p: CardPerformance = ps.instantiate()
	p.hitstop_speed = 0.5
	p.hitstop_time = 0.2
	ps.pack(p)
	p.free()
	var s := _screen(_data(45, null, ps))
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).hit, 1.0)
	assert_almost_eq(_queue(s).current_performance().get_node("%AnimationPlayer").speed_scale, 0.5, 0.001)

# 완전 정지 → 슬로모션 (2026-12-07, 설계 docs/superpowers/specs/2026-12-07-hitstop-freeze-design.md)
func test_hitstop_freeze_stops_then_slows():
	var s := _screen(_data(45, null, _perf([[0.1, "hit", []]], 1.0)))
	s.hitstop_freeze = 0.15
	s.hitstop_time = 0.4
	s.hitstop_speed = 0.2
	var foe_sprite: AnimatedSprite2D = s._tokens[_unit(s, "적A")].sprite()
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).hit, 1.0)
	assert_eq(_perf_speed(s), 0.0)
	assert_eq(foe_sprite.speed_scale, 0.0)
	await wait_seconds(0.25)
	assert_almost_eq(_perf_speed(s), 0.2, 0.001)
	assert_almost_eq(foe_sprite.speed_scale, 0.2, 0.001)
	await wait_seconds(0.5)
	assert_eq(foe_sprite.speed_scale, 1.0)

func test_card_override_hitstop_freeze():
	var ps := _perf([[0.1, "hit", []]], 1.0)
	var p: CardPerformance = ps.instantiate()
	p.hitstop_freeze = 0.15
	ps.pack(p)
	p.free()
	var s := _screen(_data(45, null, ps))
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).hit, 1.0)
	assert_eq(_perf_speed(s), 0.0)

func test_hitstop_freeze_only():
	var s := _screen(_data(45, null, _perf([[0.1, "hit", []]], 1.0)))
	s.hitstop_freeze = 0.4  # 컴퓨터가 바빠 한 프레임이 길어도 멈춘 동안에 본다
	s.hitstop_time = 0.0
	var foe_sprite: AnimatedSprite2D = s._tokens[_unit(s, "적A")].sprite()
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).hit, 1.0)
	assert_eq(foe_sprite.speed_scale, 0.0)
	await wait_seconds(0.6)
	assert_eq(foe_sprite.speed_scale, 1.0)

# 정지 중에 연출 씬이 지워져도 대상 그림은 다시 움직여야 한다 (리뷰 지적, 2026-12-07)
func test_hitstop_freeze_perf_freed_during_freeze():
	var s := _screen(_data(45, null, _perf([[0.1, "hit", []]], 1.0)))
	s.hitstop_freeze = 0.1
	s.hitstop_time = 0.1
	var foe_sprite: AnimatedSprite2D = s._tokens[_unit(s, "적A")].sprite()
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).hit, 1.0)
	_queue(s).current_performance().free()
	await wait_seconds(0.4)
	assert_eq(foe_sprite.speed_scale, 1.0)

func test_hitstop_freeze_default_zero():
	var s: BattleScreen = load("res://Scenes/ui/battle_screen/battle_screen.tscn").instantiate()
	assert_eq(s.hitstop_freeze, 0.0)
	s.free()

# --- 임팩트 프레임 (2026-12-07, 설계 docs/superpowers/specs/2026-12-07-impact-frame-design.md) ---
const SILHOUETTE := preload("res://Scripts/performances/impact_silhouette.gdshader")

# 0.1초에 hit + impact(time). 길이 1초
func _impact_perf(time := 0.2, twice := false) -> PackedScene:
	var keys := [[0.1, "hit", []], [0.1, "impact", [time]]]
	if twice:
		keys.append([0.15, "impact", [time]])
	return _perf(keys, 1.0)

func _is_silhouette(n: CanvasItem) -> bool:
	return n.material is ShaderMaterial and (n.material as ShaderMaterial).shader == SILHOUETTE

# 리뷰 지적 (2026-12-07): 실루엣은 그림의 modulate 알파(쓰러진 유닛 반투명 등)를 따른다
func test_silhouette_keeps_modulate_alpha():
	assert_true(SILHOUETTE.code.contains("COLOR.a"), "실루엣 알파 = 그림 알파 × 색 알파 × modulate 알파")

func test_impact_back_hidden_by_default():
	var s := _screen()
	assert_false(s.get_node("%ImpactBack").visible)
	assert_false(s.is_impact_active())

func test_impact_shows_back_and_silhouettes():
	var s := _screen(_data(45, null, _impact_perf()))
	var foe_b: AnimatedSprite2D = s._tokens[_unit(s, "적B")].sprite()
	_use(s, "연출타격")
	# 신호가 온 순간에 본다 — 기다린 뒤에 보면 긴 프레임에서 임팩트가 이미 끝나 있다
	var seen := []
	_queue(s).impact.connect(func(_step, _time):
		seen.append(true)
		assert_true(s.get_node("%ImpactBack").visible)
		assert_true(s.is_impact_active())
		assert_true(_is_silhouette(_queue(s).current_performance().get_node("%Actor")), "행위자 실루엣")
		assert_true(_is_silhouette(s._tokens[_unit(s, "적A")].sprite()), "맞은 대상 실루엣")
		assert_eq(foe_b.modulate, Color.BLACK, "다른 유닛은 검게"))
	await wait_for_signal(_queue(s).impact, 1.0)
	assert_eq(seen.size(), 1, "임팩트 신호가 왔다")

func test_impact_restores_after_time():
	var s := _screen(_data(45, null, _impact_perf()))
	var foe_a: AnimatedSprite2D = s._tokens[_unit(s, "적A")].sprite()
	var foe_b: AnimatedSprite2D = s._tokens[_unit(s, "적B")].sprite()
	var mat_before := foe_a.material
	var mod_before := foe_b.modulate
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).impact, 1.0)
	await wait_seconds(0.4)
	assert_false(s.get_node("%ImpactBack").visible)
	assert_false(s.is_impact_active())
	assert_eq(foe_a.material, mat_before)
	assert_eq(foe_b.modulate, mod_before)

# 유닛 앞을 덮는 배경 부품(구름 그림자)은 실루엣을 가리지 않게 그동안 안 보인다
func test_impact_hides_marked_overlays():
	var s := _screen(_data(45, null, _impact_perf()))
	var overlay := ColorRect.new()
	overlay.modulate = Color(1, 1, 1, 0.8)
	overlay.add_to_group(&"impact_hidden")
	s.get_node("%BackgroundLayer").add_child(overlay)
	var seen := []
	_queue(s).impact.connect(func(_step, _time): seen.append(overlay.modulate.a))
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).impact, 1.0)
	assert_eq(seen, [0.0])
	await wait_seconds(0.4)
	assert_almost_eq(overlay.modulate.a, 0.8, 0.001)

func test_impact_overlap_restores_once():
	var s := _screen(_data(45, null, _impact_perf(0.2, true)))
	var foe_a: AnimatedSprite2D = s._tokens[_unit(s, "적A")].sprite()
	var mat_before := foe_a.material
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).impact, 1.0)
	await wait_for_signal(_queue(s).impact, 1.0)
	await wait_seconds(0.5)
	assert_false(s.is_impact_active())
	assert_eq(foe_a.material, mat_before)

func test_impact_perf_freed_during_impact():
	var s := _screen(_data(45, null, _impact_perf(0.2)))
	var foe_a: AnimatedSprite2D = s._tokens[_unit(s, "적A")].sprite()
	var mat_before := foe_a.material
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).impact, 1.0)
	_queue(s).current_performance().free()
	await wait_seconds(0.4)
	assert_false(s.is_impact_active())
	assert_eq(foe_a.material, mat_before)

func test_hit_plays_target_hit_animation():
	var data := _data()
	var frames := SpriteFrames.new()
	for anim in [&"idle", &"hit"]:
		if not frames.has_animation(anim):
			frames.add_animation(anim)
		frames.add_frame(anim, PlaceholderTexture2D.new())
	frames.set_animation_loop(&"hit", false)
	data.enemies[0].unit.battle_frames = frames
	var s := _screen(data)
	var sprite: AnimatedSprite2D = s._tokens[_unit(s, "적A")].sprite()
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).hit, 1.0)
	assert_eq(sprite.animation, &"hit")

func test_card_without_performance_plays_target_hit_animation():
	# 연출 씬이 없는 카드(타격 등)도 피해를 받은 유닛은 hit 동작 (2026-11-25)
	var data := _data()
	var frames := SpriteFrames.new()
	for anim in [&"idle", &"hit"]:
		if not frames.has_animation(anim):
			frames.add_animation(anim)
		frames.add_frame(anim, PlaceholderTexture2D.new())
	frames.set_animation_loop(&"hit", false)
	data.enemies[0].unit.battle_frames = frames
	var s := _screen(data)
	var sprite: AnimatedSprite2D = s._tokens[_unit(s, "적A")].sprite()
	_use(s, "타격")
	assert_eq(sprite.animation, &"hit")

func test_hit_without_hit_animation_keeps_idle():
	var data := _data()
	var frames := SpriteFrames.new()
	if not frames.has_animation(&"idle"):
		frames.add_animation(&"idle")
	frames.add_frame(&"idle", PlaceholderTexture2D.new())
	data.enemies[0].unit.battle_frames = frames
	var s := _screen(data)
	var sprite: AnimatedSprite2D = s._tokens[_unit(s, "적A")].sprite()
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).hit, 1.0)
	assert_eq(sprite.animation, &"idle")

# 카드별 피격 반응 값 (2026-11-21): 연출 씬 루트에 값이 있으면 공통값 대신
func _perf_with(props: Dictionary) -> PackedScene:
	var ps := _perf([[0.1, "hit", []]], 0.6)
	var p: CardPerformance = ps.instantiate()
	for k in props:
		p.set(k, props[k])
	ps.pack(p)
	p.free()
	return ps

func test_card_override_flash_color():
	var s := _screen(_data(45, null, _perf_with({"flash_color": Color(0, 2, 0), "flash_time": 0.4})))
	var sprite: AnimatedSprite2D = s._tokens[_unit(s, "적A")].sprite()
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).hit, 1.0)
	assert_gt(sprite.modulate.g, sprite.modulate.r)

func test_card_override_knockback_return_keeps_pushed_longer():
	var s := _screen(_data(45, null, _perf_with({"knockback_return": 2.0, "hitstop_time": 0.0})))
	var sprite: AnimatedSprite2D = s._tokens[_unit(s, "적A")].sprite()
	var home := sprite.offset
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).hit, 1.0)
	await wait_seconds(0.4)  # 공통값 0.25초면 이미 돌아왔을 때
	assert_ne(sprite.offset, home)

func test_card_override_unit_shake_zero_keeps_sprite_still():
	var s := _screen(_data(45, null, _perf_with({"hit_unit_shake": 0.0, "hitstop_time": 0.0})))
	var sprite: AnimatedSprite2D = s._tokens[_unit(s, "적A")].sprite()
	var pos := sprite.position
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).hit, 1.0)
	await wait_process_frames(2)
	assert_eq(sprite.position, pos)

func test_card_override_hitstop_zero_skips_pause():
	var ps := _perf([[0.1, "hit", []]], 0.2)
	var p: CardPerformance = ps.instantiate()
	p.hitstop_time = 0.0
	ps.pack(p)
	p.free()
	var s := _screen(_data(45, null, ps))
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).hit, 1.0)
	assert_eq(_queue(s).current_performance().get_node("%AnimationPlayer").speed_scale, 1.0)

func test_hit_flashes_target():
	var s := _screen()
	s.flash_time = 0.4   # 컴퓨터가 바빠 한 장이 길어져도 재기 전에 끝나지 않게
	var sprite: AnimatedSprite2D = s._tokens[_unit(s, "적A")].sprite()
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).hit, 1.0)
	assert_gt(sprite.modulate.r, 1.0)
	await wait_seconds(0.8)
	assert_eq(sprite.modulate, Color.WHITE)

func test_knockback_pushes_away_and_returns():
	var s := _screen()
	s.hitstop_time = 0.0
	var foe := _unit(s, "적A")
	var sprite: AnimatedSprite2D = s._tokens[foe].sprite()
	var home := sprite.offset
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).hit, 1.0)
	# 적은 아군보다 오른쪽 → 오른쪽(+x)으로 밀림
	assert_gt(sprite.offset.x, home.x)
	await wait_seconds(0.5)
	assert_eq(sprite.offset, home)

# 피격 찌그러짐 (2026-12-09, 설계 docs/superpowers/specs/2026-12-09-hit-squash-design.md)
func test_squash_at_shape():
	var sq := Vector2(1.15, 0.85)
	assert_eq(BattleScreen.squash_at(sq, 0.0, 0.25), sq, "맞는 순간엔 최대로 찌그러짐")
	assert_eq(BattleScreen.squash_at(sq, 0.25, 0.25), Vector2.ONE, "끝나면 원래 크기")
	assert_eq(BattleScreen.squash_at(sq, 0.0, 0.0), Vector2.ONE, "돌아오는 시간 0 이면 안 찌그러짐")

func test_hit_squashes_target():
	var s := _screen()
	s.hitstop_time = 0.0
	var sprite: AnimatedSprite2D = s._tokens[_unit(s, "적A")].sprite()
	var home := sprite.scale
	_use(s, "연출타격")
	# 맞은 순간의 크기를 본다 — 곡선이 0.02초 만에 반대로 튕겨서 기다린 뒤에 보면 늦다
	var at_hit := []
	_queue(s).hit.connect(func(_step, _perf): at_hit.append(sprite.scale))
	await wait_for_signal(_queue(s).hit, 1.0)
	assert_eq(at_hit.size(), 1)
	if at_hit.size() == 1:
		assert_gt(at_hit[0].x, home.x)
		assert_lt(at_hit[0].y, home.y)
	await wait_seconds(0.5)
	assert_eq(sprite.scale, home)

func test_squash_overlap_returns_home():
	var s := _screen()
	var sprite: AnimatedSprite2D = s._tokens[_unit(s, "적A")].sprite()
	var home := sprite.scale
	s._squash(sprite, Vector2(1.15, 0.85), 0.25)
	await wait_seconds(0.05)
	s._squash(sprite, Vector2(1.15, 0.85), 0.25)
	await wait_seconds(0.5)
	assert_eq(sprite.scale, home)

func test_bigger_damage_bigger_number():
	var s := _screen()
	assert_gt(s.number_scale(40, 45, false), s.number_scale(5, 45, false))
	assert_almost_eq(s.number_scale(0, 45, false), 1.0, 0.001)
	assert_almost_eq(s.number_scale(45, 45, true), (1.0 + s.big_number_boost) * s.crit_number_scale, 0.001)

# 방향 있는 화면 흔들림 (2026-12-07, 설계 docs/superpowers/specs/2026-12-07-directional-shake-design.md)
func test_directional_offset_shape():
	var d := Vector2(1, 0)
	assert_eq(BattleScreen.directional_offset(d, 10.0, 0.0, 0.0, 2.0, 0.2), Vector2(10, 0), "처음엔 공격 방향으로 세기만큼")
	assert_almost_eq(BattleScreen.directional_offset(d, 10.0, 0.25, 0.0, 2.0, 0.2).x, -7.5, 0.01, "2번 왕복: 1/4 지점에서 되튐")
	assert_almost_eq(BattleScreen.directional_offset(d, 10.0, 0.5, 0.0, 1.0, 0.2).x, -5.0, 0.01, "1번 왕복: 절반 지점에서 되튐")
	assert_almost_eq(BattleScreen.directional_offset(d, 10.0, 1.0, 1.0, 2.0, 0.2).length(), 0.0, 0.01, "끝엔 제자리")
	assert_almost_eq(absf(BattleScreen.directional_offset(d, 10.0, 0.0, 1.0, 2.0, 0.2).y), 2.0, 0.01, "옆 = 세기 × side")
	assert_eq(BattleScreen.directional_offset(d, 10.0, 0.0, 1.0, 2.0, 0.0).y, 0.0, "side 0 이면 옆 떨림 없음")

# 카메라 밀어 주기 (2026-12-07): 공격 방향으로 쏠렸다 돌아옴
func test_push_offset_shape():
	var d := Vector2(1, 0)
	assert_eq(BattleScreen.push_offset(d, 40.0, 0.0), Vector2.ZERO)
	assert_almost_eq(BattleScreen.push_offset(d, 40.0, 0.2).x, 40.0, 0.01, "앞 20% 에 끝까지")
	var mid := BattleScreen.push_offset(d, 40.0, 0.6).x
	assert_true(mid > 0.0 and mid < 40.0, "돌아오는 중")
	assert_almost_eq(BattleScreen.push_offset(d, 40.0, 1.0).length(), 0.0, 0.01)

func test_camera_push_moves_screen_toward_target():
	var s := _screen(_data(45, null, _perf_with({"camera_push": 40.0, "hit_shake": 0.0})))
	s.camera_push_time = 0.5
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).hit, 1.0)
	await wait_seconds(0.1)
	assert_gt(s.get_viewport().canvas_transform.origin.x, 5.0, "오른쪽 적 쪽으로 쏠림")
	await wait_seconds(0.6)
	assert_eq(s.get_viewport().canvas_transform, Transform2D.IDENTITY)

func test_camera_push_off_by_default():
	var s := _screen(_data(45, null, _perf_with({"hit_shake": 0.0})))
	assert_eq(s.camera_push, 0.0)
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).hit, 1.0)
	await wait_seconds(0.1)
	assert_eq(s.get_viewport().canvas_transform, Transform2D.IDENTITY)

func test_shake_shape_in_inspector():
	var s := _screen()
	# 값은 사용자가 씬 인스펙터에서 바꿈 — 항목이 있는지만 본다
	assert_typeof(s.get(&"shake_cycles"), TYPE_FLOAT)
	assert_typeof(s.get(&"shake_side"), TYPE_FLOAT)

func test_hit_direction_from_actor_to_targets():
	var s := _screen()
	var got := []
	_queue(s).hit.connect(func(st, _p): got.append(st))
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).hit, 1.0)
	assert_eq(got.size(), 1)
	if got.size() == 1:
		var step: PerformanceStep = got[0]
		var d := s.hit_direction(step)
		assert_almost_eq(d.length(), 1.0, 0.001)
		assert_gt(d.x, 0.5, "아군이 오른쪽 적을 때림")

func test_hit_direction_none_without_actor():
	var s := _screen()
	var step := PerformanceStep.new()
	assert_eq(s.hit_direction(step), Vector2.ZERO)

func test_kill_adds_extra_screen_shake_at_results():
	var s := _screen(_data(10, null, _perf([[0.1, "show_results", []]], 0.3)))
	s.hit_shake = 6.0
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).step_results, 1.0)
	await wait_frames(2)
	assert_ne(s.get_viewport().canvas_transform.origin, Vector2.ZERO)

# 강조 (2026-11-21): 쓰러뜨림·치명타 모두 슬로우모션, 기준은 카드별 값이 있으면 그것
func _results_perf(props := {}) -> PackedScene:
	var ps := _perf([[0.1, "show_results", []]], 0.8)
	var p: CardPerformance = ps.instantiate()
	for k in props:
		p.set(k, props[k])
	ps.pack(p)
	p.free()
	return ps

func _perf_speed(s: BattleScreen) -> float:
	var perf := _queue(s).current_performance()
	return perf.get_node("%AnimationPlayer").speed_scale if perf else -1.0

func test_kill_emphasis_slows_instead_of_stopping():
	var s := _screen(_data(10, null, _results_perf()))
	s.hitstop_time = 0.4
	s.hitstop_speed = 0.3
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).step_results, 1.0)
	assert_almost_eq(_perf_speed(s), 0.3, 0.001)

func test_crit_emphasis_slows():
	var data := _data(1000, null, _results_perf())
	var hero: UnitData = data.allies[0].unit
	hero.crit_rate = 100
	for c in hero.deck:
		c.effects[0].can_crit = true
	var s := _screen(data)
	s.hitstop_time = 0.4
	s.hitstop_speed = 0.3
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).step_results, 1.0)
	assert_almost_eq(_perf_speed(s), 0.3, 0.001)

func test_no_crit_no_kill_no_emphasis_slow():
	var s := _screen(_data(1000, null, _results_perf()))
	s.hitstop_time = 0.4
	s.hitstop_speed = 0.3
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).step_results, 1.0)
	assert_eq(_perf_speed(s), 1.0)

func test_kill_emphasis_uses_card_values():
	var s := _screen(_data(10, null, _results_perf({"hitstop_speed": 0.5, "hitstop_time": 0.4})))
	s.hitstop_speed = 0.3
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).step_results, 1.0)
	assert_almost_eq(_perf_speed(s), 0.5, 0.001)

func test_crit_hitstop_boost_default():
	var s: BattleScreen = load("res://Scenes/ui/battle_screen/battle_screen.tscn").instantiate()
	assert_almost_eq(s.crit_hitstop_boost, 1.3, 0.001)
	s.free()

func test_zoom_punch_returns_to_one():
	var s := _screen(_data(45, null, _perf([[0.05, "zoom", [0.1, 0.5]]], 0.4)))
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).zoom, 1.0)
	await wait_frames(1)
	assert_gt(s.scale.x, 1.0)
	await wait_seconds(0.7)
	assert_eq(s.scale, Vector2.ONE)
	assert_eq(s.pivot_offset, Vector2.ZERO)

func test_overlapping_zooms_keep_center_until_last_one_ends():
	var s := _screen()
	var step := PerformanceStep.new()
	step.actor = _unit(s, "적A")
	s._on_zoom(step, 0.1, 0.1)
	s._on_zoom(step, 0.1, 0.6)
	await wait_seconds(0.3)
	assert_gt(s.scale.x, 1.0)
	assert_ne(s.pivot_offset, Vector2.ZERO)
	await wait_seconds(0.5)
	assert_eq(s.scale, Vector2.ONE)
	assert_eq(s.pivot_offset, Vector2.ZERO)

func test_overlapping_hitstops_each_resume():
	var s := _screen()
	var a: CardPerformance = PerfBuild.build([[0.5, "hit", []]], 1.0)
	var b: CardPerformance = PerfBuild.build([[0.5, "hit", []]], 1.0)
	add_child_autofree(a)
	add_child_autofree(b)
	a.play(null)
	b.play(null)
	var none: Array[BattleUnit] = []
	s._hitstop(a, none, 0.8)
	s._hitstop(b, none, 0.05)
	await wait_seconds(0.2)
	assert_eq(b.get_node("%AnimationPlayer").speed_scale, 1.0)
	assert_eq(a.get_node("%AnimationPlayer").speed_scale, 0.0)
	await wait_seconds(0.8)
	assert_eq(a.get_node("%AnimationPlayer").speed_scale, 1.0)

func test_damage_number_has_no_sign_and_is_red():
	var s := _screen()
	_use(s, "타격")
	var nums := s.get_node("%FloatLayer").get_children()
	assert_eq(nums.size(), 1)
	assert_eq(nums[0].text, "10")
	assert_eq(Color(nums[0].modulate, 1.0), s.damage_color)

func test_item_refused_and_dimmed_during_performance():
	var s := _screen()
	s.toggle_bag()
	assert_false(s.get_node("%BagPanel").slots()[0].is_dimmed())
	_use(s, "연출타격")
	assert_true(_queue(s).is_busy())
	assert_false(s.select_item(0))
	assert_true(s.get_node("%BagPanel").slots()[0].is_dimmed())
	await wait_for_signal(_queue(s).drained, 2.0)
	assert_false(s.get_node("%BagPanel").slots()[0].is_dimmed())
	assert_true(s.select_item(0))

func test_camera_zoom_scales_world_not_ui():
	var s := _screen(_data(45, null, _perf_cam([[0.0, Vector2.ONE], [0.1, Vector2(2, 2)]], 0.4)))
	await wait_process_frames(2)
	_use(s, "연출타격")
	await wait_seconds(0.25)
	assert_almost_eq(s.get_node("%World").scale, BattleScreen.world_fit(s.size).get_scale() * 2.0, Vector2(0.05, 0.05))
	assert_eq(s.get_node("%Hand").get_global_transform().get_scale(), Vector2.ONE)

func test_world_returns_after_performance():
	var s := _screen(_data(45, null, _perf_cam([[0.0, Vector2.ONE], [0.1, Vector2(2, 2)]], 0.2)))
	await wait_process_frames(2)
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).drained, 2.0)
	await wait_seconds(0.4)
	var rest := BattleScreen.world_fit(s.size)
	assert_almost_eq(s.get_node("%World").scale, rest.get_scale(), Vector2(0.01, 0.01))
	assert_almost_eq(s.get_node("%World").position, rest.origin, Vector2(0.5, 0.5))

func test_no_camera_world_untouched():
	var s := _screen()
	_use(s, "연출타격")
	await wait_seconds(0.15)
	var rest := BattleScreen.world_fit(s.size)
	assert_almost_eq(s.get_node("%World").scale, rest.get_scale(), Vector2(0.001, 0.001))
	assert_almost_eq(s.get_node("%World").position, rest.origin, Vector2(0.01, 0.01))


# 카메라가 Home·Target 중간(w=0.5)에 있고 실제 거리가 에디터와 달라도, 시작하자마자 월드가 어긋나지 않는다
func test_camera_start_does_not_shift_world():
	var s := _screen(_data(45, null, _perf_cam([[0.0, Vector2.ONE], [0.3, Vector2.ONE]], 0.4)))
	await wait_process_frames(2)
	_use(s, "연출타격")
	await wait_process_frames(4)
	assert_almost_eq(s.get_node("%World").position, BattleScreen.world_fit(s.size).origin, Vector2(1, 1))

# 자신 카드는 대상이 자기라도 에디터 모양 그대로 움직인다 (설계 2장: 실제Target = 실제Home + d)
func test_self_card_keeps_editor_shape():
	var b := BlockEffect.new()
	b.percent = 100
	var c := CardData.new()
	c.name_loc = {"ko": "연출방어"}
	c.attack_type = "self"
	c.sp = 1
	c.effects.assign([b])
	c.performance = _perf_x([[0.0, 0.0], [0.05, 200.0]], 0.3)
	var d := _data()
	d.allies[0].unit.deck.assign([c, c, c, c, c])
	var s := _screen(d)
	await wait_process_frames(2)
	var sprite: Node2D = s._tokens[s.session.active].sprite()
	var home := sprite.global_position
	_use(s, "연출방어")
	await wait_seconds(0.12)
	var actor: Node2D = s.get_node("%PerformanceLayer").get_child(0).get_node("%Actor")
	# 에디터 200 × 그림 배율만큼 (자기 자신에게 뭉개지면 0)
	assert_almost_eq(actor.global_position.x - home.x, 200.0 * sprite.global_scale.x, 2.0)

# 카메라는 행위자 복귀와 함께 돌아오기 시작한다 (연출이 지워질 때까지 기다리지 않음)
func test_camera_returns_with_actor():
	var p: CardPerformance = PerfBuild.build([[0.05, "hit", []]], 0.15, [[0.0, 0.0], [0.05, 200.0]], [], [[0.0, Vector2.ONE], [0.1, Vector2(2, 2)]])
	var ps := PackedScene.new()
	ps.pack(p)
	p.free()
	var s := _screen(_data(45, null, ps))
	await wait_process_frames(2)
	_use(s, "연출타격")
	var perf: CardPerformance = s.get_node("%PerformanceLayer").get_child(0)
	await wait_for_signal(perf.done, 2.0)
	var smallest := 99.0
	while is_instance_valid(perf) and not perf.is_queued_for_deletion():
		smallest = minf(smallest, s.get_node("%World").scale.x)
		await wait_process_frames(1)
	assert_lt(smallest, 1.9)

# 연출 씬을 화면 크기로 짰을 때(Actor 에 그림 배율을 직접 넣음): 루트는 배율 1, Actor 는 유닛 그림과 같은 크기
func test_screen_scale_authoring_keeps_root_at_one():
	var p: CardPerformance = PerfBuild.build([[0.1, "hit", []]], 0.3)
	p.get_node("Actor").scale = Vector2(0.2, 0.2)
	var ps := PackedScene.new()
	ps.pack(p)
	p.free()
	var s := _screen(_data(45, null, ps))
	await wait_process_frames(2)
	var sprite: Node2D = s._tokens[s.session.active].sprite()
	_use(s, "연출타격")
	await wait_process_frames(1)
	var perf: CardPerformance = s.get_node("%PerformanceLayer").get_child(0)
	assert_almost_eq(perf.global_scale, sprite.global_scale / Vector2(0.2, 0.2), Vector2(0.001, 0.001))
	assert_almost_eq(perf.get_node("%Actor").global_scale, sprite.global_scale, Vector2(0.001, 0.001))

# 연출 행위자는 진짜 유닛 그림과 같은 빛 층을 받는다 (캐릭터 보조광은 2번 층만 비춤)
func test_actor_gets_unit_light_mask():
	var s := _screen(_data(45, null, _perf_x([[0.0, 0.0], [0.2, 0.0]], 0.3)))
	await wait_process_frames(2)
	var hero_sprite: CanvasItem = s._tokens[s.session.active].sprite()
	_use(s, "연출타격")
	await wait_frames(2)
	var actor: CanvasItem = s.get_node("%PerformanceLayer").get_child(0).get_node("%Actor")
	assert_eq(actor.light_mask, hero_sprite.light_mask)
	assert_eq(actor.light_mask & 2, 2)

# 바닥 그림자 (2026-11-28): 연출 Actor 에도 그림자가 붙는다 (원래 그림은 연출 중 숨겨짐)
func test_actor_gets_shadow():
	var s := _screen(_data(45, null, _perf_x([[0.0, 0.0], [0.2, 0.0], [0.3, 200.0]], 0.4)))
	await wait_process_frames(2)
	_use(s, "연출타격")
	await wait_frames(2)
	var actor: Node2D = s.get_node("%PerformanceLayer").get_child(0).get_node("%Actor")
	var shadows := actor.get_children().filter(func(n): return n is GroundShadow)
	assert_eq(shadows.size(), 1)


# 젖은 바닥 반사 (2026-12-22): 연출 Actor 에도 하나, 그림자보다 뒤에
func test_actor_gets_reflection():
	var s := _screen(_data(45, null, _perf_x([[0.0, 0.0], [0.2, 0.0], [0.3, 200.0]], 0.4)))
	await wait_process_frames(2)
	_use(s, "연출타격")
	await wait_frames(2)
	var actor: Node2D = s.get_node("%PerformanceLayer").get_child(0).get_node("%Actor")
	var kids := actor.get_children()
	var found := kids.filter(func(n): return n is UnitReflection)
	assert_eq(found.size(), 1)
	if found.size() == 1:
		assert_lt(found[0].get_index(), kids.filter(func(n): return n is GroundShadow)[0].get_index())


# 기본 연출 (2026-12-06): 연출 없는 공격 카드도 행위자의 attack_performance 가 있으면 그것을 재생한다
func test_card_without_performance_uses_actor_attack_performance():
	var d := _data()
	d.allies[0].unit.attack_performance = _std_perf()
	var s := _screen(d)
	_use(s, "타격")
	assert_true(_queue(s).is_busy())
	assert_eq(_hp_text(s, _unit(s, "적A")), "45")
	await wait_for_signal(_queue(s).drained, 2.0)
	assert_eq(_hp_text(s, _unit(s, "적A")), "35")


# 카드를 쓰면 연출 중에도 조준 화살표·대상 칸 표시가 바로 사라진다 (2026-12-08 사용자 요청)
func test_arrow_and_marks_cleared_while_playing():
	var s := _screen()
	var i := _index_of(s, "연출타격")
	s.select_card(i)
	s._update_arrow()
	assert_true(s._arrow.visible)
	s.select_card(i)
	assert_true(_queue(s).is_busy())
	assert_false(s._arrow.visible)
	for k in s._cells:
		assert_eq(s._cells[k]._mark_color.a, 0.0, str(k))


# --- 바닥 낙엽 (2026-12-25): 옮기거나 맞으면 그 발밑에서 낙엽을 튀긴다 ---

# 낙엽 부품 대신 전투 화면이 부른 자리를 적어 두는 노드
class KickSpy extends Node:
	var kicks: Array = []
	func kick(at: Vector2, dir: Vector2, power: float) -> void:
		kicks.append([at, dir, power])

func _spy() -> KickSpy:
	var k := KickSpy.new()
	k.add_to_group(GroundLeaves.GROUP)
	add_child_autofree(k)
	return k

func test_move_kicks_leaves_at_both_cells():
	var k := _spy()
	var s := _screen()
	assert_eq(k.kicks.size(), 0, "처음 놓일 때는 안 튄다")
	await wait_process_frames(2)   # 칸 배치가 끝난 뒤의 자리로 잰다
	var token: UnitToken = s._tokens[s.session.active]
	var from := token.sprite().global_position
	s.toggle_move()
	assert_true(s.click_cell(A, s.session.reachable_cells()[0]))
	assert_eq(k.kicks.size(), 2)
	assert_almost_eq(k.kicks[0][0], from, Vector2(1, 1))
	assert_gt(k.kicks[0][0].distance_to(k.kicks[1][0]), 20.0)

func test_hit_kicks_leaves_away_from_attacker():
	var k := _spy()
	var s := _screen()
	await wait_process_frames(2)
	var feet: Vector2 = s._tokens[_unit(s, "적A")].sprite().global_position
	_use(s, "연출타격")
	await wait_for_signal(_queue(s).hit, 1.0)
	assert_eq(k.kicks.size(), 1)
	if k.kicks.size() == 1:
		assert_almost_eq(k.kicks[0][0], feet, Vector2(1, 1))
		assert_gt(k.kicks[0][1].x, 0.0)
	await wait_for_signal(_queue(s).drained, 2.0)

func test_hit_without_performance_kicks_leaves():
	var k := _spy()
	var s := _screen()
	_use(s, "타격")
	assert_eq(k.kicks.size(), 1)
