class_name StageMap
extends Control
## 스테이지 지도 화면. stage_map.tscn 의 스크립트.
## StageRun(자동 로드)의 지도를 그리고, 다음 노드 고르기·실행 입력을 받는다.
## 의뢰 중이 아니면(시작 화면에서 막 들어왔거나 이 씬을 F6 으로 열었을 때) 새 의뢰를 시작한다.
##
## 지도는 위(시작)에서 아래(보스)로 내려가고 세로로 스크롤된다 (2026-12-03).
##
## 조작:
##   - A / ←, D / → : 갈 수 있는 다음 노드 사이에서 커서를 왼쪽·오른쪽으로 옮긴다
##   - 마우스 클릭   : 갈 수 있는 노드를 누르면 커서가 그리로. 커서가 있는 노드를 한 번 더 누르면 실행
##   - 스페이스 / 엔터 : 커서가 있는 노드를 실행
##   - 마우스 휠, 빈 곳을 누른 채 끌기 : 지도를 위·아래로 훑어본다
## 노드 모양은 stage_node_view.tscn, 선 모양(두께·기본 색)은 link_line.tscn 에서 고친다.
## v7 양피지 (2026-12-03): 어두운 사무소 그림 위에 지도 종이(%MapSheet, 스크롤과 같이 움직임)를 깔고 그 위에 잉크 선·도장 노드.

## 노드 하나를 그리는 틀 씬
const NODE_VIEW := preload("res://Scenes/ui/stage_map/stage_node_view.tscn")
## 길 하나를 그리는 틀 씬 (Line2D)
const LINK_LINE := preload("res://Scenes/ui/stage_map/link_line.tscn")

## 열 사이 간격 (px, 노드 중심 기준)
@export var column_gap := 260.0
## 층 사이 간격 (px, 노드 중심 기준)
@export var row_gap := 220.0
## 맨 위(시작 노드 중심)와 맨 아래(보스 노드 중심)에 두는 여백 (px)
@export var edge_margin := 160.0
## 새 의뢰를 시작할 때의 지도 seed. 0 이면 매번 다른 지도, 숫자를 넣으면 항상 같은 지도 (확인용)
@export var map_seed := 0
## 지나온 길의 선 색 (v7: 진한 잉크)
@export var passed_link_color := Color("231a12")
## 지금 갈 수 있는 길의 선 색 (v7: 밀랍 빨강)
@export var choice_link_color := Color("7e2a1e")

## 지금 지도의 노드들 ([0] = 시작, 마지막 = 보스)
var nodes: Array[StageNode] = []
## 노드마다 하나씩 만든 화면 부품 (nodes 와 같은 순서)
var views: Array[StageNodeView] = []

var _link_lines := {}  # [출발 노드, 도착 노드] → Line2D
var _link_color := Color.WHITE  # link_line.tscn 의 기본 선 색 (다시 칠할 때 되돌릴 색)

# 빈 곳을 끄는 중인지, 끌기 시작한 마우스 높이와 그때의 스크롤 값
# (움직인 만큼씩 더하지 않고 시작점에서 다시 계산한다 — 소수 px 이동이 버려지지 않게)
var _dragging := false
var _drag_from_y := 0.0
var _drag_from_scroll := 0

@onready var _scroll: ScrollContainer = %Scroll
@onready var _content: Control = %Content  # 스크롤되는 전체 영역. 높이가 지도 길이
@onready var _map: Control = %Map  # 지도의 원점 (Content 의 위 가운데)
@onready var _links: Control = %Links  # 선들을 담는 곳. 노드 네모보다 먼저 있어서 선이 네모 밑에 깔린다


func _ready() -> void:
	# 1. 의뢰 중이 아니면 새 의뢰(새 지도 + 새 파티)를 시작한다
	if not StageRun.is_active():
		StageRun.start_run(map_seed)
	nodes = StageRun.progress.nodes
	_content.custom_minimum_size.y = edge_margin * 2 + (StageGenerator.FLOORS + 1) * row_gap
	_content.gui_input.connect(_on_content_gui_input)
	# 2. 길(선)을 먼저 긋는다 → 나중에 놓는 노드 네모가 선 위에 덮여서, 선이 네모 밑에 깔린다
	_draw_links()
	# 3. 노드마다 틀 씬을 복제해서 Map 안에 놓는다
	for node in nodes:
		var view: StageNodeView = NODE_VIEW.instantiate()
		_map.add_child(view)
		view.set_node(node)
		# 위치는 노드 "중심" 기준이라 크기의 절반만큼 당긴다
		view.position = cell_position(node) - view.size / 2
		view.clicked.connect(_on_view_clicked)
		views.append(view)
	# 4. 현재 위치·커서·지나온 길 표시
	refresh()
	# 5. "← 사무소로": 확인 없이 의뢰를 끝내고 사무소로
	%BackButton.pressed.connect(StageRun.leave_run)
	# 6. 현재 위치가 보이게. 스크롤 범위는 컨테이너 배치가 끝나야 정해지므로 한 프레임 기다린다
	await get_tree().process_frame
	scroll_to_current()


## 노드의 위치 (Map 기준, 노드 중심). Map 이 화면 가운데라서 가로는 가운데에서 떨어진 만큼
func cell_position(node: StageNode) -> Vector2:
	return Vector2(node.x_offset() * column_gap, edge_margin + node.row * row_gap)


## 현재 노드가 화면 위에서 35% 높이에 오게 스크롤한다 (아래쪽 다음 층들이 더 많이 보이게). 끝에서는 멈춘다
func scroll_to_current() -> void:
	_scroll.scroll_vertical = roundi(cell_position(StageRun.progress.current).y - _scroll.size.y * 0.35)


## 진행 상태대로 노드 상태(현재·고름·갈 수 있음·지나옴·잠김)와 선 색을 다시 칠한다
func refresh() -> void:
	var progress := StageRun.progress
	var choices := progress.choices()
	var selected := progress.selected()
	# 1. 노드 상태
	for view in views:
		var node := view.node
		if node == progress.current:
			view.set_state(StageNodeView.State.CURRENT)
		elif node == selected:
			view.set_state(StageNodeView.State.SELECTED)
		elif node in choices:
			view.set_state(StageNodeView.State.CHOICE)
		elif node.cleared:
			view.set_state(StageNodeView.State.CLEARED)
		else:
			view.set_state(StageNodeView.State.LOCKED)
	# 2. 선 색: 지금 갈 수 있는 길 / 지나온 길 / 나머지(틀 색 그대로)
	for key in _link_lines:
		var line: Line2D = _link_lines[key]
		var from: StageNode = key[0]
		var to: StageNode = key[1]
		if from == progress.current and to in choices:
			line.default_color = choice_link_color
		elif from.cleared and to.cleared:
			line.default_color = passed_link_color
		else:
			line.default_color = _link_color


## 커서가 있는 노드가 화면 밖이면(멀리 훑어보던 중) 현재 위치로 스크롤하고 true. 보이면 그대로 두고 false
func scroll_back_if_hidden() -> bool:
	var selected := StageRun.progress.selected()
	for view in views:
		if view.node == selected and not _scroll.get_global_rect().encloses(view.get_global_rect()):
			scroll_to_current()
			return true
	return false


# --- 입력 ---

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map_left"):
		StageRun.progress.move_cursor(-1)
		refresh()
		scroll_back_if_hidden()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("map_right"):
		StageRun.progress.move_cursor(1)
		refresh()
		scroll_back_if_hidden()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		# 안 보이는 방에 모르고 들어가지 않게, 화면 밖이면 이번에는 돌아오기만 한다
		if not scroll_back_if_hidden():
			StageRun.enter_selected()


## 노드 클릭: 커서가 있는 노드면 실행, 갈 수 있는 다른 노드면 커서만 옮긴다
func _on_view_clicked(view: StageNodeView) -> void:
	var progress := StageRun.progress
	if view.node == progress.selected():
		StageRun.enter_selected()
	elif progress.select(view.node):
		refresh()


## 지도의 빈 곳을 왼쪽 버튼으로 누른 채 끌면 스크롤한다 (노드 위 클릭은 노드가 먼저 받는다)
func _on_content_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		_drag_from_y = event.global_position.y
		_drag_from_scroll = _scroll.scroll_vertical
	elif event is InputEventMouseMotion and _dragging:
		_scroll.scroll_vertical = roundi(_drag_from_scroll + _drag_from_y - event.global_position.y)


# --- 선 ---

## 노드 사이 길을 선으로 긋는다. 길 하나마다 link_line.tscn 을 instantiate 해서 Links 안에 놓는다.
## 선은 출발 노드 중심 → 도착 노드 중심. 양 끝은 노드 네모에 가려져서 네모 사이만 보인다
## (이름이 _draw 가 아닌 이유: _draw 는 Godot 이 직접 그리기용으로 쓰는 이름이라 겹친다)
func _draw_links() -> void:
	for node in nodes:
		for to in node.next:
			var line: Line2D = LINK_LINE.instantiate()
			line.add_point(cell_position(node))
			line.add_point(cell_position(to))
			_links.add_child(line)
			_link_color = line.default_color
			_link_lines[[node, to]] = line
