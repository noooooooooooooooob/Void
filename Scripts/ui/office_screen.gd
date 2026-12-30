class_name OfficeScreen
extends Control
## 사무소(로비) 화면. 위에서 본 방(%Room)을 걸어 다니며 물건을 써서 보드 01~07 을 연다. 씬: `Scenes/ui/office_screen/office_screen.tscn`.
##
## - 방의 물건(OfficeProp.panel_index)을 쓰면 그 번호의 보드(%Panels 의 OfficePanel 7개)가 화면 가득 열린다. 숫자키 1~7 도 된다
## - 한 번에 보드 하나. 열고 닫을 때 먹이 덮었다 걷힌다(ScreenTransition.swap). ESC·닫기 꼬리표 → 닫힘
## - 보드가 없을 때 ESC 는 설정 창. 보드나 설정 창이 열려 있는 동안은 걷지 못한다
## - 방 위의 것(%Hud): 자금, 하루 마치기(아직 "준비 중"), 설정, 첫 원정·이야기 버튼, 처음 한 번만 뜨는 조작 안내
## - 의뢰 게시판(%RequestsBoard): "의뢰 수락" = 수락 표시만, "지도에서 보기" → 공허 지도 보드를 열고 그 의뢰 핀을 고름
## - 공허 지도(%VoidMapView): 수락한 의뢰 핀 → "공허로 들어간다" → StageRun.start_request
## - 일지(%StoryList): 고른 컷신 하나만 재생하고, 끝나면 일지가 열린 채로 돌아온다

## 의뢰 게시판·공허 지도 보드 번호 (0 부터)
const REQUESTS_INDEX := 0
const VOID_MAP_INDEX := 1
## 이야기의 첫 장면 (프롤로그 → 튜토리얼 → 첫 원정)
const PROLOGUE := "res://Scenes/cutscenes/scene_01_orphanage.tscn"

## 사무소가 다음에 열릴 때 바로 열 보드 번호 (없으면 -1). 컷신을 보고 일지로 돌아올 때 쓰고, 한 번 쓰면 지워진다
static var reopen_index := -1
## 조작 안내를 이미 봤는지. 게임을 켜고 처음 한 번만 보여 준다
static var hint_seen := false

## 자금 (cr.). 자금 시스템이 생기기 전까지 이 값을 그대로 보여 준다
@export var funds := 0:
	set(v):
		funds = v
		if is_node_ready():
			%FundsLabel.text = tr("UI_OFFICE_FUNDS") % format_funds(funds)

## 지금 열린 보드 번호 (0 부터, 없으면 -1). 테스트에서도 읽는다
var open_index := -1

## 씬을 바꾸는 함수 (테스트에서는 바꿔 끼운다)
var change_scene: Callable = func(path: String): ScreenTransition.go_file(path)

var _panels: Array[OfficePanel] = []


func _ready() -> void:
	# 1. 보드를 순서대로 모으고 방의 물건과 잇는다
	_panels.assign(%Panels.get_children())
	for panel in _panels:
		panel.close_requested.connect(close_panel)
		panel.close()
	%Room.prop_used.connect(open_panel)
	%Room.walked.connect(_end_hint)
	%SettingsPanel.visibility_changed.connect(_update_room)
	# 2. 버튼들
	%SettingsButton.pressed.connect(%SettingsPanel.open)
	%EndDayButton.pressed.connect(func(): %Toast.say(tr("UI_OFFICE_END_DAY_SOON")))
	%FirstButton.pressed.connect(_first_expedition)
	%StoryButton.pressed.connect(_story)
	# 3. 보드 안의 것들
	%RequestsBoard.map_requested.connect(_on_map_requested)
	%VoidMapView.board_requested.connect(open_panel.bind(REQUESTS_INDEX))
	%StoryList.story_picked.connect(_on_story_picked)
	StageRun.accepted_changed.connect(_count_requests)
	_count_requests()
	# 4. 자금 (원정에서 받은 돈까지)과 돌아온 소식
	funds += StageRun.office_pay
	if StageRun.report != "":
		%Toast.say(StageRun.report)
		StageRun.report = ""
	# 5. 조작 안내는 처음 한 번만
	%Hint.visible = not hint_seen
	if not hint_seen:
		%HintPlayer.play(&"show")
	hint_seen = true
	# 6. 컷신을 보고 돌아왔으면 보던 보드를 연 채로 시작한다 (먹은 화면이 바뀔 때 이미 덮여 있다)
	_show_board(reopen_index)
	reopen_index = -1


func _unhandled_input(event: InputEvent) -> void:
	# ESC: 열린 보드 닫기, 없으면 설정 창
	if event.is_action_pressed("ui_cancel"):
		if open_index >= 0:
			close_panel()
		else:
			%SettingsPanel.open()
		get_viewport().set_input_as_handled()
		return
	# 숫자키 1~7: 그 보드 열기/닫기
	if event is InputEventKey and event.pressed and not event.echo:
		var i: int = event.keycode - KEY_1
		if i >= 0 and i < _panels.size():
			toggle(i)
			get_viewport().set_input_as_handled()


## index 번 보드를 연다. 이미 열려 있으면 닫는다
func toggle(index: int) -> void:
	if index == open_index:
		close_panel()
	else:
		open_panel(index)


## index 번 보드를 연다 (0 부터). 다른 보드가 열려 있으면 바꾼다
func open_panel(index: int) -> void:
	if index >= 0 and index < _panels.size() and index != open_index:
		ScreenTransition.swap(_show_board.bind(index))


## 열린 보드를 닫고 방으로 돌아간다
func close_panel() -> void:
	if open_index >= 0:
		ScreenTransition.swap(_show_board.bind(-1))


# index 번 보드만 보인다 (-1 이면 방)
func _show_board(index: int) -> void:
	open_index = index
	for i in _panels.size():
		if i == index:
			_panels[i].open()
		else:
			_panels[i].close()
	_update_room()


# 보드·설정 창이 없을 때만 걸을 수 있다. 방 위의 버튼과 자금은 보드가 열리면 숨는다
func _update_room() -> void:
	%Room.enabled = open_index < 0 and not %SettingsPanel.visible
	%Hud.visible = open_index < 0


# 받을 수 있는(잠기지 않고 아직 수락하지 않은) 의뢰 수를 게시판 이름표에 붙인다
func _count_requests() -> void:
	var open: Array[RequestData] = %RequestsBoard.requests.filter(func(r): return r.is_selectable() and not StageRun.is_accepted(r))
	for prop: OfficeProp in %Room.props():
		if prop.panel_index == REQUESTS_INDEX:
			prop.tag.count = open.size()


# 걷기 시작하면 조작 안내를 치운다
func _end_hint() -> void:
	%HintPlayer.stop()
	%Hint.hide()


# 첫 원정 의뢰를 수락하고 지도에서 보여 준다
func _first_expedition() -> void:
	StageRun.set_accepted(StageRun.first_request(), true)
	_on_map_requested(StageRun.first_request())


# 프롤로그부터 튜토리얼까지 이어지는 이야기를 시작한다
func _story() -> void:
	StageRun.story_part = "intro"
	change_scene.call(PROLOGUE)


# 의뢰 게시판 "지도에서 보기": 공허 지도 보드를 열고 그 의뢰 핀을 고른다 (수락 안 한 의뢰면 고르지 않음)
func _on_map_requested(request: RequestData) -> void:
	%VoidMapView.focus(request)
	open_panel(VOID_MAP_INDEX)


# 일지에서 이야기를 골랐다: 그 컷신만 재생하고, 끝나면 지금 보드(일지)로 돌아온다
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
