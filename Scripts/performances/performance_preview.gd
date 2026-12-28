class_name PerformancePreview
extends Control
## 연출 미리보기 (개발용). Scenes/performances/performance_preview.tscn 을 열고 F6.
## 실제 전투 화면 위에서 고른 카드를 바로 써서, 피격 반응·숫자·카메라까지 진짜 전투와 똑같이 연출을 본다.
## (설계 docs/superpowers/specs/2026-11-19-performance-timeline-design.md 5장,
##  무대 고르기·궁극기 docs/superpowers/specs/2026-12-28-performance-preview-setup-design.md)
##
## 캐릭터·카드·상대·두 칸·배경을 고르면 그 둘만 선 전투를 새로 차린다. 궁극기는 왼쪽 상태 줄의 ★ 버튼.
## ▶ 할 때마다 전투를 처음으로 되돌리고, 캐릭터를 "그 카드만 든 덱·SP 넉넉·가장 빠름" 으로 바꾼 복사본으로 시작한다.
## 원본 UnitData(.tres)는 건드리지 않는다. 연출 씬을 고친 뒤에는 F6 을 다시 눌러야 새 내용이 보인다.

## 연출이 한 번 끝났다 (반복이 켜져 있으면 곧바로 다시 재생)
signal preview_finished()

## 처음에 골라 둘 카드. 비우면 첫 캐릭터의 첫 카드
@export var card: CardData
## 켜져 있으면 실행하자마자 한 번 재생한다
@export var autoplay := true

## 속도 목록 칸에 넣을 배속들
const SPEEDS := [0.25, 0.5, 1.0]
## 유닛 데이터 폴더. 캐릭터 = 바로 아래, 적 = enemies/ 아래, test/ 는 시험용이라 뺀다
const UNITS_DIR := "res://entities/units"
const ENEMIES_DIR := UNITS_DIR + "/enemies"
const TEST_DIR := UNITS_DIR + "/test"
## 처음 서는 칸 (둘 다 같은 행 맨 앞 — 근접 카드가 닿게)
const FRONT_CELL := Vector2i(3, 1)
## 연출이 없는 카드를 쓴 뒤 끝났다고 알릴 때까지의 시간 (초)
const NO_PERFORMANCE_TIME := 0.8

@onready var _screen: BattleScreen = $BattleScreen
@onready var _actor_list: OptionButton = %ActorList
@onready var _card_list: OptionButton = %CardList
@onready var _actor_cell_list: OptionButton = %ActorCellList
@onready var _target_list: OptionButton = %TargetList
@onready var _target_cell_list: OptionButton = %TargetCellList
@onready var _background_list: OptionButton = %BackgroundList
@onready var _play_button: Button = %PlayButton
@onready var _loop_check: CheckBox = %LoopCheck
@onready var _speed_list: OptionButton = %SpeedList
@onready var _level_list: OptionButton = %LevelList
@onready var _notice: Label = %Notice  # 재생하지 못한 이유

var _source: BattleData            # 시험 전투 원본 (격자 크기, 처음 적·배경)
var _actor: UnitData               # 고른 캐릭터 (원본)
var _cards: Array[CardData] = []   # 카드 목록 칸 순서대로의 카드들
var _waiting := false              # 이번 재생이 끝나길 기다리는 중인지
var _replay := Callable()          # 반복할 때 다시 부를 재생 (play_once 또는 play_ultimate)


## 그 캐릭터로 볼 카드들: 기본 덱의 카드 + 캐릭터 카드(CardPool). 연출이 있는 카드가 앞, 그 안에서는 이름순.
static func cards_for(unit: UnitData) -> Array[CardData]:
	var out: Array[CardData] = []
	for c in unit.deck + CardPool.cards_for(unit, CardPool.load_all()):
		if c and not out.any(func(o: CardData): return o.id == c.id):
			out.append(c)
	out.sort_custom(func(a: CardData, b: CardData):
		var pa := CardPerformance.scene_for(a, unit) != null
		var pb := CardPerformance.scene_for(b, unit) != null
		return pa if pa != pb else a.loc_name() < b.loc_name())
	return out


## 카드를 볼 캐릭터: 그 카드로 연출을 하는 첫 유닛 → 없으면 그 카드를 가진 첫 유닛 → 없으면 null
static func performer_of(c: CardData, units: Array[UnitData]) -> UnitData:
	var owner_unit: UnitData = null
	for u in units:
		if cards_for(u).any(func(d: CardData): return d.id == c.id):
			if CardPerformance.scene_for(c, u):
				return u
			if owner_unit == null:
				owner_unit = u
	return owner_unit


func _ready() -> void:
	_source = _screen.battle_data
	# 1. 캐릭터·상대·배경·칸 목록
	var units: Array[UnitData] = []
	for path in PerformanceStageView.enemy_paths(UNITS_DIR):
		if path.begins_with(TEST_DIR):
			continue
		var unit: UnitData = load(path)
		if path.begins_with(ENEMIES_DIR):
			_add_item(_target_list, unit.loc_name(), unit)
		else:
			units.append(unit)
			_add_item(_actor_list, unit.loc_name(), unit)
	for path in PerformanceStageView.background_paths():
		_add_item(_background_list, path.get_file().get_basename(), path)
	_fill_cells(_actor_cell_list, _source.ally_cols)
	_fill_cells(_target_cell_list, _source.enemy_cols)
	# 2. 처음 고른 것: 정해 둔 카드의 주인(없으면 시험 전투의 첫 아군), 시험 전투의 첫 적과 배경
	_select_data(_target_list, _source.enemies[0].unit)
	_select_data(_background_list, _source.background.resource_path)
	var first := performer_of(card, units) if card else null
	_actor = first if first else _source.allies[0].unit
	_select_data(_actor_list, _actor)
	_fill_cards(card)
	# 3. 속도, 혈안 레벨 0~4 (본능의 발톱처럼 레벨만큼 여러 번 때리는 카드의 연타를 볼 때)
	for sp in SPEEDS:
		_speed_list.add_item("%s×" % sp)
	_speed_list.select(SPEEDS.size() - 1)
	for lv in 5:
		_level_list.add_item(str(lv))
	# 4. 고르면 무대를 다시 차린다
	_actor_list.item_selected.connect(func(i): set_actor(_actor_list.get_item_metadata(i)))
	for list: OptionButton in [_card_list, _actor_cell_list, _target_list, _target_cell_list]:
		list.item_selected.connect(func(_i): _restage())
	_background_list.item_selected.connect(func(_i): _new_screen())
	_speed_list.item_selected.connect(func(i): set_speed(SPEEDS[i]))
	_play_button.pressed.connect(play_once)
	_connect_screen()
	_restage()
	if autoplay and not _cards.is_empty():
		play_once.call_deferred()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


## 재생 속도 (1 = 보통). 개발용 씬이라 Engine.time_scale 을 쓴다. 씬을 나가면 1 로 돌아간다
func set_speed(s: float) -> void:
	Engine.time_scale = s


## 볼 캐릭터를 바꾼다. 카드 목록도 그 캐릭터 것으로 바뀐다
func set_actor(unit: UnitData) -> void:
	_actor = unit
	_fill_cards()
	_restage()


## 고른 캐릭터의 유닛 데이터 (원본)
func actor_unit() -> UnitData:
	return _actor


## 전투를 처음부터 다시 시작하고, 캐릭터가 고른 카드를 상대에게 쓴다
func play_once() -> void:
	var c := _current_card()
	if c == null:
		return
	_restage()
	var session := _screen.session
	if session.active == null or session.active.hand.is_empty():
		return
	var eye := session.active.get_status("blood_eye")
	if eye:
		eye.level = _level_list.selected
	_replay = play_once
	_waiting = true
	if not _use_card(session.active.hand[0]):
		_waiting = false
		_notice.text = _why_not(c)
		return
	# 연출 씬이 없는 카드는 대기열이 끝을 알리지 않으므로 잠깐 뒤에 끝난 것으로 본다
	if not _queue().is_busy():
		get_tree().create_timer(NO_PERFORMANCE_TIME).timeout.connect(_finish_if_idle)


## 고른 캐릭터의 궁극기 연출을 재생한다. 규칙이 아직 없어 피해·비용 없이 연출만 나온다.
## 궁극기 연출이 없거나 다른 연출이 나오는 중이면 아무 일도 없다.
func play_ultimate() -> void:
	if _actor.ultimate_performance == null or _queue().is_busy():
		return
	_restage()
	var units := _screen.session.battle.units
	# 연출 씬만 채운 임시 카드로 카드 연출과 같은 길을 태운다 (전투 이벤트가 없어 계산은 그대로)
	var shown := CardData.new()
	shown.name_loc = {"ko": "궁극기", "en": "Ultimate"}
	shown.performance = _actor.ultimate_performance
	var step := PerformanceStep.new()
	step.kind = PerformanceStep.Kind.CARD
	step.actor = units[0]
	step.target = units[1]
	step.card = shown
	step.snapshot(units)
	_replay = play_ultimate
	_waiting = true
	_queue().push([step] as Array[PerformanceStep])


# --- 무대 ---

## 고른 것들로 전투를 새로 차린다. 연출이 나오는 중이면 그 연출이 남지 않게 전투 화면째로 새로 띄운다
func _restage() -> void:
	if _queue().is_busy():
		_new_screen()
		return
	_waiting = false
	_notice.text = ""
	_screen.battle_data = _stage_data()
	_screen.restart()


## 전투 화면을 통째로 새로 띄운다 (배경을 바꿀 때). 배경은 전투 화면이 뜰 때 한 번만 깔리고,
## 신사 정원처럼 화면 스타일까지 바꾸는 배경도 있어서 앞 배경의 흔적이 남지 않게 한다
func _new_screen() -> void:
	_waiting = false
	_notice.text = ""
	var fresh: BattleScreen = (load(_screen.scene_file_path) as PackedScene).instantiate()
	remove_child(_screen)
	_screen.queue_free()
	_screen = fresh
	_screen.name = "BattleScreen"
	_screen.battle_data = _stage_data()
	_connect_screen()
	add_child(_screen)
	move_child(_screen, 0)


## 전투 화면의 신호를 잇고 ★ 버튼을 켠다
func _connect_screen() -> void:
	_screen.show_ultimate = true
	_screen.ultimate_requested.connect(func(_u): play_ultimate())
	_queue().drained.connect(_on_drained)


func _queue() -> PerformanceQueue:
	return _screen.get_node("%PerformanceQueue")


## 고른 캐릭터와 상대 둘만 선 전투 데이터. 캐릭터는 고른 카드만 든 복사본이다
func _stage_data() -> BattleData:
	var data: BattleData = _source.duplicate()  # 격자 크기 등 나머지 칸은 그대로
	data.background = load(_background_list.get_selected_metadata())
	# 1. 캐릭터 복사본: 그 카드만 든 덱, SP 넉넉, 가장 먼저 행동
	var u: UnitData = _actor.duplicate()
	var deck: Array[CardData] = []
	var c := _current_card()
	if c:
		# 사용 조건(광폭 상태일 때만 등)은 빼서 연출을 늘 볼 수 있게 한다
		var free_card: CardData = c.duplicate()
		var no_conditions: Array[CardCondition] = []
		free_card.conditions = no_conditions
		for k in 10:
			deck.append(free_card)
	u.deck = deck
	u.max_sp = 99
	u.speed_min = 999
	u.speed_max = 999
	# 2. 두 자리
	data.allies = [_slot(u, _actor_cell_list)] as Array[BattleSlot]
	data.enemies = [_slot(_target_list.get_selected_metadata(), _target_cell_list)] as Array[BattleSlot]
	return data


func _slot(unit: UnitData, cells: OptionButton) -> BattleSlot:
	var slot := BattleSlot.new()
	slot.unit = unit
	slot.cell = cells.get_selected_metadata()
	return slot


# --- 카드 쓰기 ---

## 손패 맨 앞 카드 hand_card 를 상대에게 쓴다. 쓸 수 없으면 false
func _use_card(hand_card: CardData) -> bool:
	var session := _screen.session
	var foe := session.battle.units[1]
	# 1. 덮치기 카드는 대상이 아니라 갈 칸을 고른다
	var cells := session.dash_cells(hand_card)
	if not cells.is_empty():
		return _screen.select_card(0) and _screen.click_cell(session.active.side, _dash_cell(cells, session.active.cell, foe.cell.y))
	# 2. 나머지: 상대를 고를 수 있으면 상대, 아니면(자신·아군 카드) 첫 대상
	var targets := session.targets_for(hand_card)
	if targets.is_empty() or not _screen.select_card(0):
		return false
	return _screen.click_unit(foe if targets.has(foe) else targets[0])


## 덮치기로 갈 칸: 상대와 같은 행에서 지금 칸과 가장 가까운 칸. 그런 칸이 없으면 지금 칸
static func _dash_cell(cells: Array[Vector2i], from: Vector2i, row: int) -> Vector2i:
	var best := from
	var best_steps := -1
	for cell in cells:
		var steps := absi(cell.x - from.x) + absi(cell.y - from.y)
		if cell.y == row and (best_steps < 0 or steps < best_steps):
			best = cell
			best_steps = steps
	return best


## 카드를 못 쓴 이유
func _why_not(c: CardData) -> String:
	var a: Vector2i = _actor_cell_list.get_selected_metadata()
	var b: Vector2i = _target_cell_list.get_selected_metadata()
	if c.attack_type == "melee" and a.y != b.y:
		return "근접 카드는 같은 행에만 닿아요"
	return "지금 쓸 수 없는 카드예요"


# --- 목록 ---

func _add_item(list: OptionButton, text: String, data: Variant) -> void:
	list.add_item(text)
	list.set_item_metadata(list.item_count - 1, data)


## data 를 담은 줄을 고른 상태로 (없으면 그대로)
func _select_data(list: OptionButton, data: Variant) -> void:
	for i in list.item_count:
		if list.get_item_metadata(i) == data:
			list.select(i)
			return


## 칸 목록 (글자 "열,행")을 채우고 FRONT_CELL 을 고른다
func _fill_cells(list: OptionButton, cols: int) -> void:
	for y in _source.rows:
		for x in cols:
			_add_item(list, "%d,%d" % [x, y], Vector2i(x, y))
	_select_data(list, FRONT_CELL)


## 카드 목록을 고른 캐릭터의 카드로 채운다. want 가 있으면 그 카드, 없으면 맨 앞을 고른다
func _fill_cards(want: CardData = null) -> void:
	_cards = cards_for(_actor)
	_card_list.clear()
	for c in _cards:
		_card_list.add_item(c.loc_name() if CardPerformance.scene_for(c, _actor) else c.loc_name() + " (연출 없음)")
		if want and c.id == want.id:
			_card_list.select(_card_list.item_count - 1)


## 목록에서 고른 카드 (없으면 null)
func _current_card() -> CardData:
	var i := _card_list.selected
	return _cards[i] if i >= 0 and i < _cards.size() else null


# --- 끝 ---

## 연출 없는 카드: 그사이 다른 연출이 시작되지 않았으면 끝난 것으로
func _finish_if_idle() -> void:
	if not _queue().is_busy():
		_on_drained()


## 연출이 다 끝남: 알리고, 반복이 켜져 있으면 다시
func _on_drained() -> void:
	if not _waiting:
		return
	_waiting = false
	preview_finished.emit()
	if _loop_check.button_pressed:
		_replay.call_deferred()
