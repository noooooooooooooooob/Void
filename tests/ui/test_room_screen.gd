extends GutTest
# 의뢰 안의 방: 빈집(이벤트)·버려진 짐·휴식. 방마다 씬 하나이고 모두 room_screen.tscn 을 상속한다.
# 고르기 전에 HP 가 어떻게 되는지 보이고, 고르면 한 번만 적용한 뒤 결과 한 줄을 보여 주고 지도로 돌아간다.

const HOUSE := preload("res://Scenes/ui/room_screen/house_room.tscn")
const LOOT := preload("res://Scenes/ui/room_screen/loot_room.tscn")
const REST := preload("res://Scenes/ui/room_screen/rest_room.tscn")
const K := StageNode.Kind

var _data: ExploreData = StageRun.EXPLORE

func before_each():
	StageRun.end_run()
	StageRun.start_run(3)
	ScreenTransition.busy = true   # 방을 끝내도 검사 도중에 화면이 바뀌지 않게

func after_each():
	ScreenTransition.busy = false
	get_tree().paused = false
	GameSettings.ink_motion = true
	StageRun.end_run()

func _node(kind: StageNode.Kind) -> StageNode:
	for n in StageRun.progress.nodes:
		if n.kind == kind:
			return n
	return null

# 그 칸에 들어간 상태로 방을 연다
func _room(scene: PackedScene, kind: StageNode.Kind) -> RoomScreen:
	StageRun.progress.entering = _node(kind)
	return _open(scene)

func _open(scene: PackedScene) -> RoomScreen:
	var r: RoomScreen = scene.instantiate()
	add_child_autofree(r)
	r.get_node("%Leave").wait_time = 0.05
	return r

func _loot(lamp: bool) -> RoomScreen:
	StageRun.progress.entering = _node(K.LOOT)
	StageRun.progress.entering.gives_lamp = lamp
	return _open(LOOT)

func _tag(r: RoomScreen, i: int) -> HpTag:
	return r.get_node("%Party").people()[i].get_node("%Tag")

func _key(r: RoomScreen, code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	r._unhandled_input(e)


# --- 빈집 ---

func test_house_shows_what_each_choice_changes():
	var r := _room(HOUSE, K.EVENT)
	assert_eq(r.get_node("%Title").text, "UI_ROOM_HOUSE_TITLE")
	assert_eq(r.choices().size(), 2)
	var go_in := r.choices()[0]
	assert_eq(go_in.get_node("%HurtText").text, "모두 -%d" % _data.event_hp_loss)
	assert_eq(go_in.get_node("%ShardText").text, "+%d" % _data.event_shards)
	assert_true(go_in.get_node("%HurtText").is_visible_in_tree())
	assert_true(go_in.get_node("%ShardText").is_visible_in_tree())
	assert_false(go_in.get_node("%LampText").is_visible_in_tree())
	var oil := r.choices()[1]
	assert_eq(oil.get_node("%LampText").text, "+%d" % _data.event_lamp)
	assert_true(oil.get_node("%LampText").is_visible_in_tree())
	assert_false(oil.get_node("%HurtText").is_visible_in_tree())

func test_looking_at_a_choice_shows_the_hp_it_leaves():
	StageRun.party[0].hp = 61
	StageRun.party[1].hp = 3
	var r := _room(HOUSE, K.EVENT)
	assert_false(_tag(r, 0).get_node("%After").visible)
	r.choices()[0].looked.emit(true)
	assert_eq(_tag(r, 0).get_node("%AfterNumber").text, str(61 - _data.event_hp_loss))
	assert_eq(_tag(r, 1).get_node("%AfterNumber").text, "1", "1 은 남는다")
	r.choices()[0].looked.emit(false)
	assert_false(_tag(r, 0).get_node("%After").visible)
	r.choices()[1].looked.emit(true)
	assert_false(_tag(r, 0).get_node("%After").visible, "기름만 챙기면 HP 는 그대로")

func test_mouse_and_keys_both_look():
	var r := _room(HOUSE, K.EVENT)
	var c := r.choices()[0]
	watch_signals(c)
	c.mouse_entered.emit()
	assert_signal_emitted_with_parameters(c, "looked", [true])
	c.mouse_exited.emit()
	assert_signal_emitted_with_parameters(c, "looked", [false])

func test_picking_applies_once_and_tells_what_happened():
	StageRun.party[0].hp = 61
	var lamp := StageRun.progress.lamp
	var r := _room(HOUSE, K.EVENT)
	var node := StageRun.progress.entering
	r.choices()[0].looked.emit(true)
	var go_in := r.choices()[0]
	go_in.pressed.emit()
	go_in.pressed.emit()
	assert_eq(StageRun.wallet.shards, _data.event_shards, "두 번 눌러도 한 번만")
	assert_eq(StageRun.party[0].hp, 61 - _data.event_hp_loss)
	assert_eq(StageRun.progress.lamp, lamp)
	assert_eq(r.get_node("%Body").text, "UI_ROOM_HOUSE_ENTER_DONE")
	assert_false(r.get_node("%Choices").is_visible_in_tree(), "고른 뒤에는 고를 것이 없다")
	assert_eq(r.get_node("%ShardCount").text, str(_data.event_shards))
	assert_eq(_tag(r, 0).get_node("%Number").text, str(61 - _data.event_hp_loss))
	assert_false(_tag(r, 0).get_node("%After").visible, "미리 보기는 사라진다")
	assert_false(node.cleared, "결과를 읽을 틈을 준다")
	await wait_seconds(0.2)
	assert_true(node.cleared, "잠시 뒤 지도로 돌아간다")

func test_oil_fills_the_lamp():
	var lamp := StageRun.progress.lamp
	var r := _room(HOUSE, K.EVENT)
	assert_eq(r.get_node("%LampCount").text, str(lamp))
	r.choices()[1].pressed.emit()
	assert_eq(StageRun.progress.lamp, lamp + _data.event_lamp)
	assert_eq(r.get_node("%LampCount").text, str(lamp + _data.event_lamp))
	assert_eq(StageRun.wallet.shards, 0)


# --- 버려진 짐: 무엇이 들었는지는 칸마다 정해져 있다 ---

func test_pack_offers_only_what_is_inside():
	var r := _loot(true)
	assert_eq(r.choices().size(), 1)
	assert_eq(r.choices()[0].get_node("%LampText").text, "+%d" % _data.loot_lamp)
	var lamp := StageRun.progress.lamp
	r.choices()[0].pressed.emit()
	assert_eq(StageRun.progress.lamp, lamp + _data.loot_lamp)
	assert_eq(StageRun.wallet.shards, 0)

func test_pack_with_shards():
	var r := _loot(false)
	assert_eq(r.choices().size(), 1)
	assert_eq(r.choices()[0].get_node("%ShardText").text, "+%d" % _data.loot_shards)
	r.choices()[0].pressed.emit()
	assert_eq(StageRun.wallet.shards, _data.loot_shards)


# --- 휴식 ---

func test_rest_heals_everyone():
	StageRun.party[0].hp = 10
	var r := _room(REST, K.REST)
	var heal := StageRun.rest_amount(StageRun.party[0])
	assert_eq(r.choices()[0].get_node("%HealText").text, "모두 +%d%%" % _data.rest_heal_percent)
	r.choices()[0].looked.emit(true)
	assert_eq(_tag(r, 0).get_node("%AfterNumber").text, str(10 + heal))
	r.choices()[0].pressed.emit()
	assert_eq(StageRun.party[0].hp, 10 + heal)

func test_rest_can_be_skipped():
	StageRun.party[0].hp = 10
	var r := _room(REST, K.REST)
	var node := StageRun.progress.entering
	r.choices()[1].looked.emit(true)
	assert_false(_tag(r, 0).get_node("%After").visible)
	r.choices()[1].pressed.emit()
	assert_eq(StageRun.party[0].hp, 10)
	await wait_seconds(0.2)
	assert_true(node.cleared)


# --- 모든 방 ---

func test_only_the_living_are_there():
	StageRun.party[0].hp = 0
	StageRun.party[0].alive = false
	var r := _room(HOUSE, K.EVENT)
	var units: Array = r.get_node("%Party").people().map(func(p): return p.unit)
	assert_eq(units, StageRun.living_party())

func test_number_keys_pick():
	var lamp := StageRun.progress.lamp
	var r := _room(HOUSE, K.EVENT)
	_key(r, KEY_3)
	assert_eq(StageRun.progress.lamp, lamp, "없는 번호는 아무 일 없다")
	_key(r, KEY_2)
	assert_eq(StageRun.progress.lamp, lamp + _data.event_lamp)

func test_number_key_counts_only_what_is_offered():
	var r := _loot(false)
	_key(r, KEY_1)
	assert_eq(StageRun.wallet.shards, _data.loot_shards)

func test_escape_opens_the_settings_and_time_stops():
	var r := _room(REST, K.REST)
	var node := StageRun.progress.entering
	r.choices()[1].pressed.emit()
	_key(r, KEY_ESCAPE)
	assert_true(r.get_node("%SettingsPanel").visible)
	await get_tree().create_timer(0.2, true).timeout   # 멈춰 있어도 흐르는 시간
	assert_false(node.cleared, "창이 떠 있는 동안 화면이 넘어가지 않는다")

func test_leaves_sooner_without_ink_motion():
	var r := _room(HOUSE, K.EVENT)
	var slow: float = r.get_node("%Leave").wait_time
	r.plain_wait = slow / 2.0
	GameSettings.ink_motion = false
	r.choices()[1].pressed.emit()
	assert_almost_eq(r.get_node("%Leave").wait_time, slow / 2.0, 0.001)

func test_every_choice_tells_its_result():
	for scene in [HOUSE, LOOT, REST]:
		var r: RoomScreen = autofree(scene.instantiate())
		for c: RoomChoice in r.get_node("%Choices").get_children():
			assert_ne(tr(c.result_key), c.result_key, "%s %s" % [r.name, c.name])
			assert_ne(tr(c.title_key), c.title_key, "%s %s" % [r.name, c.name])

# 짐과 휴식은 의뢰의 그 장소에서
func test_place_follows_the_request():
	var req: RequestData = load("res://requests/하수도에서 올라온 검은 것.tres")
	StageRun.current_request = req
	for pair in [[LOOT, K.LOOT], [REST, K.REST]]:
		var r := _room(pair[0], pair[1])
		var place: Node = r.get_node("%Place").get_child(0)
		assert_eq(place.scene_file_path, req.background.resource_path)

# 편집하면서 F6 으로 바로 열어도 그 방이 보인다
func test_opens_without_a_run():
	StageRun.end_run()
	var r := _open(LOOT)
	assert_true(StageRun.is_active())
	assert_eq(StageRun.progress.entering.kind, K.LOOT)
	assert_eq(r.choices().size(), 1)


# --- 진짜 마우스 ---

# 위에 겹친 것(먹·글 칸)이 고를 것의 누름을 삼키지 않는지
func test_real_mouse_reaches_the_choices():
	StageRun.progress.entering = _node(K.EVENT)
	var view := SubViewport.new()
	view.size = Vector2i(1920, 1080)
	add_child_autofree(view)
	var r: RoomScreen = HOUSE.instantiate()
	view.add_child(r)
	await wait_physics_frames(2)
	var at := r.choices()[1].get_global_rect().get_center()
	var lamp := StageRun.progress.lamp
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	view.push_input(move, true)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		view.push_input(e, true)
	assert_eq(StageRun.progress.lamp, lamp + _data.event_lamp)
