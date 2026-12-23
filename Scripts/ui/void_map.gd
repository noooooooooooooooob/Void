class_name VoidMap
extends Control
## 사무소 공허 지도 패널의 내용 (2026-12-03). 씬: `Scenes/ui/office_screen/void_map.tscn`.
## 공허 지도 패널(office_panel.tscn, 02)에 넣는다.
##
## - 왼쪽: 지도 종이(%MapArea) 위에 **수락한 의뢰**마다 핀 하나 (RequestData.map_position 자리, %PinTemplate 복제)
## - 오른쪽: 고른 핀의 의뢰 제목·종류·지역·난이도 + "공허로 진입" 버튼 → StageRun.start_request (스테이지 지도로)
## - 수락한 의뢰가 없으면 "의뢰 게시판에서 의뢰를 수락하세요" 안내
## - 조작: 핀 클릭, ↑↓/W·S 로 고르기, Enter·Space·E 로 진입. 패널이 보일 때만 키를 받는다
## - 의뢰 게시판에서 수락하면 바로 핀이 생긴다 (StageRun.accepted_changed)

## 의뢰 데이터(.tres) 폴더 (의뢰 게시판과 같은 폴더)
@export_dir var request_dir := "res://requests"

## 현재 도판에 보이는 의뢰, 반대편 축척의 의뢰는 탭의 숫자로 알려 준다.
var outskirts := false
var _accepted: Array[RequestData] = []
var _tabs: Array[Button] = []
var _paper: TextureRect
var pins: Array[RequestData] = []
## 지금 고른 핀의 의뢰 (없으면 null)
var selected: RequestData = null
## 수락 상태를 가진 노드 (기본 = 자동 로드 StageRun. 테스트는 stage_run.gd 를 new() 해서 넣는다)
var run: Node = null

var _all: Array[RequestData] = []  # 폴더의 의뢰 전부
var _pin_nodes: Array[Button] = []  # 템플릿에서 복제한 핀 (pins 와 같은 순서)


func _ready() -> void:
	%PinTemplate.visible = false
	_paper = %MapArea.get_node("MapPaper")
	_paper.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_paper.position = Vector2(73,56)
	_paper.size = Vector2(674,674)
	_paper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_paper.modulate = Color(.93,.89,.87)
	ExpeditionUI.panel(%MapArea,Rect2(0,0,820,736),Color("171623"),ExpeditionUI.RIM)
	%MapArea.move_child(%MapArea.get_child(-1),0)
	%MapArea.get_node("MapCaption").hide()
	%EmptyHint.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	%EmptyHint.position = Vector2(86,653)
	%EmptyHint.size = Vector2(648,65)
	%EmptyHint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	%EmptyHint.add_theme_color_override("font_color",ExpeditionUI.PAPER)
	%EmptyHint.add_theme_font_size_override("font_size",18)
	%EmptyHint.add_theme_stylebox_override("normal",ExpeditionUI.box())
	for i in 2:
		var tab := ExpeditionUI.button(%MapArea,"",Rect2(73+339*i,6,335,45),show_area.bind(i==1))
		tab.focus_mode = Control.FOCUS_NONE
		tab.toggle_mode = true
		tab.add_theme_color_override("font_pressed_color",ExpeditionUI.PAPER)
		_tabs.append(tab)
	%EnterButton.pressed.connect(enter)
	# 지도 크기가 바뀌면(창 크기) 핀 자리를 다시 잡는다
	%MapArea.resized.connect(_place_pins)
	if run == null:
		set_run(get_node_or_null("/root/StageRun"))
	var contracts := RequestData.load_all(request_dir)
	if run == StageRun:
		contracts.append(StageRun.first_request())
	set_requests(contracts)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		show_area(not outskirts)
	elif event.is_action_pressed("ui_up") or _is_key(event, KEY_W):
		move_selection(-1)
	elif event.is_action_pressed("ui_down") or _is_key(event, KEY_S):
		move_selection(1)
	elif event.is_action_pressed("ui_accept") or _is_key(event, KEY_E):
		# 진입하면 장면이 바뀌므로 처리 표시를 먼저
		get_viewport().set_input_as_handled()
		enter()
		return
	else:
		return
	get_viewport().set_input_as_handled()


## 수락 상태를 가진 노드를 바꾼다 (테스트용). 수락이 바뀌면 핀을 다시 만든다
func set_run(node: Node) -> void:
	if run and run.accepted_changed.is_connected(refresh):
		run.accepted_changed.disconnect(refresh)
	run = node
	if run:
		run.accepted_changed.connect(refresh)
	if is_node_ready():
		refresh()


## 의뢰 목록을 바꾸고 핀을 다시 만든다
func set_requests(list: Array[RequestData]) -> void:
	_all = list.duplicate()
	refresh()


## 수락한 의뢰로 핀을 다시 만든다. 고른 핀이 사라졌으면 첫 핀으로
func refresh() -> void:
	var codes: PackedStringArray = run.accepted_codes if run else PackedStringArray()
	var accepted := RequestData.filtered(RequestData.sort_for_board(_all,codes),RequestData.Filter.ALL,RequestData.Show.ACCEPTED,codes)
	for r in accepted:
		if not _accepted.has(r) and (not selected or r.outskirts != outskirts):
			selected = r
			break
	_accepted = accepted
	if not selected in _accepted:
		selected = _accepted[0] if _accepted else null
	show_area(selected.outskirts if selected else outskirts)


## 수도와 근교를 전환한다. 빈 탭에서도 반대편 의뢰의 정보가 남지 않게 한다.
func show_area(outside: bool) -> void:
	outskirts = outside
	_paper.texture = ExpeditionUI.chart(outside)
	pins = _accepted.filter(func(r: RequestData): return r.outskirts == outside)
	for i in 2:
		var count := pins.size() if (i==1) == outside else _accepted.size()-pins.size()
		_tabs[i].text = tr("UI_HB_CITY" if i==0 else "UI_HB_COUNTRY")+"   ·   "+str(count)
		_tabs[i].set_pressed_no_signal((i==1)==outside)
	%EmptyHint.text = tr("UI_MAP_EMPTY" if _accepted.is_empty() else "UI_HB_NO_LOCAL")
	# 1. 기존 핀 지우고 의뢰마다 하나씩 복제
	for p in _pin_nodes:
		%MapArea.remove_child(p)
		p.queue_free()
	_pin_nodes.clear()
	for r in pins:
		var pin: Button = %PinTemplate.duplicate()
		pin.visible = true
		pin.text = r.card_title()
		pin.add_theme_stylebox_override("normal", ExpeditionUI.box())
		pin.add_theme_stylebox_override("pressed", ExpeditionUI.box(Color("773a32"),ExpeditionUI.GOLD,2))
		pin.add_theme_stylebox_override("hover", ExpeditionUI.box(Color("3f3547"),ExpeditionUI.JADE,2))
		for state in ["normal","pressed","hover"]:
			var style := pin.get_theme_stylebox(state)
			style.content_margin_left = 14
			style.content_margin_right = 14
		pin.add_theme_color_override("font_color",ExpeditionUI.PAPER)
		pin.add_theme_color_override("font_pressed_color",ExpeditionUI.PAPER)
		pin.custom_minimum_size.y = 42
		pin.pressed.connect(select.bind(r))
		%MapArea.add_child(pin)
		_pin_nodes.append(pin)
	_place_pins()
	# 2. 선택 맞추기
	if not selected in pins:
		selected = pins[0] if not pins.is_empty() else null
	_refresh_selection()


## 핀을 고른다 (지도에 없는 의뢰는 무시)
func select(r: RequestData) -> void:
	if r in pins:
		selected = r
		_refresh_selection()


## 의뢰 게시판 "지도에서 보기": 그 의뢰가 지도에 있으면 고른다
func focus(r: RequestData) -> void:
	if r in _accepted and r.outskirts != outskirts:
		show_area(r.outskirts)
	select(r)


## 선택을 dir(+1 다음, -1 앞) 핀으로. 끝에서는 멈춘다
func move_selection(dir: int) -> void:
	var i := pins.find(selected) + dir
	if i >= 0 and i < pins.size():
		select(pins[i])


## 고른 의뢰로 공허에 들어간다 (StageRun.start_request → 스테이지 지도). 고른 핀이 없으면 아무 일 없음
func enter() -> void:
	if selected and run:
		run.start_request(selected)


## 핀을 map_position(0~1) 자리에 놓는다 (핀 왼쪽 위가 아니라 핀 머리 가운데가 그 자리)
func _place_pins() -> void:
	var area: Vector2 = %MapArea.size
	for i in _pin_nodes.size():
		var pin := _pin_nodes[i]
		var p := _paper.position + pins[i].map_position.clamp(Vector2.ZERO,Vector2.ONE)*_paper.size
		pin.reset_size()
		pin.position = (p - Vector2(pin.size.x / 2, pin.size.y / 2)).clamp(Vector2(0,56), area - pin.size)
		# 앞 핀과 겹치면(같은 자리) 겹치지 않을 때까지 아래로 내린다
		var moved := true
		while moved:
			moved = false
			for j in i:
				if _pin_nodes[j].get_rect().grow(4).intersects(pin.get_rect()):
					pin.position.y = _pin_nodes[j].position.y + _pin_nodes[j].size.y + 8
					moved = true


## 핀 눌림 모양 + 오른쪽 정보를 지금 선택에 맞춘다
func _refresh_selection() -> void:
	for i in _pin_nodes.size():
		_pin_nodes[i].set_pressed_no_signal(pins[i] == selected)
	%EmptyHint.visible = pins.is_empty()
	%Info.visible = selected != null
	if selected == null:
		return
	var r := selected
	%InfoChapter.text = r.chapter_line()
	%InfoTitle.text = r.card_title()
	%InfoRegion.text = r.loc_region()
	%InfoRank.text = r.loc_rank()
	%InfoEnemies.text = r.loc_enemies()
	%InfoReward.text = r.loc_reward_text()


## event 가 keycode 키를 누른 순간인지 (W/S/E — ui_* 액션에 없는 키)
func _is_key(event: InputEvent, keycode: Key) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.keycode == keycode
