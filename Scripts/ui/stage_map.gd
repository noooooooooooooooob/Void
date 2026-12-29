class_name StageMap
extends Control
## 공허 지도 화면 (큰 육각 칸). stage_map.tscn 의 스크립트.
## StageRun(자동 로드)의 지도를 그리고, 칸을 고르면 주인공이 걸어가 그 칸의 일을 연다.
## 의뢰 중이 아니면(이 씬을 F6 으로 열었을 때) 새 의뢰를 시작한다.
## 설계 docs/superpowers/specs/2026-12-15-topdown-office-big-cell-map-design.md
##
## 조작:
##   - 마우스 클릭 : 갈 수 있는 칸(밝은 테두리)으로 걷는다. 올리면 길과 드는 등불이 보인다
##   - A / ←, D / → : 갈 수 있는 칸을 차례로 고른다 → 스페이스 / 엔터 : 고른 칸으로 걷는다
##   - 오른쪽 안내 칸에 버튼이 있으면 그중 하나를 골라야 다시 걸을 수 있다
## 칸 모양은 stage_node_view.tscn 에서 고친다.

const K := StageNode.Kind
## 칸 하나를 그리는 틀 씬
const NODE_VIEW := preload("res://Scenes/ui/stage_map/stage_node_view.tscn")

## 육각형 한 변 (px)
@export var cell_size := 104.0
## 한 칸 걷는 시간 (초)
@export var step_time := 0.22
## 정화 물결이 퍼지는 빠르기 (px/초)
@export var wave_speed := 520.0
## 새 의뢰를 시작할 때의 지도 seed. 0 이면 매번 다른 지도, 숫자를 넣으면 항상 같은 지도 (확인용)
@export var map_seed := 0

## 칸마다 하나씩 만든 화면 부품 (StageRun.progress.nodes 와 같은 순서)
var views: Array[StageNodeView] = []
## 마우스나 키보드로 고른 칸 번호 (없으면 -1)
var hovered := -1

var _walking := false  # 걷는 중이면 입력을 받지 않는다
var _actions: Array[Callable] = []  # 안내 칸 버튼마다 할 일. 비어 있으면 걸을 수 있다

@onready var _map: Control = %Map  # 공허핵 칸의 가운데 = (0, 0)
@onready var _token: AnimatedSprite2D = %Token


func _ready() -> void:
	# 1. 의뢰 중이 아니면 새 의뢰(새 지도 + 새 파티)를 시작한다
	if not StageRun.is_active():
		StageRun.start_run(map_seed)
	# 2. 칸마다 틀 씬을 복제해서 놓는다
	for node in StageRun.progress.nodes:
		var view: StageNodeView = NODE_VIEW.instantiate()
		%Cells.add_child(view)
		view.position = cell_position(node)
		view.set_node(node, cell_size, _label_of(node))
		views.append(view)
	_token.position = cell_position(StageRun.progress.current())
	_token.play(&"idle")
	# 3. 입력과 버튼
	%MapArea.gui_input.connect(_on_map_input)
	%MapArea.mouse_exited.connect(hover.bind(-1))
	%BackButton.pressed.connect(StageRun.leave_run)
	for i in %Choices.get_child_count():
		(%Choices.get_child(i) as Button).pressed.connect(choose.bind(i))
	var request := StageRun.current_request
	%Title.text = request.loc_title() if request else tr("UI_STAGE_TITLE")
	# 4. 처음 모양. 수호자를 이기고 돌아온 결정이면 바로 정화할지 묻는다
	var here := StageRun.progress.current()
	_show_panel(_kind_name(here), tr("UI_STAGE_INTRO") if here.kind == K.START else "")
	refresh()
	if StageRun.progress.can_purify():
		_ask_purify()


## 칸 가운데의 위치 (Map 기준)
func cell_position(node: StageNode) -> Vector2:
	return node.unit_position() * cell_size


## 지금 걸을 수 있는지 (걷는 중이 아니고, 골라야 할 버튼이 없음)
func can_walk() -> bool:
	return not _walking and _actions.is_empty()


## 진행 상태대로 칸과 오른쪽 숫자를 다시 그린다.
## wave_from 이 0 이상이면 정화한 칸들이 그 칸에서부터 물결처럼 바뀐다
func refresh(wave_from := -1) -> void:
	var progress := StageRun.progress
	var reachable := progress.reachable()
	for i in views.size():
		var pure := progress.is_purified(progress.nodes[i].zone)
		var delay := 0.0
		if wave_from >= 0 and pure:
			delay = views[i].position.distance_to(views[wave_from].position) / wave_speed
			views[i].pop(delay)
		views[i].show_state(progress.is_known(i), pure, i in reachable, delay)
	%LampValue.text = str(progress.lamp)
	%ErosionValue.text = str(progress.erosion)
	%ShardValue.text = str(StageRun.wallet.shards)
	# 파티 체력과 결정 효과
	var members: PackedStringArray = []
	for u in StageRun.party:
		members.append(tr("UI_STAGE_MEMBER").format(
			{"name": u.data.loc_name(), "hp": u.hp, "max": u.get_stat(BattleTypes.Stat.HP)}))
	%Party.text = "\n".join(members)
	var effects: PackedStringArray = []
	for crystal in StageRun.EXPLORE.crystals:
		var key := "UI_STAGE_CRYSTAL_PURE" if progress.is_purified(crystal.zone) else "UI_STAGE_CRYSTAL_ON"
		effects.append(tr(key).format({"name": crystal.loc_name(), "effect": crystal.loc_effect()}))
	%Effects.text = "\n".join(effects)


# --- 입력 ---

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map_left"):
		_cycle(-1)
	elif event.is_action_pressed("map_right"):
		_cycle(1)
	elif event.is_action_pressed("ui_accept"):
		walk_to(hovered)
	else:
		return
	get_viewport().set_input_as_handled()


func _on_map_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		hover(cell_at(event.global_position))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		walk_to(cell_at(event.global_position))


## 화면 좌표에 있는 칸 번호 (없으면 -1). 육각 칸은 "가장 가까운 가운데"가 곧 그 칸이다
func cell_at(screen_position: Vector2) -> int:
	var mouse := screen_position - _map.global_position
	var best := -1
	var best_distance := cell_size
	for i in views.size():
		var distance := mouse.distance_to(views[i].position)
		if distance < best_distance:
			best = i
			best_distance = distance
	return best


## 칸을 고른다: 그 칸까지의 길과 드는 등불을 미리 보여 준다 (갈 수 없으면 표시 없음)
func hover(index: int) -> void:
	if index == hovered:
		return
	hovered = index
	%Hint.text = ""
	for view in views:
		view.show_path(false)
	if index < 0 or not can_walk():
		return
	var progress := StageRun.progress
	var weather := _weather_line(index)
	var path := progress.route_to(index)
	if path.is_empty():
		# 처음부터 보이는 결정·공허핵은 길이 없어도 날씨 아이콘의 뜻을 알려 준다
		%Hint.text = weather
		return
	var cost := 0
	for i in path:
		views[i].show_path(true)
		cost += progress.lamp_cost(i)
	%Hint.text = tr("UI_STAGE_HINT").format({"name": _kind_name(progress.nodes[index]),
		"steps": path.size(), "lamp": mini(cost, progress.lamp)})
	if cost > progress.lamp:
		%Hint.text += tr("UI_STAGE_HINT_EROSION").format({"erosion": cost - progress.lamp})
	if weather != "":
		%Hint.text += "\n" + weather


# 그 칸의 날씨 한 줄. 무엇인지 모르는 칸, 이미 이긴 칸, 날씨가 없는 칸이면 빈 글자
func _weather_line(index: int) -> String:
	var node := StageRun.progress.nodes[index]
	if node.weather == null or node.is_open() or not StageRun.progress.is_known(index):
		return ""
	return node.weather.line()


## 갈 수 있는 칸을 왼쪽 → 오른쪽 순서로 하나씩 고른다 (끝에서 반대쪽으로 돈다)
func _cycle(delta: int) -> void:
	if not can_walk():
		return
	var list := StageRun.progress.reachable()
	if list.is_empty():
		return
	list.sort_custom(func(a: int, b: int) -> bool:
		var pa := views[a].position
		var pb := views[b].position
		return pa.y < pb.y if is_equal_approx(pa.x, pb.x) else pa.x < pb.x)
	var now := list.find(hovered)
	if now < 0:
		hover(list[0] if delta > 0 else list[-1])
	else:
		hover(list[wrapi(now + delta, 0, list.size())])


## 그 칸으로 한 칸씩 걸어가서 그 칸의 일을 연다. 지금 칸을 고르면 남겨 둔 결정을 다시 연다
func walk_to(index: int) -> void:
	if index < 0 or not can_walk():
		return
	var progress := StageRun.progress
	if index == progress.at:
		_arrive()
		return
	var path := progress.route_to(index)
	if path.is_empty():
		return
	hover(-1)
	_walking = true
	for i in path:
		progress.step(i)
		refresh()
		var to := views[i].position
		if not is_equal_approx(to.x, _token.position.x):
			_token.flip_h = to.x < _token.position.x
		var tween := create_tween()
		tween.tween_property(_token, "position", to, step_time)
		await tween.finished
	_walking = false
	var lamp_out := progress.lamp == 0 and progress.lamp_cost(progress.at) > 0
	_show_panel(_kind_name(progress.current()), tr("UI_STAGE_LAMP_OUT") if lamp_out else "")
	_arrive()


# --- 칸에서 생기는 일 ---

func _arrive() -> void:
	var progress := StageRun.progress
	var node := progress.current()
	if progress.can_purify():
		_ask_purify()
	elif node.is_open():
		return
	elif node.is_battle():
		_ask_battle()
	elif node.kind == K.LOOT:
		var data := StageRun.EXPLORE
		var body := tr("UI_STAGE_LOOT_LAMP").format({"lamp": data.loot_lamp}) if StageRun.pick_loot() \
			else tr("UI_STAGE_LOOT_SHARDS").format({"shards": data.loot_shards})
		_show_panel(_kind_name(node), body)
		refresh()
	else:
		# 이벤트·휴식·상점은 바로 그 화면으로
		StageRun.enter_current()


func _ask_battle() -> void:
	var node := StageRun.progress.current()
	var title := _kind_name(node)
	if node.kind == K.CRYSTAL:
		title = tr("UI_STAGE_GUARDIAN").format({"name": title})
	var body := tr("UI_STAGE_BOSS_BODY" if node.kind == K.BOSS else "UI_STAGE_BATTLE_BODY")
	var weather := _weather_line(StageRun.progress.at)
	if weather != "":
		body += "\n" + weather
	_show_panel(title, body, [
		[tr("UI_STAGE_FIGHT"), StageRun.enter_current],
		[tr("UI_STAGE_RETREAT"), _retreat]])


func _retreat() -> void:
	StageRun.progress.retreat()
	_token.position = views[StageRun.progress.at].position
	_show_panel(_kind_name(StageRun.progress.current()), tr("UI_STAGE_RETREATED"))
	refresh()


func _ask_purify() -> void:
	var node := StageRun.progress.current()
	var crystal := StageRun.EXPLORE.crystal_of(node.zone)
	var body := tr("UI_STAGE_PURIFY_BODY").format(
		{"lamp": StageRun.EXPLORE.purify_lamp, "effect": crystal.loc_effect()})
	var left := StageRun.progress.battles_left(node.zone)
	if left > 0:
		body += "\n" + tr("UI_STAGE_PURIFY_BATTLES").format({"count": left})
	_show_panel(crystal.loc_name(), body, [
		[tr("UI_STAGE_PURIFY"), _purify],
		[tr("UI_STAGE_PURIFY_LATER"), _show_panel.bind(crystal.loc_name(), tr("UI_STAGE_LEFT_CRYSTAL"))]])


# 정화: 이 칸에서부터 색이 퍼져 나간다
func _purify() -> void:
	StageRun.purify()
	_show_panel(_kind_name(StageRun.progress.current()), tr("UI_STAGE_PURIFIED"))
	refresh(StageRun.progress.at)


# --- 안내 칸 ---

## 안내 칸의 글과 버튼을 바꾼다. choices = [[버튼 글, 할 일], ...] (버튼은 씬의 %Choices 만큼)
func _show_panel(title: String, body: String, choices: Array = []) -> void:
	hover(-1)
	%PanelTitle.text = title
	%PanelBody.text = body
	_actions.clear()
	for i in %Choices.get_child_count():
		var button: Button = %Choices.get_child(i)
		button.visible = i < choices.size()
		if button.visible:
			button.text = choices[i][0]
			_actions.append(choices[i][1])
	if not choices.is_empty():
		(%Choices.get_child(0) as Button).grab_focus()


## 안내 칸의 index 번째 버튼을 누른다
func choose(index: int) -> void:
	if _walking or index >= _actions.size():
		return
	var action := _actions[index]
	_actions.clear()
	action.call()


# 화면에 보일 칸 이름. 결정은 그 결정의 이름, 보스는 공허핵
func _kind_name(node: StageNode) -> String:
	if node.kind == K.CRYSTAL:
		return StageRun.EXPLORE.crystal_of(node.zone).loc_name()
	if node.kind == K.BOSS:
		return tr("UI_STAGE_CORE")
	return tr(StageNodeView.KIND_KEYS[node.kind])


# 칸 아래 이름표는 결정과 공허핵에만
func _label_of(node: StageNode) -> String:
	return _kind_name(node) if node.kind in [K.CRYSTAL, K.BOSS] else ""
