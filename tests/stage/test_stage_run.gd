extends GutTest
# 의뢰 한 판의 상태: 파티 체력 유지, HP 0 제외, 어떤 방을 보여줄지.

const K := StageNode.Kind
const StageRunScript := preload("res://Scripts/stage/stage_run.gd")

func _run() -> Node:
	var r: Node = StageRunScript.new()
	autofree(r)
	r.start_run(3)
	return r

func _run_node() -> Node:
	return autofree(StageRunScript.new())

func _node_of(r: Node, kind: StageNode.Kind) -> StageNode:
	for n in r.progress.nodes:
		if n.kind == kind:
			return n
	return null

func test_not_active_until_started():
	var r: Node = StageRunScript.new()
	autofree(r)
	assert_false(r.is_active())
	assert_false(r.in_battle())

func test_start_run_makes_full_hp_ally_party():
	var r := _run()
	assert_true(r.is_active())
	assert_gt(r.party.size(), 0)
	for u in r.party:
		assert_eq(u.side, BattleTypes.Side.ALLY)
		assert_eq(u.hp, u.get_stat(BattleTypes.Stat.HP))

func test_living_party_excludes_zero_hp():
	var r := _run()
	var fallen: BattleUnit = r.party[0]
	fallen.hp = 0
	assert_false(fallen in r.living_party())
	assert_eq(r.living_party().size(), r.party.size() - 1)

func test_in_battle_only_while_entering_battle_node():
	var r := _run()
	assert_false(r.in_battle())
	r.progress.entering = _node_of(r, K.BATTLE)
	assert_true(r.in_battle())
	r.progress.entering = _node_of(r, K.EVENT)
	assert_false(r.in_battle())
	r.progress.entering = _node_of(r, K.BOSS)
	assert_true(r.in_battle())

# 이벤트·버려진 짐·휴식은 저마다 방 화면이 있다
func test_every_room_has_its_scene():
	var r := _run()
	for pair in [[K.EVENT, r.EVENT_SCENE], [K.LOOT, r.LOOT_SCENE], [K.REST, r.REST_SCENE]]:
		var node := _node_of(r, pair[0])
		r.progress.entering = node
		assert_false(r.in_battle())
		assert_eq(r.scene_for(node), pair[1])
		assert_true(ResourceLoader.exists(pair[1]), pair[1])

func test_rest_heals_living_members_up_to_max():
	var r := _run()
	var max_hp: int = r.party[0].get_stat(BattleTypes.Stat.HP)
	r.party[0].hp = 7
	r.party[1].hp = 0
	r.rest_party()
	assert_eq(r.party[0].hp, 7 + floori(max_hp * r.EXPLORE.rest_heal_percent / 100.0))
	assert_eq(r.party[1].hp, 0, "쓰러진 파티원은 회복하지 않는다")
	r.party[0].hp = max_hp
	r.rest_party()
	assert_eq(r.party[0].hp, max_hp)

func test_event_choices():
	var r := _run()
	r.party[0].hp = 20
	r.party[1].hp = 3
	r.event_take_shards()
	assert_eq(r.party[0].hp, 20 - r.EXPLORE.event_hp_loss)
	assert_eq(r.party[1].hp, 1, "1 은 남는다")
	assert_eq(r.wallet.shards, r.EXPLORE.event_shards)
	var lamp: int = r.progress.lamp
	r.event_take_lamp()
	assert_eq(r.progress.lamp, lamp + r.EXPLORE.event_lamp)

# 고르기 전에 보여 주는 값과 실제로 남는 값이 같다
func test_event_preview_matches_the_result():
	var r := _run()
	r.party[0].hp = 20
	r.party[1].hp = 3
	var shown: Array = r.living_party().map(func(u): return r.event_hp_after(u))
	r.event_take_shards()
	assert_eq(r.living_party().map(func(u): return u.hp), shown)

func _stand_on(r: Node, node: StageNode) -> void:
	r.progress.at = r.progress.nodes.find(node)

func test_loot_gives_lamp_or_shards():
	var r := _run()
	var seen := {}
	for n in r.progress.nodes:
		if n.kind != K.LOOT:
			continue
		var lamp: int = r.progress.lamp
		var shards: int = r.wallet.shards
		_stand_on(r, n)
		var was_lamp: bool = r.pick_loot()
		seen[was_lamp] = true
		assert_true(n.cleared)
		assert_eq(r.progress.lamp - lamp, r.EXPLORE.loot_lamp if was_lamp else 0)
		assert_eq(r.wallet.shards - shards, 0 if was_lamp else r.EXPLORE.loot_shards)
	assert_eq(seen.size(), 2, "등불 짐과 조각 짐이 다 있다")

# 방 화면은 챙기는 것과 칸을 끝내는 것을 따로 한다 (결과를 읽을 틈)
func test_take_loot_leaves_the_cell_open():
	var r := _run()
	var node := _node_of(r, K.LOOT)
	node.gives_lamp = false
	_stand_on(r, node)
	r.enter_current()
	r.take_loot()
	assert_eq(r.wallet.shards, r.EXPLORE.loot_shards)
	assert_false(node.cleared)
	r.complete_node()
	assert_true(node.cleared)
	assert_eq(r.wallet.shards, r.EXPLORE.loot_shards, "한 번만 받는다")

func _field_ids(r: Node) -> Array:
	var out: Array = r.field_statuses().map(func(f): return f.status.id)
	out.sort()
	return out

func test_field_statuses_follow_crystals_and_erosion():
	var r: Node = StageRunScript.new()
	autofree(r)
	assert_eq(r.field_statuses().size(), 0, "의뢰 밖에서는 없음")
	r.start_run(3)
	assert_eq(_field_ids(r), ["crystal_rage", "crystal_silence", "crystal_wall"])
	r.progress.erosion = 2
	assert_eq(r.field_statuses()[-1].stacks, 2)
	for n in r.progress.nodes:
		if n.kind == K.CRYSTAL and n.zone == "west":
			_stand_on(r, n)
	r.enter_current()
	assert_true(r.in_battle(), "결정은 수호자 전투부터")
	assert_eq(r.battle_data(), r.DEFAULT_BATTLE)
	r.complete_node()
	var lamp: int = r.progress.lamp
	r.purify()
	assert_eq(r.progress.lamp, lamp + r.EXPLORE.purify_lamp)
	assert_eq(_field_ids(r), ["crystal_rage", "crystal_silence", "erosion"])

func test_every_crystal_zone_has_data():
	for zone in StageGenerator.CRYSTAL_CELLS.values():
		assert_not_null(StageRunScript.EXPLORE.crystal_of(zone), zone)

func test_elite_is_a_normal_battle():
	var r := _run()
	var elite := _node_of(r, K.ELITE)
	r.progress.entering = elite
	assert_eq(r.scene_for(elite), r.BATTLE_SCENE)
	assert_true(r.in_battle())
	assert_false(r.is_boss_battle())
	assert_eq(r.battle_data(), r.DEFAULT_BATTLE)

func test_after_the_boss_comes_the_clear_screen():
	var r := _run()
	assert_eq(r.next_scene(), r.STAGE_MAP_SCENE)
	_node_of(r, K.BOSS).cleared = true
	assert_eq(r.next_scene(), r.CLEAR_SCENE)
	assert_true(ResourceLoader.exists(r.CLEAR_SCENE))

func test_end_run_clears_state_and_new_run_heals():
	var r := _run()
	r.party[0].hp = 1
	r.end_run()
	assert_false(r.is_active())
	assert_eq(r.party.size(), 0)
	r.start_run(3)
	assert_eq(r.party[0].hp, r.party[0].get_stat(BattleTypes.Stat.HP))

# --- 가방과 아이템 드랍 ---

var _tmp_dir := ""

func after_each():
	if _tmp_dir != "":
		for f in DirAccess.get_files_at(_tmp_dir):
			DirAccess.remove_absolute(_tmp_dir.path_join(f))
		DirAccess.remove_absolute(_tmp_dir)
		_tmp_dir = ""

func test_run_starts_with_empty_bag_and_end_clears_it():
	var r := _run()
	assert_eq(r.inventory.items.size(), 0)
	r.inventory.add(ConsumableData.new())
	r.end_run()
	assert_eq(r.inventory.items.size(), 0)

func test_new_run_gets_a_new_empty_bag():
	var r := _run()
	r.inventory.add(ConsumableData.new())
	r.start_run(4)
	assert_eq(r.inventory.items.size(), 0)

func test_drop_never_at_zero_always_at_one():
	var r := _run()
	var pool: Array[ConsumableData] = [ConsumableData.new()]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for i in 50:
		assert_null(r.roll_item_drop(0.0, pool, rng))
		assert_same(r.roll_item_drop(1.0, pool, rng), pool[0])

func test_drop_from_empty_pool_is_null():
	var r := _run()
	var none: Array[ConsumableData] = []
	assert_null(r.roll_item_drop(1.0, none, RandomNumberGenerator.new()))

func test_item_pool_reads_folder_and_missing_folder_is_empty():
	var r := _run()
	_tmp_dir = "user://test_items_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(_tmp_dir)
	for n in ["a", "b"]:
		var item := ConsumableData.new()
		item.name_loc = {"ko": n}
		ResourceSaver.save(item, _tmp_dir.path_join(n + ".tres"))
	ResourceSaver.save(StatusData.new(), _tmp_dir.path_join("status.tres"))
	assert_eq(r.item_pool(_tmp_dir).size(), 2)
	assert_eq(r.item_pool("user://없는_폴더").size(), 0)

func test_is_boss_battle_only_on_boss_node():
	var r := _run()
	assert_false(r.is_boss_battle())
	r.progress.entering = _node_of(r, K.BATTLE)
	assert_false(r.is_boss_battle())
	r.progress.entering = _node_of(r, K.BOSS)
	assert_true(r.is_boss_battle())

# --- 공허 조각 / 보스 전투 데이터 ---

func test_wallet_resets_on_new_run():
	var r := _run()
	r.wallet.add(40)
	r.end_run()
	assert_eq(r.wallet.shards, 0)
	r.start_run(2)
	assert_eq(r.wallet.shards, 0)

func test_boss_node_uses_boss_battle():
	var r := _run()
	r.progress.entering = _node_of(r, K.BOSS)
	assert_eq(r.battle_data(), r.BOSS_BATTLE)
	r.progress.entering = _node_of(r, K.BATTLE)
	assert_eq(r.battle_data(), r.DEFAULT_BATTLE)

func test_shard_rewards_default_and_boss():
	assert_eq(StageRunScript.DEFAULT_BATTLE.shard_reward, 20)
	assert_eq(StageRunScript.BOSS_BATTLE.shard_reward, 50)

func test_scene_for_each_node_kind():
	var r := _run()
	assert_eq(r.scene_for(_node_of(r, K.BATTLE)), r.BATTLE_SCENE)
	assert_eq(r.scene_for(_node_of(r, K.BOSS)), r.BATTLE_SCENE)
	assert_eq(r.scene_for(_node_of(r, K.EVENT)), r.EVENT_SCENE)
	assert_eq(r.scene_for(_node_of(r, K.SHOP)), r.SHOP_SCENE)

func test_run_end_returns_to_office():
	# 의뢰가 끝나면(성공·실패) 시작 화면이 아니라 사무소로 (2026-11-21)
	assert_eq(StageRun.OFFICE_SCENE, "res://Scenes/ui/office_screen/office_screen.tscn")
	assert_true(ResourceLoader.exists(StageRun.OFFICE_SCENE), "사무소 씬이 있어야 함")

func test_start_request_remembers_request_and_starts_run():
	var r: Node = StageRunScript.new()
	autofree(r)
	var req := RequestData.new()
	req.code = "REQ-0312"
	r.start_request(req, 3)
	assert_true(r.is_active())
	assert_eq(r.current_request, req)
	assert_gt(r.party.size(), 0)

func test_battle_background_prefers_request_background():
	var r: Node = StageRunScript.new()
	autofree(r)
	var data := BattleData.new()
	data.background = PackedScene.new()
	assert_eq(r.battle_background(data), data.background, "의뢰 없으면 전투 데이터 배경")
	var req := RequestData.new()
	r.start_request(req, 3)
	assert_eq(r.battle_background(data), data.background, "의뢰에 배경이 없으면 전투 데이터 배경")
	req.background = PackedScene.new()
	assert_eq(r.battle_background(data), req.background, "의뢰 배경이 먼저")
	assert_eq(r.battle_background(null), req.background)

func test_every_example_request_has_a_background():
	for req in RequestData.load_all("res://requests"):
		assert_not_null(req.background, req.code + " 배경")

func test_request_battles_replace_default_and_boss():
	var r: Node = StageRunScript.new()
	autofree(r)
	var req := RequestData.new()
	r.start_request(req, 3)
	r.progress.entering = _node_of(r, K.BATTLE)
	assert_eq(r.battle_data(), r.DEFAULT_BATTLE, "의뢰에 전투가 없으면 기본")
	req.battle = BattleData.new()
	req.boss_battle = BattleData.new()
	assert_eq(r.battle_data(), req.battle)
	r.progress.entering = _node_of(r, K.ELITE)
	assert_eq(r.battle_data(), req.battle, "엘리트도 일반 전투")
	r.progress.entering = _node_of(r, K.BOSS)
	assert_eq(r.battle_data(), req.boss_battle)

# 배경 씬 이름 → 그 배경 적 폴더 (entities/units/enemies/<폴더>/)
const ENEMY_FOLDER_OF := {
	"mountain_shrine": "mountain_shrine", "shrine_garden": "mountain_shrine",
	"castle": "lilac_castle", "purple_room": "void_mirror", "blue_palace": "dream_cathedral",
	"mines": "amethyst_mine", "factory_town": "industrial_rift", "neon_city": "neon_street",
}

func test_example_request_enemies_match_background():
	for req in RequestData.load_all("res://requests"):
		var bg := req.background.resource_path.get_file().get_basename()
		var folder: String = ENEMY_FOLDER_OF[bg]
		for data in [req.battle, req.boss_battle]:
			assert_not_null(data, req.code + " 전투")
			if data == null:
				continue
			assert_gt(data.enemies.size(), 0, req.code + " 적")
			for slot in data.enemies:
				assert_string_contains(slot.unit.resource_path, "/enemies/%s/" % folder, req.code)
		assert_gt(req.boss_battle.shard_reward, req.battle.shard_reward, req.code + " 보스 조각이 더 많음")

func _slot(unit: UnitData, cell: Vector2i) -> BattleSlot:
	var s := BattleSlot.new()
	s.unit = unit
	s.cell = cell
	return s

func test_request_party_replaces_default_party():
	var r: Node = StageRunScript.new()
	autofree(r)
	var req := RequestData.new()
	var u := UnitData.new()
	u.name_loc = {"ko": "의뢰 파티"}
	req.party = [_slot(u, Vector2i(3, 2))]
	r.start_request(req, 3)
	assert_eq(r.party.size(), 1)
	assert_eq(r.party[0].data, u)
	assert_eq(r.party[0].cell, Vector2i(3, 2))
	assert_eq(r.party[0].side, BattleTypes.Side.ALLY)
	assert_eq(r.party[0].hp, r.party[0].get_stat(BattleTypes.Stat.HP))

func test_request_without_party_uses_default_party():
	var r: Node = StageRunScript.new()
	autofree(r)
	r.start_request(RequestData.new(), 3)
	assert_eq(r.party.size(), StageRunScript.DEFAULT_BATTLE.allies.size())

func _party_names(req: RequestData) -> Array:
	var out := []
	for s in req.party:
		out.append(s.unit.resource_path.get_file().get_basename())
	out.sort()
	return out

func test_example_request_parties():
	const FIRST_OFFICE := ["ines_halver", "kasper_holt", "wes_brandt"]
	var with_first_office := []
	for req in RequestData.load_all("res://requests"):
		var names := _party_names(req)
		assert_gt(names.size(), 0, req.code + " 파티")
		var cells := {}
		for s in req.party:
			assert_false(cells.has(s.cell), req.code + " 칸 겹침")
			cells[s.cell] = true
		if names.has("kasper_holt") or names.has("wes_brandt") or names.has("ines_halver"):
			with_first_office.append(req.code)
			assert_eq(names, ["ines_halver", "kasper_holt", "protagonist", "wes_brandt"], "첫 사무소는 넷이 함께")
			assert_string_contains(req.background.resource_path, "mines")
		if req.background.resource_path.contains("castle"):
			assert_eq(names, ["bram_welburn", "hongyeon"], "성은 홍연·브람")
	assert_eq(with_first_office.size(), 1, "첫 사무소 인물은 의뢰 하나에만")

func test_end_run_and_plain_start_clear_request():
	var r: Node = StageRunScript.new()
	autofree(r)
	r.start_request(RequestData.new(), 3)
	r.end_run()
	assert_null(r.current_request)
	r.start_request(RequestData.new(), 3)
	r.start_run(3)
	assert_null(r.current_request, "게시판 없이 시작하면 의뢰 없음")

func test_accept_toggle_and_locked_ignored():
	var r := _run_node()
	var req := RequestData.new()
	req.code = "REQ-1"
	watch_signals(r)
	r.toggle_accepted(req)
	assert_true(r.is_accepted(req))
	assert_signal_emit_count(r, "accepted_changed", 1)
	r.set_accepted(req, true)
	assert_signal_emit_count(r, "accepted_changed", 1, "이미 수락이면 그대로")
	r.toggle_accepted(req)
	assert_false(r.is_accepted(req))
	var locked := RequestData.new()
	locked.code = "REQ-2"
	locked.locked = true
	r.set_accepted(locked, true)
	assert_false(r.is_accepted(locked))

func test_finishing_request_removes_it_from_accepted():
	var r := _run_node()
	var req := RequestData.new()
	req.code = "REQ-1"
	r.set_accepted(req, true)
	r.start_request(req, 3)
	r.finish_run()
	assert_false(r.is_accepted(req))

# 끝낸 의뢰는 게시판의 "끝냄" 도장과 지도의 정화한 곳이 된다 (2026-12-30). 실패하거나 도망치면 아니다
func test_finished_request_is_remembered():
	var r := _run_node()
	var req := RequestData.new()
	req.code = "REQ-1"
	r.start_request(req, 3)
	r.fail_run()
	assert_false(r.has_finished(req))
	r.start_request(req, 3)
	r.leave_run()
	assert_false(r.has_finished(req))
	r.start_request(req, 3)
	r.finish_run()
	assert_true(r.has_finished(req))
	r.start_request(req, 4)
	r.finish_run()
	assert_eq(Array(r.finished_codes), ["REQ-1"], "두 번 끝내도 한 번만 적는다")
	assert_false(r.has_finished(null))


func test_failing_request_keeps_it_accepted():
	var r := _run_node()
	var req := RequestData.new()
	req.code = "REQ-1"
	r.set_accepted(req, true)
	r.start_request(req, 3)
	r.fail_run()
	assert_true(r.is_accepted(req))

# 날씨 (2026-12-27): 의뢰의 목록에서 칸마다 정해지고, 물러났다 와도 그대로다
func test_battle_weather_stays_with_the_cell():
	var r: Node = StageRunScript.new()
	autofree(r)
	assert_null(r.battle_weather())
	var req := RequestData.new()
	req.weathers = [load("res://weather/rain.tres")]
	r.start_request(req, 3)
	assert_null(r.battle_weather(), "아직 전투 칸에 들어가지 않음")
	for n in r.progress.nodes:
		if n.is_battle():
			for i in 2:
				r.progress.entering = n
				assert_eq(r.battle_weather(), load("res://weather/rain.tres"))
				r.progress.entering = null

func test_no_weather_without_a_list_or_on_first_expedition():
	var r: Node = StageRunScript.new()
	autofree(r)
	for req in [RequestData.new(), FirstFloor.contract()]:
		r.start_request(req, 3)
		for n in r.progress.nodes:
			assert_null(n.weather)
		r.end_run()

# 의뢰마다 나올 날씨 (설계 표)
func test_request_weather_lists():
	var want := {"REQ-0205": ["clear", "rain", "fog"], "REQ-0315": ["clear", "wind", "heat"],
		"REQ-0312": ["clear", "rain", "fog"], "REQ-0298": ["clear", "rain", "wind"],
		"REQ-0510": ["clear", "wind", "fog"], "REQ-0400": ["clear", "fog"],
		"REQ-0301": ["clear", "fog"], "REQ-0330": []}
	var got := {}
	for req in RequestData.load_all("res://requests"):
		got[req.code] = req.weathers.map(func(w): return w.id)
	assert_eq(got, want)


# 신사 정원 의뢰는 산 신사 배경을 쓴다 (그림이 같아 하나로 합침, 2026-12-23)
func test_garden_request_uses_mountain_shrine():
	const SHRINE := "res://Scenes/backgrounds/mountain_shrine.tscn"
	var found := false
	for req in RequestData.load_all("res://requests"):
		if req.code == "REQ-0315":
			found = true
			assert_eq(req.background.resource_path, SHRINE)
	assert_true(found)
	assert_eq((load("res://battles/boss_battle.tres") as BattleData).background.resource_path, SHRINE)


# --- 나서는 사람들 (공허 지도의 장소 쪽지) ---

# 쪽지에 보이는 얼굴 = 그 의뢰를 시작했을 때의 파티
func test_crew_of_is_the_party_that_will_go():
	var run := _run_node()
	for request in RequestData.load_all("res://requests") + [RequestData.new(), run.first_request()]:
		var faces: Array = run.crew_of(request).map(func(u): return u.battle_frames)
		run.start_request(request, 1)
		assert_eq(faces, run.party.map(func(u): return u.data.battle_frames), request.code)
		run.end_run()
