extends GutTest
# 연출 미리보기 씬: 연출 있는 카드를 실제 전투 화면에서 바로 써서 반복 재생한다.

const SCENE := "res://Scenes/performances/performance_preview.tscn"
const STONE_FIST := "res://cards/data/브람/돌주먹.tres"
const SCRATCH := "res://cards/data/홍연/할퀴기.tres"
const HONGYEON := "res://entities/units/hongyeon/hongyeon.tres"

func _preview(card_path := STONE_FIST) -> PerformancePreview:
	var p: PerformancePreview = load(SCENE).instantiate()
	p.card = load(card_path) if card_path != "" else null
	p.autoplay = false
	add_child_autofree(p)
	return p

func after_each():
	Engine.time_scale = 1.0

func test_lists_only_cards_with_performance():
	var cs := PerformancePreview.performance_cards("res://cards/data/")
	assert_true(cs.any(func(c): return c.loc_name() == "돌주먹"))
	assert_true(cs.all(func(c): return c.performance != null))

# 카드 전용 연출이 없어도, 그 카드를 가진 유닛의 분류별 기본 연출이 있으면 목록에 든다 (2026-12-07)
func test_lists_cards_with_owner_default_performance():
	var hong: UnitData = load(HONGYEON)
	var cs := PerformancePreview.performance_cards("res://cards/data/", [hong])
	assert_true(cs.any(func(c): return c.loc_name() == "할퀴기"))
	assert_true(cs.any(func(c): return c.loc_name() == "타격"))
	assert_false(cs.any(func(c): return c.loc_name() == "방어"), "방어(스킬)는 홍연 기본 연출 없음")
	assert_true(cs.any(func(c): return c.loc_name() == "돌주먹"), "카드 전용 연출은 그대로")

func test_default_performance_card_in_preview_list():
	var p := _preview(SCRATCH)
	var list: OptionButton = p.get_node("%CardList")
	assert_eq(list.get_item_text(list.selected), "할퀴기")
	assert_eq(p.actor_unit().loc_name(), "홍연")

func test_default_performance_card_plays():
	var p := _preview(SCRATCH)
	await wait_process_frames(2)
	watch_signals(p)
	p.play_once()
	var q: PerformanceQueue = p.get_node("BattleScreen").get_node("%PerformanceQueue")
	assert_true(q.is_busy())
	await wait_for_signal(p.preview_finished, 5.0)
	assert_signal_emitted(p, "preview_finished")

func test_card_list_filled():
	var p := _preview()
	var list: OptionButton = p.get_node("%CardList")
	assert_gt(list.item_count, 0)
	assert_eq(list.get_item_text(list.selected), "돌주먹")

func test_play_once_runs_performance_and_finishes():
	var p := _preview()
	await wait_process_frames(2)
	watch_signals(p)
	p.play_once()
	var q: PerformanceQueue = p.get_node("BattleScreen").get_node("%PerformanceQueue")
	assert_true(q.is_busy())
	await wait_for_signal(p.preview_finished, 5.0)
	assert_signal_emitted(p, "preview_finished")

func test_actor_is_card_owner():
	var p := _preview()
	assert_eq(p.actor_unit().loc_name(), "브람 웰번")

func test_source_unit_data_untouched():
	var bram: UnitData = load("res://entities/units/bram_welburn/bram_welburn.tres")
	var before := [bram.deck.size(), bram.speed_max, bram.max_sp]
	var p := _preview()
	await wait_process_frames(2)
	p.play_once()
	assert_eq([bram.deck.size(), bram.speed_max, bram.max_sp], before)

func test_loop_replays():
	var p := _preview()
	p.get_node("%LoopCheck").button_pressed = true
	await wait_process_frames(2)
	watch_signals(p)
	p.play_once()
	await wait_for_signal(p.preview_finished, 5.0)
	await wait_process_frames(3)
	assert_true(p.get_node("BattleScreen").get_node("%PerformanceQueue").is_busy())

func test_set_speed_and_restore_on_exit():
	var p: PerformancePreview = load(SCENE).instantiate()
	p.autoplay = false
	add_child(p)
	p.set_speed(0.25)
	assert_eq(Engine.time_scale, 0.25)
	p.free()
	assert_eq(Engine.time_scale, 1.0)

func test_actor_lands_on_target_row_even_right_after_start():
	# 씬이 뜨자마자 재생해도(격자 배치 전) 대상 그림 자리로 가야 한다
	var p := _preview()
	p.play_once()
	await wait_seconds(0.25)
	var s: BattleScreen = p.get_node("BattleScreen")
	var perf: CardPerformance = s.get_node("%PerformanceLayer").get_child(0)
	var foe: BattleUnit = null
	for u in s.session.battle.units:
		if u.data.loc_name() == "빈 근위병":  # 시험 전투의 첫 적 (2026-12-05, 성)
			foe = u
	assert_almost_eq(perf.get_node("%Actor").global_position.y, s._tokens[foe].sprite().global_position.y, 10.0)

func test_scene_nodes_have_names():
	var p: Node = load(SCENE).instantiate()
	var bad := []
	for n in p.find_children("*", "", true, false):
		if n.owner == p and String(n.name).begins_with("@"):
			bad.append(n.name)
	p.free()
	assert_eq(bad, [])


# 혈안 레벨 목록 (2026-12-28): 본능의 발톱은 레벨 + 1 번 때린다
func test_level_list_sets_hit_count():
	var p := _preview("res://cards/data/홍연/본능의 발톱.tres")
	await wait_process_frames(2)
	p.get_node("%LevelList").select(2)
	var shown := []
	(p.get_node("BattleScreen") as BattleScreen).damage_shown.connect(func(_u, n): shown.append(n))
	p.play_once()
	await wait_for_signal(p.preview_finished, 6.0)
	assert_eq(shown.size(), 3)
