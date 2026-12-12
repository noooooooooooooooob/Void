class_name OfficeScreen
extends Control
## 사무소(로비) 화면. Figma v6 00-A 기본 상태 + 01~07 패널. 씬: `Scenes/ui/office_screen/office_screen.tscn`.
## 설계 docs/superpowers/specs/2026-11-21-ui-frame-design.md 5-2.
##
## - 왼쪽 레일 메뉴(%RailMenu 의 RailMenuItem 7개)를 누르면 같은 순서의 패널(%Panels 의 OfficePanel 7개)이 열린다
## - 한 번에 패널 하나. 같은 메뉴를 다시 누르거나 ESC·닫기 → 닫힘, 다른 메뉴 → 바로 바뀜
## - 숫자키 1~7 로도 연다
## - 오른쪽 위 자금 HUD, 설정 버튼(설정 창 %SettingsPanel 열기), 하루 마치기 버튼(아직 "준비 중")
## - 의뢰 게시판 패널 안의 게시판(%RequestsBoard, requests_board.tscn): "의뢰 수락" = 수락 표시만,
##   "지도에서 보기" → 공허 지도 패널을 열고 그 의뢰 핀을 고름 (2026-12-03)
## - 공허 지도 패널 안의 지도(%VoidMapView, void_map.tscn): 수락한 의뢰 핀 → "공허로 진입" → StageRun.start_request
## - 일지 패널 안의 이야기 목록(%StoryList, story_list.tscn): 고른 컷신 하나만 재생하고, 끝나면 일지가 열린 채로 돌아온다 (2026-12-12)
## - 화면 크기가 1920×1080 보다 크면(다른 비율) 레일은 위아래로 늘고 패널은 오른쪽 빈 곳 가운데에 남는다 (씬의 앵커)

## 공허 지도 패널 번호 (0 부터, 레일 02). "지도에서 보기" 가 연다
const VOID_MAP_INDEX := 1

## 사무소가 다음에 열릴 때 바로 열 패널 번호 (없으면 -1). 컷신을 보고 일지로 돌아올 때 쓰고, 한 번 쓰면 지워진다
static var reopen_index := -1

## 자금 (cr.). 자금 시스템이 생기기 전까지 이 값을 그대로 보여 준다
@export var funds := 0:
	set(v):
		funds = v
		if is_node_ready():
			%FundsLabel.text = format_funds(funds)

## 지금 열린 패널 번호 (0 부터, 없으면 -1). 테스트에서도 읽는다
var open_index := -1

## 씬을 바꾸는 함수 (테스트에서는 바꿔 끼운다)
var change_scene: Callable = func(path: String): get_tree().change_scene_to_file(path)

var _rail: Array[RailMenuItem] = []
var _panels: Array[OfficePanel] = []


func _ready() -> void:
	# 1. 레일 메뉴와 패널을 순서대로 모으고 서로 잇는다
	for c in %RailMenu.get_children():
		if c is RailMenuItem:
			_rail.append(c)
	for c in %Panels.get_children():
		if c is OfficePanel:
			_panels.append(c)
	if _rail.size() != _panels.size():
		push_warning("OfficeScreen: 레일 메뉴(%d)와 패널(%d) 수가 달라요" % [_rail.size(), _panels.size()])
	for i in _rail.size():
		_rail[i].pressed.connect(toggle.bind(i))
	for i in _panels.size():
		_panels[i].close_requested.connect(close_panel)
		_panels[i].close(false)
	# 2. 버튼들
	%SettingsButton.pressed.connect(%SettingsPanel.open)
	%EndDayButton.pressed.connect(func(): %Notice.show_text(tr("UI_OFFICE_END_DAY_SOON")))
	# 의뢰 게시판 (씬에 아직 안 넣었으면 건너뜀)
	var board := get_node_or_null("%RequestsBoard") as RequestsBoard
	if board:
		board.map_requested.connect(_on_map_requested)
	# 일지의 이야기 목록 (씬에 아직 안 넣었으면 건너뜀)
	var stories := get_node_or_null("%StoryList") as StoryList
	if stories:
		stories.story_picked.connect(_on_story_picked)
	# 3. 처음 모양: 패널 없음, 안내 글 보임, 자금 표시
	%FundsLabel.text = format_funds(funds)
	_update_rail()
	# 4. 컷신을 보고 돌아왔으면 보던 패널을 다시 연다
	var back := reopen_index
	reopen_index = -1
	if back >= 0:
		open_panel(back)


func _unhandled_input(event: InputEvent) -> void:
	# ESC: 열린 패널 닫기 (없으면 아무 일 없음)
	if event.is_action_pressed("ui_cancel") and open_index >= 0:
		close_panel()
		get_viewport().set_input_as_handled()
		return
	# 숫자키 1~7: 그 메뉴 열기/닫기
	if event is InputEventKey and event.pressed and not event.echo:
		var i: int = event.keycode - KEY_1
		if i >= 0 and i < _panels.size():
			toggle(i)
			get_viewport().set_input_as_handled()


## index 번 패널을 연다. 이미 열려 있으면 닫는다. 다른 패널이 열려 있으면 연출 없이 닫고 바꾼다
func toggle(index: int) -> void:
	if index == open_index:
		close_panel()
		return
	open_panel(index)


## index 번 패널을 연다 (0 부터)
func open_panel(index: int) -> void:
	if index < 0 or index >= _panels.size():
		return
	if open_index >= 0:
		_panels[open_index].close(false)
	open_index = index
	_panels[index].open()
	_update_rail()


## 열린 패널을 닫는다
func close_panel() -> void:
	if open_index < 0:
		return
	_panels[open_index].close()
	open_index = -1
	_update_rail()


## 레일의 선택 모양과 "메뉴를 고르면…" 안내 글을 지금 열린 패널에 맞춘다
func _update_rail() -> void:
	for i in _rail.size():
		_rail[i].set_selected(i == open_index)
	%EmptyHint.visible = open_index < 0


## 의뢰 게시판 "지도에서 보기": 공허 지도 패널을 열고 그 의뢰 핀을 고른다 (수락 안 한 의뢰면 고르지 않음)
func _on_map_requested(request: RequestData) -> void:
	open_panel(VOID_MAP_INDEX)
	var map := get_node_or_null("%VoidMapView") as VoidMap
	if map:
		map.focus(request)


## 일지에서 이야기를 골랐다: 그 컷신만 재생하고, 끝나면 지금 패널(일지)로 돌아온다
func _on_story_picked(cutscene: String) -> void:
	reopen_index = open_index
	change_scene.call(cutscene)


## 자금을 세 자리마다 쉼표로 ("1250" → "1,250", 음수도)
static func format_funds(value: int) -> String:
	var digits := str(absi(value))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return ("-" if value < 0 else "") + digits + out
