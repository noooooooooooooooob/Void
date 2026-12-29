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

func _names(list: OptionButton) -> Array:
	return range(list.item_count).map(func(i): return list.get_item_text(i))

# 목록에서 text 줄을 고른 것처럼 (사람이 고르면 item_selected 가 나온다)
func _pick(p: PerformancePreview, node: String, text: String) -> void:
	var list: OptionButton = p.get_node(node)
	var i := _names(list).find(text)
	assert_gt(i, -1, "%s 에 %s 가 있어야 함" % [node, text])
	list.select(i)
	list.item_selected.emit(i)

func _screen(p: PerformancePreview) -> BattleScreen:
	return p.get_node("BattleScreen")

# 카드 목록 = 그 캐릭터의 카드. 연출 있는 카드가 앞 (2026-12-28)
func test_cards_for_unit():
	var hong: UnitData = load(HONGYEON)
	var names := PerformancePreview.cards_for(hong).map(func(c): return c.loc_name())
	assert_has(names, "할퀴기")
	assert_has(names, "광란", "덱에 없어도 캐릭터 카드면 든다")
	assert_has(names, "방어", "연출이 없어도 든다")
	assert_does_not_have(names, "돌주먹", "다른 캐릭터 카드")
	assert_gt(names.find("방어"), names.find("흡혈"), "연출 없는 카드는 뒤")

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


# --- 무대 고르기 (2026-12-28, 설계 2026-12-28-performance-preview-setup-design.md) ---

func test_only_actor_and_target_stand():
	var p := _preview(SCRATCH)
	await wait_process_frames(2)
	var us := _screen(p).session.battle.units
	assert_eq(us.map(func(u): return u.data.loc_name()), ["홍연", "빈 근위병"])

func test_pick_actor_changes_cards():
	var p := _preview(SCRATCH)
	_pick(p, "%ActorList", "브람 웰번")
	assert_eq(p.actor_unit().loc_name(), "브람 웰번")
	assert_has(_names(p.get_node("%CardList")), "돌주먹")
	assert_does_not_have(_names(p.get_node("%CardList")), "할퀴기")
	assert_eq(_screen(p).session.battle.units[0].data.loc_name(), "브람 웰번")

func test_pick_cells():
	var p := _preview(SCRATCH)
	_pick(p, "%ActorCellList", "1,2")
	_pick(p, "%TargetCellList", "2,2")
	var us := _screen(p).session.battle.units
	assert_eq([us[0].cell, us[1].cell], [Vector2i(1, 2), Vector2i(2, 2)])

func test_pick_target():
	var p := _preview(SCRATCH)
	_pick(p, "%TargetList", "분수 가고일")
	assert_eq(_screen(p).session.battle.units[1].data.loc_name(), "분수 가고일")

func test_pick_background_then_plays():
	var p := _preview(SCRATCH)
	_pick(p, "%BackgroundList", "mountain_shrine")
	await wait_process_frames(2)
	assert_eq(_screen(p).battle_data.background.resource_path, "res://Scenes/backgrounds/mountain_shrine.tscn")
	watch_signals(p)
	p.play_once()
	await wait_for_signal(p.preview_finished, 5.0)
	assert_signal_emitted(p, "preview_finished")

func test_melee_on_other_row_shows_notice():
	var p := _preview(SCRATCH)
	_pick(p, "%TargetCellList", "3,0")
	p.play_once()
	assert_false(_screen(p).get_node("%PerformanceQueue").is_busy())
	assert_ne(p.get_node("%Notice").text, "")
	_pick(p, "%TargetCellList", "3,1")
	p.play_once()
	assert_eq(p.get_node("%Notice").text, "")

# 덮치기는 칸을 골라 쓰는 카드: 상대와 같은 행으로 옮겨 가 친다
func test_dash_card_goes_to_target_row():
	var p := _preview("res://cards/data/홍연/덮치기.tres")
	_pick(p, "%TargetCellList", "3,0")
	p.play_once()
	assert_true(_screen(p).get_node("%PerformanceQueue").is_busy())
	assert_eq(_screen(p).session.battle.units[0].cell, Vector2i(3, 0))
	assert_lt(_screen(p).session.battle.units[1].hp, 45)

# 연출이 없는 카드도 끝났다고 알린다
func test_card_without_performance_finishes():
	var p := _preview("res://cards/data/common/방어.tres")
	await wait_process_frames(2)
	watch_signals(p)
	p.play_once()
	await wait_for_signal(p.preview_finished, 3.0)
	assert_signal_emitted(p, "preview_finished")

func test_ultimate_button_plays_only_with_performance():
	var p := _preview(SCRATCH)
	await wait_process_frames(2)
	var s := _screen(p)
	var actor: BattleUnit = s.session.battle.units[0]
	var foe: BattleUnit = s.session.battle.units[1]
	var button: Button = s._rows[actor].get_node("%UltimateButton")
	assert_true(button.visible)
	assert_eq(button.disabled, actor.data.ultimate_performance == null)
	assert_false(s._rows[foe].get_node("%UltimateButton").visible, "적 줄에는 없음")
	# 궁극기 연출이 있는 캐릭터 (아직 아무도 없어서 다른 연출을 빌린다). 원본 대신 복사본
	var u: UnitData = p.actor_unit().duplicate()
	u.ultimate_performance = load("res://Scenes/performances/hongyeon/hongyeon_awaken.tscn")
	p.set_actor(u)
	s = _screen(p)
	button = s._rows[s.session.battle.units[0]].get_node("%UltimateButton")
	assert_false(button.disabled)
	watch_signals(p)
	button.pressed.emit()
	var q: PerformanceQueue = s.get_node("%PerformanceQueue")
	assert_true(q.is_busy())
	var perf := q.current_performance()
	p.play_ultimate()
	assert_eq(q.current_performance(), perf, "재생 중 다시 누르면 무시")
	await wait_for_signal(p.preview_finished, 6.0)
	assert_signal_emitted(p, "preview_finished")

# 실제 전투 화면의 ★ 는 궁극기 규칙이 있는 아군에게만 (2026-12-28)
func test_battle_screen_shows_ultimate_only_with_rule():
	var s: BattleScreen = load("res://Scenes/ui/battle_screen/battle_screen.tscn").instantiate()
	add_child_autofree(s)
	for u in s._rows:
		assert_eq(s._rows[u].get_node("%UltimateButton").visible, u.side == BattleTypes.Side.ALLY and u.data.ultimate != null)

# 재생 중에 고른 것을 바꾸면 앞 연출이 화면에 남지 않는다
func test_change_while_playing_clears_old_performance():
	var p := _preview(SCRATCH)
	await wait_process_frames(2)
	p.play_once()
	assert_true(_screen(p).get_node("%PerformanceQueue").is_busy())
	_pick(p, "%ActorList", "브람 웰번")
	assert_false(_screen(p).get_node("%PerformanceQueue").is_busy())
	assert_eq(_screen(p).get_node("%PerformanceLayer").get_child_count(), 0)
	watch_signals(p)
	p.play_once()
	await wait_for_signal(p.preview_finished, 5.0)
	assert_signal_emitted(p, "preview_finished")

# 도구 창이 ★ 버튼을 가리지 않는다 (신사 정원은 상태 줄 자리가 다르다)
func test_panel_does_not_cover_ultimate_button():
	for bg in ["castle", "shrine_garden"]:
		var p := _preview(SCRATCH)
		_pick(p, "%BackgroundList", bg)
		await wait_process_frames(3)
		var s := _screen(p)
		var button: Button = s._rows[s.session.battle.units[0]].get_node("%UltimateButton")
		var panel: Control = p.get_node("PanelLayer/Panel")
		assert_false(panel.get_global_rect().intersects(button.get_global_rect()), bg)
