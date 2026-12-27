extends GutTest
# 에디터 "연출 화면" 창: 시험 전투 무대 위에 편집 중인 연출 씬의 지금 상태를 실제 게임과 같은 배치·카메라로 그린다.

const VIEW := "res://addons/performance_stage_view/stage_view.tscn"
const FIST := "res://Scenes/performances/bram_welburn/bram_stone_fist.tscn"
const BATTLE := "res://battles/test_battle.tres"
const PerfBuild := preload("res://tests/performances/test_card_performance.gd")
const EPS := Vector2(1, 1)

func _view() -> PerformanceStageView:
	var v: PerformanceStageView = load(VIEW).instantiate()
	add_child_autofree(v)
	v.set_battle(load(BATTLE))
	return v

func _fist() -> Node2D:
	var p: Node2D = load(FIST).instantiate()
	add_child_autofree(p)
	return p

# 창의 World 좌표로 본 노드 위치
func _in_world(v: PerformanceStageView, n: Node2D) -> Vector2:
	return v.world().get_global_transform().affine_inverse() * n.global_position

func _shown_units(v: PerformanceStageView) -> Array:
	return v.get_node("%Units").get_children().filter(func(c): return c.visible and c.get_node("Sprite").visible)

func _shown_cells(v: PerformanceStageView) -> Array:
	return v.get_node("%Background").find_children("*", "GridCell", true, false).filter(func(c): return c.is_visible_in_tree())

func test_shows_only_actor_and_enemy():
	# 연출 씬이 없으면 행위자 그림 + 적 하나만 (다른 아군은 숨김)
	var v := _view()
	var shown := _shown_units(v)
	assert_eq(shown.size(), 2)
	assert_true(v.ally_sprite(0).is_visible_in_tree())
	assert_true(v.enemy_sprite().is_visible_in_tree())

func test_other_allies_hidden_with_performance():
	var v := _view()
	v.set_source(_fist())
	v.sync()
	# 행위자 그림은 Actor 가 대신하므로 적 하나만 보인다
	assert_eq(_shown_units(v).size(), 1)

func test_only_actor_and_enemy_cells_visible():
	var v := _view()
	var data: BattleData = load(BATTLE)
	assert_eq(_shown_cells(v).size(), 2)
	if data.allies.size() > 1:
		var before := _shown_cells(v)
		v.set_actor(1)
		var after := _shown_cells(v)
		assert_eq(after.size(), 2)
		assert_ne(before, after)

func test_background_paths_lists_scenes():
	var paths := PerformanceStageView.background_paths("res://Scenes/backgrounds/")
	assert_has(paths, "res://Scenes/backgrounds/mountain_shrine.tscn")

func test_background_list_filled():
	var v := _view()
	var list: OptionButton = v.get_node("%BackgroundList")
	assert_eq(list.item_count, PerformanceStageView.background_paths("res://Scenes/backgrounds/").size())

func test_set_background_replaces_scene():
	var v := _view()
	var path := "res://Scenes/backgrounds/mountain_shrine.tscn"
	v.set_background(path)
	var bgs := v.get_node("%Background").get_children().filter(func(c): return not c.is_queued_for_deletion())
	assert_eq(bgs.size(), 1)
	assert_eq(bgs[0].scene_file_path, path)
	assert_eq(_shown_cells(v).size(), 2)
	assert_not_null(v.enemy_sprite())

func test_set_background_unknown_keeps_battle_background():
	var v := _view()
	v.set_background("res://Scenes/backgrounds/없는배경.tscn")
	var bgs := v.get_node("%Background").get_children().filter(func(c): return not c.is_queued_for_deletion())
	assert_eq(bgs.size(), 1)
	assert_eq(bgs[0].scene_file_path, (load(BATTLE) as BattleData).background.resource_path)

const BRAM := "res://entities/units/bram_welburn/bram_welburn.tres"
const ENEMY_A := "res://entities/units/enemies/lilac_castle/hollow_guard/hollow_guard.tres"  # 시험 전투의 첫 적 (2026-12-05, 성)

func _bram_index() -> int:
	var data: BattleData = load(BATTLE)
	for i in data.allies.size():
		if data.allies[i].unit.resource_path == BRAM:
			return i
	return -1

func _box(sprite: Node2D) -> CanvasItem:
	return sprite.get_parent().get_node("Box")

func test_box_hidden_when_unit_has_sprite():
	# 그림이 있는 유닛은 그림만 (박스 숨김)
	var v := _view()
	v.set_actor(_bram_index())
	assert_true(v.ally_sprite(_bram_index()).is_visible_in_tree())
	assert_false(_box(v.ally_sprite(_bram_index())).is_visible_in_tree())

func test_box_shown_when_unit_has_no_sprite():
	# 그림이 없는 유닛(시험용 적 A)은 박스로 대신
	var v := _view()
	v.set_enemy("res://entities/units/test/test_enemy_a.tres")
	assert_true(_box(v.enemy_sprite()).is_visible_in_tree())

func test_actor_box_hidden_with_performance():
	# 연출 중에는 Actor 가 행위자를 대신하므로 행위자 자리에 빈 박스가 남지 않는다
	var data: BattleData = load(BATTLE).duplicate()
	var allies: Array[BattleSlot] = [data.allies[0]]  # 그림 없는 아군을 행위자로
	data.allies = allies
	var v: PerformanceStageView = load(VIEW).instantiate()
	add_child_autofree(v)
	v.set_battle(data)
	v.set_source(_fist())
	v.sync()
	assert_false(_box(v.ally_sprite(0)).is_visible_in_tree())

func test_enemy_paths_lists_units_only():
	var paths := PerformanceStageView.enemy_paths("res://entities/units/")
	assert_has(paths, ENEMY_A)
	assert_has(paths, "res://entities/units/hongyeon/hongyeon.tres")
	assert_does_not_have(paths, "res://entities/units/bram_welburn/bram_frames.tres")

func test_enemy_list_filled_and_selects_battle_enemy():
	var v := _view()
	var list: OptionButton = v.get_node("%EnemyList")
	assert_eq(list.item_count, PerformanceStageView.enemy_paths().size())
	assert_eq(list.get_item_metadata(list.selected), ENEMY_A)

func test_set_enemy_replaces_target_on_same_cell():
	var v := _view()
	var before := _in_world(v, v.enemy_sprite())
	v.set_enemy(BRAM)
	assert_eq(v.enemy_sprite().sprite_frames, (load(BRAM) as UnitData).battle_frames)
	assert_almost_eq(_in_world(v, v.enemy_sprite()), before, EPS)
	assert_false(_box(v.enemy_sprite()).is_visible_in_tree())
	var list: OptionButton = v.get_node("%EnemyList")
	assert_eq(list.get_item_metadata(list.selected), BRAM)

func test_ally_unit_as_enemy_is_flipped():
	# 아군 캐릭터를 적 자리에 세우면 적 쪽을 보도록 좌우 반전
	var v := _view()
	v.set_enemy(BRAM)
	assert_true(v.enemy_sprite().flip_h)

func test_enemy_unit_not_flipped():
	var v := _view()
	assert_false(v.enemy_sprite().flip_h)
	v.set_enemy(ENEMY_A)
	assert_false(v.enemy_sprite().flip_h)

func test_is_enemy_unit_from_battles():
	assert_true(PerformanceStageView.is_enemy_unit(ENEMY_A, "res://battles/"))
	assert_false(PerformanceStageView.is_enemy_unit(BRAM, "res://battles/"))
	assert_false(PerformanceStageView.is_enemy_unit("res://entities/units/hongyeon/hongyeon.tres", "res://battles/"))

func test_set_enemy_unknown_keeps_battle_enemy():
	var v := _view()
	v.set_enemy("res://entities/units/없는유닛.tres")
	assert_eq(v.enemy_sprite().sprite_frames, (load(ENEMY_A) as UnitData).battle_frames)
	var list: OptionButton = v.get_node("%EnemyList")
	assert_eq(list.get_item_metadata(list.selected), ENEMY_A)

func _list_value(v: PerformanceStageView, list_name: String) -> Variant:
	var list: OptionButton = v.get_node(list_name)
	return list.get_item_metadata(list.selected)

func test_cell_lists_cover_grid_and_select_slot_cells():
	var v := _view()
	var data: BattleData = load(BATTLE)
	var a: OptionButton = v.get_node("%ActorCellList")
	var e: OptionButton = v.get_node("%EnemyCellList")
	assert_eq(a.item_count, data.ally_cols * data.rows)
	assert_eq(e.item_count, data.enemy_cols * data.rows)
	assert_eq(_list_value(v, "%ActorCellList"), data.allies[0].cell)
	assert_eq(_list_value(v, "%EnemyCellList"), data.enemies[0].cell)

func test_set_actor_cell_moves_actor():
	var v := _view()
	var before := _in_world(v, v.ally_sprite(0))
	var data: BattleData = load(BATTLE)
	var cell := Vector2i(0, 0) if data.allies[0].cell != Vector2i(0, 0) else Vector2i(1, 0)
	v.set_actor_cell(cell)
	assert_ne(_in_world(v, v.ally_sprite(0)), before)
	assert_eq(_list_value(v, "%ActorCellList"), cell)
	assert_eq(_shown_cells(v).size(), 2)

func test_set_enemy_cell_moves_enemy():
	var v := _view()
	var before := _in_world(v, v.enemy_sprite())
	var data: BattleData = load(BATTLE)
	var cell := Vector2i(0, 0) if data.enemies[0].cell != Vector2i(0, 0) else Vector2i(1, 0)
	v.set_enemy_cell(cell)
	assert_ne(_in_world(v, v.enemy_sprite()), before)
	assert_eq(_list_value(v, "%EnemyCellList"), cell)

func test_cell_outside_grid_ignored():
	var v := _view()
	var data: BattleData = load(BATTLE)
	v.set_enemy_cell(Vector2i(99, 99))
	assert_eq(_list_value(v, "%EnemyCellList"), data.enemies[0].cell)

func test_actor_cell_kept_when_actor_changes():
	var v := _view()
	v.set_actor_cell(Vector2i(0, 0))
	v.set_actor(_bram_index())
	assert_eq(_list_value(v, "%ActorCellList"), Vector2i(0, 0))

func test_default_actor_is_card_owner():
	var data: BattleData = load(BATTLE)
	var i := PerformanceStageView.default_actor(data, FIST, "res://cards/data/")
	assert_eq(data.allies[i].unit.loc_name(), "브람 웰번")

func test_actor_on_home_sits_on_actor_sprite():
	var v := _view()
	var src := _fist()
	src.get_node("Actor").position = src.get_node("Home").position  # 저장된 씬은 막대를 옮긴 자리일 수 있음
	v.set_source(src)
	v.set_actor(PerformanceStageView.default_actor(load(BATTLE), FIST, "res://cards/data/"))
	v.sync()
	var actor: Node2D = v.mirror().get_node("Actor")
	var i := PerformanceStageView.default_actor(load(BATTLE), FIST, "res://cards/data/")
	assert_almost_eq(_in_world(v, actor), _in_world(v, v.ally_sprite(i)), EPS)
	assert_false(v.ally_sprite(i).is_visible_in_tree())

func test_actor_on_target_sits_on_enemy():
	var v := _view()
	var src := _fist()
	src.get_node("Actor").position = src.get_node("Target").position
	v.set_source(src)
	v.sync()
	assert_almost_eq(_in_world(v, v.mirror().get_node("Actor")), _in_world(v, v.enemy_sprite()), EPS)

func test_target_preview_hidden_in_mirror():
	var v := _view()
	v.set_source(_fist())
	v.sync()
	assert_false(v.mirror().get_node("Target/Preview").visible)

func test_camera_zoom_moves_world():
	var v := _view()
	var src := _fist()
	src.get_node("Camera").zoom = Vector2(2, 2)  # 0초 값은 1
	v.set_source(src)
	v.sync()
	assert_almost_eq(v.world().scale, Vector2(2, 2), Vector2(0.01, 0.01))

func test_no_camera_world_identity():
	var v := _view()
	var p := PerfBuild.build([], 0.2)
	add_child_autofree(p)
	v.set_source(p)
	v.sync()
	assert_eq(v.world().scale, Vector2.ONE)
	assert_eq(v.world().position, Vector2.ZERO)

func test_non_performance_source_shows_hint():
	var v := _view()
	var n := Node2D.new()
	add_child_autofree(n)
	v.set_source(n)
	v.sync()
	assert_null(v.mirror())
	assert_true(v.get_node("%Hint").visible)

func test_rebuilds_mirror_when_source_changes():
	var v := _view()
	var src := _fist()
	v.set_source(src)
	v.sync()
	var fx := Sprite2D.new()
	fx.name = "Spark"
	src.add_child(fx)
	fx.owner = src
	v.sync()
	assert_not_null(v.mirror().get_node_or_null("Spark"))

func test_follows_source_state_each_sync():
	var v := _view()
	v.set_actor(_bram_index())  # 돌주먹의 주인 (punch 동작이 브람 그림 묶음에 있음)
	var src := _fist()
	v.set_source(src)
	v.sync()
	src.get_node("Actor").animation = &"punch"
	v.sync()
	assert_eq(v.mirror().get_node("Actor").animation, &"punch")

func test_camera_values_at_zero_reads_track():
	var src := _fist()
	var anim: Animation = src.get_node("AnimationPlayer").get_animation(&"perform")
	src.get_node("Camera").zoom = Vector2(3, 3)
	var vals := PerformanceStageView.camera_values_at(anim, src.get_node("Camera"), 0.0)
	assert_almost_eq(vals.zoom, Vector2.ONE, Vector2(0.001, 0.001))

func test_calls_before_ready_wait_for_ready():
	var v: PerformanceStageView = load(VIEW).instantiate()
	v.set_battle(load(BATTLE))
	v.set_source(_fist())
	add_child_autofree(v)
	await wait_process_frames(1)
	assert_not_null(v.mirror())
	assert_not_null(v.enemy_sprite())

func test_whole_game_screen_scaled_into_view():
	# 창 크기가 달라도 1920×1080 게임 화면 전체를 줄여서 보여 준다 (잘리지 않게)
	var v := _view()
	var vp: SubViewport = v.find_child("Viewport", true, false)
	assert_eq(vp.size_2d_override, Vector2i(1920, 1080))
	assert_true(vp.size_2d_override_stretch)

func test_units_show_side_colored_box_like_game():
	var v := _view()
	var ally_box: ColorRect = v.ally_sprite(0).get_parent().get_node("Box")
	var enemy_box: ColorRect = v.enemy_sprite().get_parent().get_node("Box")
	# 그림 묶음이 있는 유닛은 박스를 숨긴다 (홍연·브람 모두 그림 있음) — 색만 확인
	assert_eq(ally_box.color, Color("2f6f6a"))
	assert_eq(enemy_box.color, Color("7a2f3a"))

func test_mirror_root_visible_even_if_source_hidden():
	var v := _view()
	var src := _fist()
	src.visible = false
	v.set_source(src)
	v.sync()
	assert_true(v.mirror().visible)

func test_mirror_cameras_never_take_over_viewport():
	var v := _view()
	var src := _fist()
	src.get_node("Camera").enabled = true
	v.set_source(src)
	v.sync()
	assert_false(v.mirror().get_node("Camera").enabled)

func test_actor_frames_follow_selected_ally():
	var data: BattleData = load(BATTLE).duplicate()
	var slot := BattleSlot.new()
	slot.unit = UnitData.new()
	slot.unit.name_loc = {"ko": "그림있는아군"}
	var frames := SpriteFrames.new()  # 실제 유닛 묶음처럼 연출에 나오는 동작을 갖춤
	for anim in [&"idle", &"punch"]:
		frames.add_animation(anim)
		frames.add_frame(anim, PlaceholderTexture2D.new())
	slot.unit.battle_frames = frames
	slot.cell = data.allies[0].cell
	var allies: Array[BattleSlot] = [slot]
	allies.append_array(data.allies.slice(1))
	data.allies = allies
	var v: PerformanceStageView = load(VIEW).instantiate()
	add_child_autofree(v)
	v.set_battle(data)
	v.set_source(_fist())
	v.set_actor(0)
	v.sync()
	assert_eq(v.mirror().get_node("Actor").sprite_frames, frames)

# --- 피격 반응 (2026-11-21, 설계 docs/superpowers/specs/2026-11-21-hit-reaction-preview-design.md) ---
# 돌주먹의 hit 키는 0.3초

const HIT := 0.3

# 연출 씬의 AnimationPlayer 를 t 초에 세워 두고 창을 그린다 (에디터에서 막대를 끈 것과 같게)
func _scrub(v: PerformanceStageView, src: Node, t: float) -> void:
	var ap: AnimationPlayer = src.get_node("AnimationPlayer")
	if ap.assigned_animation != &"perform":
		ap.play(&"perform")
		ap.pause()
	ap.seek(t, true)
	v.sync()

func _with_source() -> Array:
	var v := _view()
	var src := _fist()
	v.set_source(src)
	v.sync()
	return [v, src]

func test_no_reaction_before_hit():
	var vs := _with_source()
	_scrub(vs[0], vs[1], HIT - 0.05)
	assert_eq(vs[0].enemy_sprite().modulate, Color.WHITE)
	assert_eq(vs[0].enemy_sprite().offset, SpritePivot.foot_offset(vs[0].enemy_sprite().sprite_frames))

func test_flash_right_after_hit_then_back():
	var vs := _with_source()
	_scrub(vs[0], vs[1], HIT + 0.01)
	assert_gt(vs[0].enemy_sprite().modulate.r, 1.0)
	_scrub(vs[0], vs[1], HIT + 0.3)
	assert_eq(vs[0].enemy_sprite().modulate, Color.WHITE)

func test_knockback_pushes_away_then_returns():
	var vs := _with_source()
	_scrub(vs[0], vs[1], HIT + 0.01)
	assert_gt(vs[0].enemy_sprite().offset.x, 0.0)  # 적은 오른쪽 — 공격자 반대쪽으로 밀림
	_scrub(vs[0], vs[1], 0.69)
	assert_eq(vs[0].enemy_sprite().offset, SpritePivot.foot_offset(vs[0].enemy_sprite().sprite_frames))

func test_squash_then_returns():
	var vs := _with_source()
	_scrub(vs[0], vs[1], HIT - 0.05)
	var home: Vector2 = vs[0].enemy_sprite().scale
	_scrub(vs[0], vs[1], HIT + 0.01)
	assert_gt(vs[0].enemy_sprite().scale.x, home.x)
	assert_lt(vs[0].enemy_sprite().scale.y, home.y)
	_scrub(vs[0], vs[1], HIT + 0.3)
	assert_eq(vs[0].enemy_sprite().scale, home)

# 독이 열린 채 스크립트가 바뀌어 예전 코드가 만든 적 그림이어도(메타 없음) 막대를 끌 때마다 찌그러짐이 쌓이면 안 됨
# (2026-12-09 버그: 세로가 0 으로 줄어 적이 사라짐)
func test_squash_does_not_compound_on_repeated_sync():
	var vs := _with_source()
	_scrub(vs[0], vs[1], HIT - 0.05)
	var sp: Node2D = vs[0].enemy_sprite()
	var home: Vector2 = sp.scale
	sp.remove_meta(&"_base_scale")
	_scrub(vs[0], vs[1], HIT + 0.01)
	var first: Vector2 = sp.scale
	_scrub(vs[0], vs[1], HIT + 0.01)
	assert_almost_eq(sp.scale, first, Vector2(0.0001, 0.0001))
	_scrub(vs[0], vs[1], HIT + 0.3)
	assert_almost_eq(sp.scale, home, Vector2(0.0001, 0.0001))

func test_card_override_flash_time_in_view():
	# 연출 씬 루트의 카드별 값이 창에도 들어간다 (번쩍임을 길게)
	var v := _view()
	var src := _fist()
	src.flash_time = 1.0
	v.set_source(src)
	_scrub(v, src, HIT + 0.3)
	assert_gt(v.enemy_sprite().modulate.r, 1.0)

func test_scrub_is_repeatable():
	# 막대를 같은 곳에 두면 흔들림까지 같은 모양
	var vs := _with_source()
	_scrub(vs[0], vs[1], HIT + 0.05)
	var a: Vector2 = vs[0].enemy_sprite().position
	_scrub(vs[0], vs[1], 0.1)
	_scrub(vs[0], vs[1], HIT + 0.05)
	assert_eq(vs[0].enemy_sprite().position, a)

# 행위자 동작 장: 에디터에선 AnimatedSprite2D 가 돌지 않으므로 Actor:animation 키에서 지난 시간으로 장을 정한다 (2026-12-07)
# 홍연 연출 예시 = 날아차기 (기본 공격, 2026-12-26)
const HONG_KICK := "res://Scenes/performances/hongyeon/hongyeon_flykick.tscn"
# 카드가 쓰지 않는 연출 (기본 연출로 행위자를 찾는지 볼 때)
const UNUSED_PERF := "res://Scenes/performances/hongyeon/hongyeon_mark.tscn"

func _hong_source(v: PerformanceStageView) -> Node:
	var src: Node = load(HONG_KICK).instantiate()
	add_child_autofree(src)
	v.set_source(src)
	return src

# Actor:frame 트랙 없이 동작 키만 있는 연출 (0초 attack → 1.25초 idle)
func _anim_only_source(v: PerformanceStageView) -> Node:
	var src: Node = load(HONG_KICK).instantiate()
	var a := Animation.new()
	a.length = 1.3
	var t := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(t, ^"Actor:animation")
	a.value_track_set_update_mode(t, Animation.UPDATE_DISCRETE)
	a.track_insert_key(t, 0.0, &"attack")
	a.track_insert_key(t, 1.25, &"idle")
	var lib := AnimationLibrary.new()
	lib.add_animation(&"perform", a)
	var ap: AnimationPlayer = src.get_node("AnimationPlayer")
	ap.remove_animation_library(&"")
	ap.add_animation_library(&"", lib)
	add_child_autofree(src)
	v.set_source(src)
	return src

func test_actor_attack_frame_follows_timeline():
	var v := _view()
	var src := _anim_only_source(v)
	_scrub(v, src, 0.35)
	var a: AnimatedSprite2D = v.mirror().get_node("Actor")
	assert_eq(a.animation, &"attack")
	assert_eq(a.frame, 3)
	_scrub(v, src, 1.0)
	assert_eq(a.frame, 9, "마지막 장에서 멈춤 (반복 아님)")
	_scrub(v, src, 1.3)
	assert_eq(a.animation, &"idle")
	assert_eq(a.frame, 0)

# Actor:frame 트랙이 있으면 그 키대로 (홍연 날아차기: 0.34초 3번 장, 0.43초 5번 장)
func test_actor_frame_track_used_as_keyed():
	var v := _view()
	var src := _hong_source(v)
	_scrub(v, src, 0.37)
	var a: AnimatedSprite2D = v.mirror().get_node("Actor")
	assert_eq(a.animation, &"flykick")
	assert_eq(a.frame, 3)
	_scrub(v, src, 0.6)
	assert_eq(a.frame, 5)

func test_actor_frame_at_loops_and_clamps():
	var frames := SpriteFrames.new()
	frames.add_animation(&"run")
	for i in 3:
		frames.add_frame(&"run", PlaceholderTexture2D.new())
	frames.set_animation_speed(&"run", 10.0)
	frames.set_animation_loop(&"run", true)
	assert_eq(PerformanceStageView.frame_after(frames, &"run", 0.25), 2)
	assert_eq(PerformanceStageView.frame_after(frames, &"run", 0.35), 0, "반복이면 처음으로")
	frames.set_animation_loop(&"run", false)
	assert_eq(PerformanceStageView.frame_after(frames, &"run", 5.0), 2, "반복 아니면 마지막 장")

func test_default_actor_from_unit_default_performance():
	assert_eq(PerformanceStageView.default_actor(load(BATTLE), UNUSED_PERF, "res://cards/data/"), 0)
	var data: BattleData = load(BATTLE).duplicate()
	# 카드가 안 쓰는 연출을 기본 공격으로 가진 유닛을 두 번째로
	var slot: BattleSlot = data.allies[0].duplicate()
	slot.unit = slot.unit.duplicate()
	slot.unit.attack_performance = load(UNUSED_PERF)
	var allies: Array[BattleSlot] = [data.allies[1], slot]
	data.allies = allies
	assert_eq(PerformanceStageView.default_actor(data, UNUSED_PERF, "res://cards/data/"), 1)

# 임팩트 프레임 (2026-12-07): 막대가 impact 키 ~ 키 + time 사이면 검은 판 + 행위자·적 실루엣
const SILHOUETTE := preload("res://Scripts/performances/impact_silhouette.gdshader")

func _fist_with_impact(v: PerformanceStageView) -> Node:
	var src := _fist()
	var ap: AnimationPlayer = src.get_node("AnimationPlayer")
	var a: Animation = ap.get_animation(&"perform").duplicate()
	var t := a.add_track(Animation.TYPE_METHOD)
	a.track_set_path(t, ^".")
	a.track_insert_key(t, HIT, {"method": &"impact", "args": [0.1]})
	var lib := AnimationLibrary.new()
	lib.add_animation(&"perform", a)
	ap.remove_animation_library(&"")
	ap.add_animation_library(&"", lib)
	v.set_source(src)
	return src

func _sil(n: CanvasItem) -> bool:
	return n.material is ShaderMaterial and (n.material as ShaderMaterial).shader == SILHOUETTE

func test_impact_window_silhouettes_in_view():
	var v := _view()
	var src := _fist_with_impact(v)
	_scrub(v, src, HIT + 0.05)
	assert_true(v.get_node("%ImpactBack").visible)
	assert_true(_sil(v.mirror().get_node("Actor")), "행위자 실루엣")
	assert_true(_sil(v.enemy_sprite()), "적 실루엣")
	_scrub(v, src, HIT + 0.15)
	assert_false(v.get_node("%ImpactBack").visible)
	assert_false(_sil(v.mirror().get_node("Actor")))
	assert_false(_sil(v.enemy_sprite()))

# 리뷰 지적 (2026-12-07): 원본이 set_source 없이 지워지면 임팩트 모양을 끈다
func test_impact_off_when_source_freed():
	var v := _view()
	var src := _fist_with_impact(v)
	_scrub(v, src, HIT + 0.05)
	assert_true(v.get_node("%ImpactBack").visible)
	src.free()
	v.sync()
	assert_false(v.get_node("%ImpactBack").visible)

# 리뷰 지적: 임팩트 중에 무대를 다시 만들어도 새 행위자·적이 실루엣
func test_impact_kept_after_rebuild():
	var v := _view()
	var src := _fist_with_impact(v)
	_scrub(v, src, HIT + 0.05)
	v.set_battle(load(BATTLE))
	v.sync()
	assert_true(_sil(v.mirror().get_node("Actor")))
	assert_true(_sil(v.enemy_sprite()))

func test_impact_at_reads_method_keys():
	var a := Animation.new()
	var t := a.add_track(Animation.TYPE_METHOD)
	a.track_set_path(t, ^".")
	a.track_insert_key(t, 0.2, {"method": &"impact", "args": [0.1]})
	assert_false(PerformanceStageView.impact_at(a, 0.19))
	assert_true(PerformanceStageView.impact_at(a, 0.2))
	assert_true(PerformanceStageView.impact_at(a, 0.29))
	assert_false(PerformanceStageView.impact_at(a, 0.31))

# 방향 있는 화면 흔들림 (2026-12-07): 독도 행위자 → 적 방향으로
func test_attack_direction_toward_enemy():
	var v := _view()
	var src := _fist()
	v.set_source(src)
	_scrub(v, src, HIT)
	var d := v.attack_direction()
	assert_almost_eq(d.length(), 1.0, 0.001)
	assert_gt(d.x, 0.5)

func test_camera_push_reads_card_value():
	var v := _view()
	var src := _fist()
	src.set(&"camera_push", 40.0)
	v.set_source(src)
	assert_eq(v._reaction(&"camera_push"), 40.0)
	src.set(&"camera_push", -1.0)
	assert_eq(v._reaction(&"camera_push"), 0.0, "0 미만 = 공통값 (끔)")

func test_enemy_hit_animation_shown_after_hit():
	var data: BattleData = load(BATTLE).duplicate()
	var foe := BattleSlot.new()
	foe.unit = UnitData.new()
	foe.cell = data.enemies[0].cell
	var frames := SpriteFrames.new()
	for anim in [&"idle", &"hit"]:
		if not frames.has_animation(anim):
			frames.add_animation(anim)
		frames.add_frame(anim, PlaceholderTexture2D.new())
		frames.add_frame(anim, PlaceholderTexture2D.new())
	frames.set_animation_speed(&"hit", 10.0)
	frames.set_animation_loop(&"hit", false)
	foe.unit.battle_frames = frames
	var enemies: Array[BattleSlot] = [foe]
	data.enemies = enemies
	var v: PerformanceStageView = load(VIEW).instantiate()
	add_child_autofree(v)
	v.set_battle(data)
	var src := _fist()
	v.set_source(src)
	_scrub(v, src, HIT + 0.15)  # 10fps 두 장 → 두 번째 장
	assert_eq(v.enemy_sprite().animation, &"hit")
	assert_eq(v.enemy_sprite().frame, 1)
	_scrub(v, src, HIT - 0.1)
	assert_eq(v.enemy_sprite().animation, &"idle")

func test_playing_through_hit_slows_source_then_release():
	var vs := _with_source()
	var ap: AnimationPlayer = vs[1].get_node("AnimationPlayer")
	ap.play(&"perform")
	ap.seek(HIT - 0.02, true)
	vs[0].sync()
	ap.seek(HIT + 0.01, true)
	vs[0].sync()
	assert_lt(ap.speed_scale, 1.0)
	vs[0].release_slowmo()
	assert_eq(ap.speed_scale, 1.0)

# 완전 정지 → 슬로모션 (2026-12-07)
func test_playing_through_hit_freezes_then_slows():
	var vs := _with_source()
	vs[1].hitstop_freeze = 0.1
	vs[1].hitstop_time = 0.3
	vs[1].hitstop_speed = 0.2
	var ap: AnimationPlayer = vs[1].get_node("AnimationPlayer")
	ap.play(&"perform")
	ap.seek(HIT - 0.02, true)
	vs[0].sync()
	ap.seek(HIT + 0.01, true)
	vs[0].sync()
	assert_eq(ap.speed_scale, 0.0)
	# 연출 화면은 실제 시계(Time.get_ticks_msec)로 재므로 실제 시간으로 기다린다 (헤드리스 wait_seconds 는 실제보다 짧음)
	var until := Time.get_ticks_msec() + 150
	while Time.get_ticks_msec() < until:
		await wait_process_frames(1)
	vs[0].sync()
	assert_almost_eq(ap.speed_scale, 0.2, 0.001)
	vs[0].release_slowmo()
	assert_eq(ap.speed_scale, 1.0)

func test_slowmo_ends_by_itself():
	var vs := _with_source()
	# 슬로우모션 시간을 테스트가 정한다 — 돌주먹 씬의 카드별 값(지금 0.5초)은 연출 조정으로 바뀌므로 기대지 않는다
	vs[1].hitstop_time = 0.1
	var ap: AnimationPlayer = vs[1].get_node("AnimationPlayer")
	ap.play(&"perform")
	ap.seek(HIT - 0.02, true)
	vs[0].sync()
	ap.seek(HIT + 0.01, true)
	vs[0].sync()
	await wait_seconds(0.3)
	vs[0].sync()
	assert_eq(ap.speed_scale, 1.0)

func test_scrubbing_through_hit_does_not_slow():
	# 막대 끌기(재생 아님)는 슬로우모션·소리 없이 모양만
	var vs := _with_source()
	_scrub(vs[0], vs[1], HIT - 0.02)
	_scrub(vs[0], vs[1], HIT + 0.01)
	assert_eq((vs[1].get_node("AnimationPlayer") as AnimationPlayer).speed_scale, 1.0)

func test_playing_through_hit_shakes_screen_and_sets_sound():
	var vs := _with_source()
	var snd := AudioStreamWAV.new()
	vs[1].hit_sound = snd
	var ap: AnimationPlayer = vs[1].get_node("AnimationPlayer")
	ap.play(&"perform")
	ap.seek(HIT - 0.02, true)
	vs[0].sync()
	ap.seek(HIT + 0.01, true)
	vs[0].sync()
	assert_true(vs[0].is_screen_shaking())
	assert_eq((vs[0].get_node("%HitSound") as AudioStreamPlayer).stream, snd)
	vs[0].release_slowmo()

# --- 치명타 강조 미리보기 (2026-11-21): 위 줄 "치명타" 체크 → ▶ 중 show_results 키를 지날 때 치명타 강조 ---

# hit 0.1초, 결과 0.3초 — 결과 키만 지나가게 해서 hit 반응과 섞이지 않게
func _crit_source(v: PerformanceStageView) -> Node:
	var p := PerfBuild.build([[0.1, "hit", []], [0.3, "show_results", []]], 0.6)
	add_child_autofree(p)
	v.set_source(p)
	return p

func _play_across(v: PerformanceStageView, src: Node, from: float, to: float) -> AnimationPlayer:
	var ap: AnimationPlayer = src.get_node("AnimationPlayer")
	ap.play(&"perform")
	ap.seek(from, true)
	v.sync()
	ap.seek(to, true)
	v.sync()
	return ap

func test_crit_check_off_no_emphasis_at_results():
	var v := _view()
	var src := _crit_source(v)
	var ap := _play_across(v, src, 0.25, 0.31)
	assert_eq(ap.speed_scale, 1.0)
	assert_false(v.is_screen_shaking())

func test_crit_check_on_emphasis_at_results():
	var v := _view()
	var src := _crit_source(v)
	(v.get_node("%CritCheck") as CheckBox).button_pressed = true
	var ap := _play_across(v, src, 0.25, 0.31)
	assert_lt(ap.speed_scale, 1.0)
	assert_true(v.is_screen_shaking())
	v.release_slowmo()

# 2026-11-25: 인스펙터에서 바꾼 스머지 값이 연출 화면 복제본에도 바로 들어간다 (씬을 다시 열지 않아도)
func test_smear_values_follow_source():
	var vs := _with_source()
	var src_smear: SmearDriver = vs[1].get_node("Actor/Smear")
	src_smear.length_ratio = 1.5
	src_smear.max_length = 900.0
	src_smear.decay_time = 0.4
	src_smear.min_move = 5.0
	vs[0].sync()
	var m: SmearDriver = vs[0].mirror().get_node("Actor/Smear")
	assert_eq([m.length_ratio, m.max_length, m.decay_time, m.min_move], [1.5, 900.0, 0.4, 5.0])


# 유닛 그림 배율·필터는 게임(UnitToken)과 같게: 틀 배율 × battle_scale, 픽셀 그림이면 Nearest (2026-12-06 — 128px 시트가 1/10 로 보이던 문제)
func test_unit_sprites_use_battle_scale_like_game():
	var v := _view()
	var data: BattleData = load(BATTLE)
	var token: Node = load("res://Scenes/ui/battle_screen/unit_token.tscn").instantiate()
	var base: Vector2 = token.find_child("Sprite", true, false).scale
	token.free()
	var ally: UnitData = data.allies[0].unit
	assert_almost_eq(v.ally_sprite(0).scale.x, base.x * ally.battle_scale, 0.0001)
	var expect := CanvasItem.TEXTURE_FILTER_NEAREST if ally.battle_pixel_art else CanvasItem.TEXTURE_FILTER_PARENT_NODE
	assert_eq(v.ally_sprite(0).texture_filter, expect)
	var enemy: UnitData = data.enemies[0].unit
	assert_almost_eq(v.enemy_sprite().scale.x, base.x * enemy.battle_scale, 0.0001)

# 연기(SmokePuff, 2026-12-09): 독에선 Call Method 키가 안 불리므로 puff 키에서 지난 시간으로 보이기·장
func _puff_source(v: PerformanceStageView, scene := "res://Scenes/performances/smoke_puff.tscn") -> Node:
	var src: Node = load(HONG_KICK).instantiate()
	var p: Node = load(scene).instantiate()
	p.name = "PuffTest"
	src.add_child(p)
	var a: Animation = src.get_node("AnimationPlayer").get_animation(&"perform").duplicate()
	var t := a.add_track(Animation.TYPE_METHOD)
	a.track_set_path(t, ^"PuffTest")
	a.track_insert_key(t, 0.2, {"method": &"puff", "args": []})
	var lib := AnimationLibrary.new()
	lib.add_animation(&"perform", a)
	var ap: AnimationPlayer = src.get_node("AnimationPlayer")
	ap.remove_animation_library(&"")
	ap.add_animation_library(&"", lib)
	add_child_autofree(src)
	v.set_source(src)
	return src

func test_puff_shown_only_after_key_for_its_length():
	var v := _view()
	var src := _puff_source(v)
	_scrub(v, src, 0.1)
	var m: AnimatedSprite2D = v.mirror().get_node("PuffTest")
	assert_false(m.visible, "키 전")
	_scrub(v, src, 0.2 + 2.5 / 25.0)
	assert_true(m.visible)
	assert_eq(m.frame, 2)
	_scrub(v, src, 0.2 + 9.5 / 25.0)
	assert_false(m.visible, "재생 끝")

# 눈빛(EyeGlare, 2026-12-11): 연기와 같은 puff 키, 독에선 지난 시간으로 preview_at
func test_eye_glare_shown_only_after_key_for_its_length():
	var v := _view()
	var src := _puff_source(v, "res://Scenes/performances/eye_glare.tscn")
	var m: EyeGlare = v.mirror().get_node("PuffTest")
	_scrub(v, src, 0.1)
	assert_false(m.visible, "키 전")
	_scrub(v, src, 0.3)
	assert_true(m.visible)
	var length: float = src.get_node("PuffTest").length()  # 복제본엔 AnimationPlayer 가 없어 원본에서
	assert_gt(length, 0.0)
	_scrub(v, src, 0.2 + length + 0.05)
	assert_false(m.visible, "재생 끝")

# 피격 이펙트 (2026-12-09): hit 키 시각부터 이펙트 재생 길이 동안 적 자리에 지난 시간의 장 (hit_spark 8장)
func test_hit_effect_shown_at_enemy_after_hit_key():
	var v := _view()
	var src := _hong_source(v)
	src.set(&"hit_effect", load("res://Scenes/performances/hit_spark.tscn"))  # 공통값은 지금 비어 있음 (2026-12-09 뺌)
	_scrub(v, src, 0.4)
	var fx := v.hit_fx() as AnimatedSprite2D
	assert_not_null(fx)
	if fx == null:
		return
	assert_false(fx.visible, "hit 전")
	var fps := fx.sprite_frames.get_animation_speed(fx.animation)  # 속도는 씬 값을 따름
	_scrub(v, src, 0.43 + 2.5 / fps)
	assert_true(fx.visible)
	assert_eq(fx.frame, 2)
	assert_almost_eq(_in_world(v, fx), _sprite_center_in_world(v, v.enemy_sprite()), EPS, "적 그림 가운데")
	_scrub(v, src, 0.43 + 8.5 / fps)
	assert_false(fx.visible, "재생 끝")

# 독이 열린 채 이펙트 씬을 고쳐 저장하면(같은 PackedScene 이 다시 pack 됨) 미리보기 그림도 새 값으로
func test_hit_effect_follows_scene_resave():
	var v := _view()
	var src := _hong_source(v)
	var fx_scene := PackedScene.new()
	var a := AnimatedSprite2D.new()
	a.sprite_frames = load("res://Scenes/performances/hit_spark.tscn").instantiate().sprite_frames
	a.offset = Vector2(0, -10)
	fx_scene.pack(a)
	src.set(&"hit_effect", fx_scene)
	_scrub(v, src, 0.5)
	assert_eq((v.hit_fx() as AnimatedSprite2D).offset, Vector2(0, -10))
	a.offset = Vector2(0, -50)
	fx_scene.pack(a)
	a.free()
	_scrub(v, src, 0.5)
	assert_eq((v.hit_fx() as AnimatedSprite2D).offset, Vector2(0, -50))

# 파티클 피격 이펙트 (불똥, 2026-12-09): ▶ 로 hit 키를 지날 때 적 자리에 한 번, 공격 방향으로
func test_playing_through_hit_spawns_burst_at_enemy():
	var vs := _with_source()
	vs[1].set(&"hit_effect", load("res://Scenes/performances/hit_burst.tscn"))
	_play_across(vs[0], vs[1], HIT - 0.02, HIT + 0.01)
	var bursts: Array = vs[0].world().get_children().filter(func(c): return c is HitBurst)
	assert_eq(bursts.size(), 1)
	if bursts.size() == 1:
		assert_almost_eq(_in_world(vs[0], bursts[0]), _sprite_center_in_world(vs[0], vs[0].enemy_sprite()), EPS, "적 그림 가운데")
		var dir: Vector2 = vs[0].attack_direction()
		assert_almost_eq(bursts[0].get_node("Sparks").direction, dir, Vector2(0.001, 0.001))
	vs[0].release_slowmo()

func test_no_hit_effect_spawns_no_burst():
	var vs := _with_source()
	vs[1].set(&"no_hit_effect", true)
	_play_across(vs[0], vs[1], HIT - 0.02, HIT + 0.01)
	assert_eq(vs[0].world().get_children().filter(func(c): return c is HitBurst).size(), 0)
	vs[0].release_slowmo()

func test_scrubbing_through_hit_spawns_no_burst():
	var vs := _with_source()
	vs[1].set(&"hit_effect", load("res://Scenes/performances/hit_burst.tscn"))
	_scrub(vs[0], vs[1], HIT + 0.05)
	assert_eq(vs[0].world().get_children().filter(func(c): return c is HitBurst).size(), 0)

# 피 튀기기 (BloodBurst, 2026-12-27): 무작위 파티클이라 ▶ 로 puff 키를 지날 때만, 막대를 끌 때는 없음
func test_playing_through_blood_key_bursts_once():
	var v := _view()
	var src := _puff_source(v, "res://Scenes/performances/blood_burst.tscn")
	var bloods := func(): return v.world().find_children("*", "BloodBurst", true, false).filter(func(c): return c.get_children().any(func(p): return p.emitting))
	_scrub(v, src, 0.25)
	assert_eq(bloods.call().size(), 0, "막대 끌기")
	_play_across(v, src, 0.15, 0.21)
	assert_eq(bloods.call().size(), 1)

# 그림 s 의 원래 자리 가운데 (창의 World 좌표 — 피격 반응의 넉백·흔들림은 뺌)
func _sprite_center_in_world(v: PerformanceStageView, s: AnimatedSprite2D) -> Vector2:
	var base := SpritePivot.foot_offset(s.sprite_frames, (v.get_node("%UnitTemplate/Sprite") as AnimatedSprite2D).offset)
	# 찌그러짐 전 원래 배율 기준 (게임 UnitToken.center_of 와 같게, 2026-12-09)
	var g: Vector2 = (s.get_parent() as Node2D).get_global_transform() * (Transform2D(0.0, v._enemy_rest_scale(), 0.0, Vector2.ZERO) * base)
	return v.world().get_global_transform().affine_inverse() * g


## 발광 겹침 그림 (2026-12-21): 미리보기 유닛 그림과 행위자 미러에도 발광 묶음이 들어간다
func _hong_index(data: BattleData) -> int:
	for i in data.allies.size():
		if data.allies[i].unit and data.allies[i].unit.resource_path.ends_with("hongyeon.tres"):
			return i
	return -1


func test_ally_sprite_gets_emission_frames():
	var v := _view()
	var i := _hong_index(load(BATTLE))
	assert_ne(i, -1)
	var e := v.ally_sprite(i).get_node_or_null(^"Emission") as EmissionOverlay
	assert_not_null(e)
	if e:
		assert_eq(e.sprite_frames, (load("res://entities/units/hongyeon/hongyeon.tres") as UnitData).battle_emission_frames)


func test_mirror_actor_gets_emission_frames():
	var v := _view()
	var src: Node2D = load(HONG_KICK).instantiate()
	add_child_autofree(src)
	v.set_source(src)
	v.set_actor(_hong_index(load(BATTLE)))
	v.sync()
	var e := v.mirror().get_node_or_null(^"Actor/Emission") as EmissionOverlay
	assert_not_null(e)
	if e:
		assert_eq(e.sprite_frames, (load("res://entities/units/hongyeon/hongyeon.tres") as UnitData).battle_emission_frames)
