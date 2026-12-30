extends Node
## 의뢰(스테이지) 한 판의 진행 상태. 자동 로드(프로젝트 설정 → 전역 → 자동 로드) "StageRun" 으로 항상 떠 있어서
## 씬이 바뀌어도(지도 → 전투 → 지도) 지도·현재 위치·파티 체력이 남는다.
##
## 흐름:
##   사무소 의뢰 게시판 "의뢰 수락" → accept_request() (수락 표시만, 2026-12-03)
##   공허 지도에서 수락한 의뢰 핀 → "공허로 진입" → start_request() → 지도(StageMap) → 걸어가서 enter_current()
##     (지도 씬을 F6 으로 바로 열면 StageMap 이 start_run() 한다)
##     전투·엘리트·보스 → 전투 화면(stage 모드) → 승리 complete_node() / 패배 fail_run()
##     이벤트·버려진 짐·휴식 → 그 방 화면(RoomScreen) → 고르면 complete_node()
##     상점 → 상점 화면(ShopScreen) → 나가기 complete_node()
##     결정 → 수호자 전투 → 지도에서 purify()
##   complete_node() 후 보스까지 끝났으면 정화 화면(ClearScreen) → "사무소로" finish_run() → 사무소
## 규칙 (CLAUDE.md 의뢰 스테이지): 의뢰 안에서는 체력 유지, HP 0 파티원은 남은 전투 제외,
##   의뢰가 끝나면 전원 회복(다음 start_run 에서 파티를 새로 만든다)

## 수락한 의뢰 목록이 바뀌었다 (게시판·공허 지도가 다시 그린다)
signal accepted_changed

## 씬 경로 (파일을 옮기면 여기도 고친다)
## 의뢰가 끝나면(성공·실패) 돌아갈 사무소 (2026-11-21, 그전엔 시작 화면)
const OFFICE_SCENE := "res://Scenes/ui/office_screen/office_screen.tscn"
const STAGE_MAP_SCENE := "res://Scenes/ui/stage_map/stage_map.tscn"
const BATTLE_SCENE := "res://Scenes/ui/battle_screen/battle_screen.tscn"
## 의뢰 안의 방: 이벤트 칸(지금은 빈집 하나) / 버려진 짐 / 휴식. 모두 room_screen.tscn 을 상속한 씬 (2026-12-30)
const EVENT_SCENE := "res://Scenes/ui/room_screen/house_room.tscn"
const LOOT_SCENE := "res://Scenes/ui/room_screen/loot_room.tscn"
const REST_SCENE := "res://Scenes/ui/room_screen/rest_room.tscn"
## 보스까지 끝낸 뒤: 정화했다
const CLEAR_SCENE := "res://Scenes/ui/room_screen/clear_screen.tscn"
## 상점 노드가 여는 상점 화면 (상점 설계 2026-11-17)
const SHOP_SCENE := "res://Scenes/ui/shop_screen/shop_screen.tscn"
## 일반 전투 노드가 쓰는 전투 데이터 (지금은 시험 전투 하나. 노드별 전투 데이터는 나중에)
const DEFAULT_BATTLE := preload("res://battles/test_battle.tres")
## 보스 노드가 쓰는 전투 데이터 (2026-11-17: 보스 보상 공허 조각 50 을 따로 두려고 분리)
const BOSS_BATTLE := preload("res://battles/boss_battle.tres")
## 공허 지도 규칙의 숫자·결정 (2026-12-15)
const EXPLORE: ExploreData = preload("res://stage/explore_data.tres")
## 드랍 후보가 되는 소비 아이템 폴더 (이 폴더의 .tres 전부. 하위 폴더는 보지 않는다)
const ITEM_DIR := "res://items/consumables"

## 지도 진행 상태. 의뢰 중이 아니면 null
var progress: StageProgress = null
## 의뢰 파티 (전투마다 같은 유닛을 다시 넣어서 HP 를 유지한다)
var party: Array[BattleUnit] = []
## 파티 공용 가방 (소비 아이템 5칸). 의뢰 시작 때 비어 있고 의뢰가 끝나면 비워진다 — 의뢰 밖으로 가져가지 못한다
var inventory := Inventory.new()
## 공허 조각 지갑. 의뢰 시작 때 0 이고 의뢰가 끝나면 사라진다 (상점 설계 2026-11-17)
var wallet := Wallet.new()
## 의뢰 게시판에서 수락한 의뢰 (2026-11-24). 게시판을 거치지 않고 시작했거나 의뢰 중이 아니면 null.
## 지금은 기억만 한다 — 어떤 의뢰든 같은 1층 지도로 시작 (의뢰별 지도·보상은 나중에)
var current_request: RequestData = null
## 의뢰 게시판에서 수락해 둔 의뢰 번호들 (RequestData.code, 2026-12-03). 사무소에 있는 동안 유지되고
## 공허 지도에 핀으로 보인다. 그 의뢰를 성공하면 빠진다. 저장 기능이 생기기 전까지 게임을 끄면 사라진다
var accepted_codes := PackedStringArray()
## 성공으로 끝낸 의뢰의 번호. 게시판에 "끝냄" 도장이 찍히고 공허 지도에서 색이 돌아온다 (2026-12-30).
## 저장이 생기기 전까지는 수락 목록처럼 게임을 켠 동안만 남는다
var finished_codes := PackedStringArray()
## 첫 원정은 폐촌 전용 길을 쓰되 가방, 일행과 전투 보상은 기존 의뢰와 공유한다.
var expedition: FirstFloor
var story_part := ""
var recruit_name := ""
var office_pay := 0
var report := ""
var first_contract: RequestData
var sound: Node


func _ready() -> void:
	sound = preload("res://Scripts/stage/expedition_sound.gd").new()
	add_child(sound)


func first_request() -> RequestData:
	if first_contract == null:
		first_contract = FirstFloor.contract()
	return first_contract


func chart() -> String:
	return FirstFloor.MAP if expedition else STAGE_MAP_SCENE


## 의뢰 중인지 (지도가 만들어져 있는지)
func is_active() -> bool:
	return progress != null


## 새 의뢰를 시작한다: 지도를 새로 만들고 파티를 가득 찬 체력으로 새로 만든다.
## seed_value: 0 이면 매번 다른 지도. weathers: 전투 칸에 나올 수 있는 날씨 (비면 없음)
func start_run(seed_value: int = 0, weathers: Array[WeatherData] = []) -> void:
	expedition = null
	progress = StageProgress.new(StageGenerator.new(seed_value).generate(weathers), EXPLORE.start_lamp)
	current_request = null
	party.clear()
	inventory = Inventory.new()
	wallet = Wallet.new()
	for u in DEFAULT_BATTLE.make_units():
		if u.side == BattleTypes.Side.ALLY:
			party.append(u)


## 의뢰 게시판의 "의뢰 수락": 그 의뢰를 기억하고 새 의뢰를 시작한 뒤 스테이지 지도로 (2026-11-24)
func start_request(request: RequestData, seed_value: int = 0) -> void:
	var weathers: Array[WeatherData] = []
	if request:
		weathers = request.weathers
	start_run(seed_value, weathers)
	current_request = request
	if request and request.code == FirstFloor.CODE:
		expedition = FirstFloor.new()
		expedition.tutorial = story_part == "arrival"
		progress = expedition.begin(party, seed_value)
		inventory.add(FirstFloor.POTION)
		_go(BATTLE_SCENE)
		return
	# 의뢰에 파티가 정해져 있으면 기본 파티 대신 그 파티로 (가득 찬 체력의 새 유닛)
	if request and not request.party.is_empty():
		party.clear()
		for s in request.party:
			if s and s.unit:
				party.append(BattleUnit.new(s.unit, BattleTypes.Side.ALLY, s.cell))
	_go(STAGE_MAP_SCENE)


## 이 의뢰에 나서는 사람들 (공허 지도의 장소 쪽지에 얼굴로 보인다). start_request 가 만드는 파티와 같다
func crew_of(request: RequestData) -> Array[UnitData]:
	var crew: Array[UnitData] = []
	if request.code == FirstFloor.CODE:
		crew.assign(FirstFloor.CREW)
		return crew
	for slot: BattleSlot in (DEFAULT_BATTLE.allies if request.party.is_empty() else request.party):
		if slot and slot.unit:
			crew.append(slot.unit)
	return crew


## 이 의뢰를 수락해 두었는지
func is_accepted(request: RequestData) -> bool:
	return request != null and request.code in accepted_codes


## 이 의뢰를 성공으로 끝낸 적이 있는지
func has_finished(request: RequestData) -> bool:
	return request != null and request.code in finished_codes


## 의뢰 수락 표시를 켜고 끈다 (잠긴 의뢰는 무시). 바뀌면 accepted_changed
func set_accepted(request: RequestData, on: bool) -> void:
	if request == null or request.locked or is_accepted(request) == on:
		return
	if on:
		accepted_codes.append(request.code)
	else:
		accepted_codes.remove_at(accepted_codes.find(request.code))
	accepted_changed.emit()


## 의뢰 게시판의 "의뢰 수락" / "수락 취소" 버튼
func toggle_accepted(request: RequestData) -> void:
	set_accepted(request, not is_accepted(request))


## 의뢰를 끝내고 상태를 비운다 (다음 start_run 에서 전원 회복된 파티로 시작)
func end_run() -> void:
	expedition = null
	story_part = ""
	progress = null
	current_request = null
	party.clear()
	inventory = Inventory.new()
	wallet = Wallet.new()


## 지금 서 있는 칸을 실행한다 (지도에서 도착했을 때, 전투는 "싸운다"를 눌렀을 때).
## 열 화면은 scene_for 가 정한다. 이미 끝낸 칸이면 아무 일 없음
func enter_current() -> void:
	if not is_active():
		return
	var node := progress.enter()
	if node == null:
		return
	_go(scene_for(node))


## 들어가 있는 칸의 버려진 짐을 챙긴다. 등불이었으면 true, 공허 조각이었으면 false. 칸을 끝내는 것은 따로다 (complete_node)
func take_loot() -> bool:
	if progress.entering.gives_lamp:
		progress.lamp += EXPLORE.loot_lamp
		return true
	wallet.add(EXPLORE.loot_shards)
	return false


## 길에서 바로 줍는 짐 (첫 원정): 들어가서 챙기고 그 칸을 끝낸다. 돌려주는 값은 take_loot 와 같다
func pick_loot() -> bool:
	progress.enter()
	var got_lamp := take_loot()
	progress.complete()
	return got_lamp


## 지금 칸의 결정을 정화한다 (수호자를 이긴 뒤에만)
func purify() -> void:
	# 짧은 폐촌 원정의 정화 보상은 한 칸이다. 정화 구역 무료 이동은 유지한다.
	progress.purify(FirstFloor.RECOVER_LIGHT if expedition else EXPLORE.purify_lamp)


## 이벤트 첫째 선택지를 고르면 u 에게 남는 HP (1 은 남는다). 고르기 전에 보여 주는 값과 실제가 같게 여기서만 센다
func event_hp_after(u: BattleUnit) -> int:
	return maxi(1, u.hp - EXPLORE.event_hp_loss)


## 이벤트 첫째 선택지: 살아 있는 전원이 HP 를 잃고 공허 조각을 얻는다
func event_take_shards() -> void:
	for u in living_party():
		u.hp = event_hp_after(u)
	wallet.add(EXPLORE.event_shards)


## 이벤트 둘째 선택지: 등불을 얻는다
func event_take_lamp() -> void:
	progress.lamp += EXPLORE.event_lamp


## 휴식: 살아 있는 전원이 최대 HP 의 일부를 회복한다 (내림, 최소 1)
## 야영의 회복 미리보기와 적용을 같은 계산식으로 처리한다.
func rest_amount(u: BattleUnit) -> int:
	if not u.alive:
		return 0
	var cap := u.get_stat(BattleTypes.Stat.HP)
	var heal := maxi(1, floori(cap * EXPLORE.rest_heal_percent / 100.0))
	return clampi(cap - u.hp, 0, heal)


func rest_party() -> void:
	for u in living_party():
		u.hp += rest_amount(u)


## 이번 전투에 걸 공허의 효과: 정화하지 않은 결정들 + 잠식
func field_statuses() -> Array[FieldStatus]:
	var out: Array[FieldStatus] = []
	if not is_active():
		return out
	for crystal in EXPLORE.crystals:
		if not progress.is_purified(crystal.zone):
			out.append(FieldStatus.new(crystal.status, crystal.side))
	if progress.erosion > 0:
		out.append(FieldStatus.new(EXPLORE.erosion_status, BattleTypes.Side.ENEMY, progress.erosion))
	return out


## 노드 종류마다 여는 화면: 전투·엘리트·보스·결정(수호자) → 전투 화면, 상점 → 상점 화면, 나머지는 저마다의 방
func scene_for(node: StageNode) -> String:
	if node.is_battle():
		return BATTLE_SCENE
	match node.kind:
		StageNode.Kind.SHOP:
			return SHOP_SCENE
		StageNode.Kind.REST:
			return REST_SCENE
		StageNode.Kind.LOOT:
			return LOOT_SCENE
	return EVENT_SCENE


## 지금 전투 노드에 들어가 있는지 (전투 화면이 의뢰 모드로 돌지 판단)
func in_battle() -> bool:
	return is_active() and progress.entering != null and progress.entering.is_battle()


## 지금 들어가 있는 노드가 보스 전투인지 (보스는 이기면 의뢰가 끝나므로 아이템 드랍이 없다)
func is_boss_battle() -> bool:
	return is_active() and progress.entering != null and progress.entering.kind == StageNode.Kind.BOSS


## dir 폴더의 소비 아이템 전부 (드랍 후보). 폴더가 없거나 아이템이 없으면 빈 배열.
## (.remap 처리는 ResDir.tres_paths 가 한다)
func item_pool(dir: String = ITEM_DIR) -> Array[ConsumableData]:
	var out: Array[ConsumableData] = []
	for path in ResDir.tres_paths(dir):
		var item := load(path) as ConsumableData
		if item:
			out.append(item)
	return out


## 전투 승리 드랍 판정: chance(0~1) 확률로 pool 중 하나를 같은 확률로 고른다. 꽝이거나 pool 이 비었으면 null.
## rng 는 전투 난수(Battle.rng)와 다른 것을 넘긴다 — 같은 시드의 전투 결과가 드랍 때문에 달라지지 않게.
func roll_item_drop(chance: float, pool: Array[ConsumableData], rng: RandomNumberGenerator) -> ConsumableData:
	if pool.is_empty() or rng.randf() >= chance:
		return null
	return pool[rng.randi_range(0, pool.size() - 1)]


## 지금 전투 노드의 전투 데이터: 보스 노드면 보스용, 아니면 일반 (엘리트도 아직 일반).
## 지금 의뢰에 전투가 정해져 있으면 그것(배경에 맞춘 적), 없으면 기본 전투
func battle_data() -> BattleData:
	if expedition:
		return expedition.encounter(progress)
	var req_data: BattleData = null
	if current_request:
		req_data = current_request.boss_battle if is_boss_battle() else current_request.battle
	if req_data:
		return req_data
	if is_boss_battle():
		return BOSS_BATTLE
	return DEFAULT_BATTLE


## 전투 데이터 data 로 싸울 때의 배경 씬: 지금 의뢰에 배경이 있으면 그것, 없으면 data 의 배경 (data 가 null 이면 null)
func battle_background(data: BattleData) -> PackedScene:
	if current_request and current_request.background:
		return current_request.background
	return data.background if data else null


## 지금 들어가 있는 전투 칸의 날씨. 전투 중이 아니거나 날씨가 없는 의뢰면 null
func battle_weather() -> WeatherData:
	return progress.entering.weather if in_battle() else null


## 전투에 나갈 파티: 살아 있는 파티원만 (HP 0 이면 남은 전투에서 빠진다)
func living_party() -> Array[BattleUnit]:
	var out: Array[BattleUnit] = []
	for u in party:
		if u.alive and u.hp > 0:
			out.append(u)
	return out


## 들어가 있던 노드를 끝낸다 (전투 승리, 방에서 고른 뒤, 상점 나가기). 갈 곳은 next_scene
func complete_node() -> void:
	if not is_active():
		_go(OFFICE_SCENE)
		return
	if expedition and in_battle():
		expedition.fights += 1
	progress.complete()
	_go(next_scene())


## 칸을 끝낸 다음에 여는 화면: 보스까지 끝났으면 정화 화면, 아니면 지도. 첫 원정은 끝도 지도에서 맺는다
func next_scene() -> String:
	return CLEAR_SCENE if progress.is_finished() and not expedition else chart()


## 의뢰 실패 (전투 패배): 의뢰를 끝내고 사무소로
func fail_run() -> void:
	end_run()
	_go(OFFICE_SCENE)


## 지도·전투 화면의 "← 사무소로" 버튼: 확인 없이 의뢰를 끝내고 사무소로 (2026-11-21 사용자 결정).
## 결과는 실패와 같다 — 파티 체력·가방·공허 조각이 모두 사라진다
func leave_run() -> void:
	end_run()
	_go(OFFICE_SCENE)


## 정화 화면의 "사무소로": 의뢰를 끝내고 사무소로. 성공한 의뢰는 수락 목록에서 빠지고 끝낸 의뢰로 남는다
func finish_run() -> void:
	var continue_story := false
	if expedition:
		if not progress.is_finished():
			return
		continue_story = expedition.tutorial
		var payout := 180 + expedition.seals(progress) * 30
		office_pay += payout
		report = tr("UI_HB_PAY") % payout
	if current_request and not has_finished(current_request):
		finished_codes.append(current_request.code)
	set_accepted(current_request, false)
	end_run()
	if continue_story:
		story_part = "after"
		_go(FirstFloor.STORY)
	else:
		_go(OFFICE_SCENE)


## 씬을 바꾼다. 씬 안에서 부르면 그 프레임이 끝난 뒤에 바뀐다
func _go(path: String) -> void:
	# 트리 밖(테스트에서 new() 로 만든 StageRun)이면 씬을 바꾸지 않는다. 자동 로드는 항상 트리 안
	if not is_inside_tree():
		return
	ScreenTransition.go_file(path)
