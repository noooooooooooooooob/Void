class_name StageNodeView
extends Control
## 스테이지 지도의 노드 하나를 그리는 화면 부품. stage_node_view.tscn 의 스크립트.
## StageMap 이 노드 수만큼 instantiate 해서 set_node() 로 데이터를 넣고, 진행에 따라 set_state() 로 상태를 바꾼다.
## 모양(크기, 글자 크기, 커서 테두리, "현재" 표시 등)은 stage_node_view.tscn 에서 에디터로 고친다.
## v7 양피지 (2026-12-03): 노드 = 잉크 테두리의 둥근 밀랍 도장(%Body 의 StyleBoxFlat 을 복제해 종류 색으로 칠함),
## 커서 = 밀랍 빨강 동그라미, 지나온 노드는 바래고 못 가는 노드는 옅어진다.

## 노드를 클릭했을 때 (StageMap 이 커서 이동·실행을 정한다)
signal clicked(view: StageNodeView)

## 지도 위에서의 상태
## LOCKED 아직 못 감 / CHOICE 지금 갈 수 있음 / SELECTED 커서가 있음 / CURRENT 지금 서 있는 곳 / CLEARED 지나옴
enum State { LOCKED, CHOICE, SELECTED, CURRENT, CLEARED }

## 종류별 화면 이름. 순서 = StageNode.Kind (시작, 전투, 이벤트, 상점, 보스, 휴식, 엘리트)
const KIND_KEYS := ["UI_STAGE_KIND_START", "UI_STAGE_KIND_BATTLE", "UI_STAGE_KIND_EVENT", "UI_STAGE_KIND_SHOP", "UI_STAGE_KIND_BOSS", "UI_STAGE_KIND_REST", "UI_STAGE_KIND_ELITE"]

## 종류별 도장 색 (v7 잉크·밀랍 톤). 순서 = StageNode.Kind (시작, 전투, 이벤트, 상점, 보스, 휴식, 엘리트). 인스펙터에서 바꿀 수 있다
@export var kind_colors: Array[Color] = [
	Color("5e4326"),  # 시작: 세피아
	Color("7e2a1e"),  # 전투: 밀랍 빨강
	Color("2f5c55"),  # 이벤트: 청록 잉크
	Color("9a7434"),  # 상점: 놋쇠
	Color("3d1f38"),  # 보스: 검붉은 자주
	Color("4f6332"),  # 휴식: 올리브
	Color("a2481c"),  # 엘리트: 녹 주황
]
## 아직 못 가는 노드의 색 배율 (조금 옅게). 반투명으로 하면 밑의 선이 글자 위로 비치므로 알파는 1
@export var locked_modulate := Color(0.82, 0.8, 0.76, 1)
## 지나온 노드의 색 배율 (못 가는 노드보다 더 바래게)
@export var cleared_modulate := Color(0.6, 0.57, 0.52, 1)

## 이 화면이 보여주는 노드 데이터
var node: StageNode
## 지금 상태
var state: State = State.LOCKED

@onready var _body: Panel = %Body  # 둥근 도장 (StyleBoxFlat)
@onready var _label: Label = %KindLabel
@onready var _ring: Control = %Ring          # 커서 테두리 (SELECTED 일 때만 보임)
@onready var _here: Control = %HereMark      # "현재" 표시 (CURRENT 일 때만 보임)


## 노드 데이터를 넣고 색·글자를 바꾼다.
## ※ add_child 한 뒤에 불러야 한다 (그 전에는 %Body 등을 아직 못 찾는다)
func set_node(p_node: StageNode) -> void:
	node = p_node
	# 씬의 도장 모양을 복제해서 이 노드 종류 색으로 (다른 노드와 공유하지 않게)
	var style := (_body.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	style.bg_color = kind_colors[node.kind]
	_body.add_theme_stylebox_override("panel", style)
	_label.text = tr(KIND_KEYS[node.kind])


## 상태에 맞게 흐림/어둡게, 커서 테두리, "현재" 표시를 바꾼다
func set_state(p_state: State) -> void:
	state = p_state
	match state:
		State.LOCKED:
			modulate = locked_modulate
		State.CLEARED:
			modulate = cleared_modulate
		_:
			modulate = Color.WHITE
	_ring.visible = state == State.SELECTED
	_here.visible = state == State.CURRENT


## 왼쪽 클릭을 clicked 시그널로 알린다 (자식 노드들은 마우스를 무시하게 해 둬서 여기로 온다)
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)
		accept_event()
