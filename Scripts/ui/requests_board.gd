class_name RequestsBoard
extends Control
## 사무소 의뢰 게시판 패널의 내용 (Figma v6 01-A → 2026-12-03 메일함식으로 바꿈). 씬: `Scenes/ui/office_screen/requests_board.tscn`.
## 의뢰 게시판 패널(office_panel.tscn 의 %Content)에 넣는다. 설계 docs/superpowers/specs/2026-11-24-request-board-design.md 4-2.
##
## - 왼쪽 위: 종류 탭 4개(전체 N / 본편 / 사이드 / 반복) + 수락 보기 3개(모두 / 수락함 / 미수락) + 정렬 버튼(누를 때마다 다음 정렬)
## - 왼쪽: 의뢰 카드 목록 (스크롤, request_card.tscn 을 의뢰 수만큼 복제). 수락한 의뢰가 맨 앞에 표시와 함께
## - 오른쪽: 고른 의뢰의 의뢰인·장·제목·인용·정보·목표·보상 + "지도에서 보기" · "의뢰 수락"/"수락 취소" 버튼 + 긴급 도장
## - 조작: 카드 클릭, ↑↓/W·S 로 고르기(잠긴 카드는 건너뜀), Enter·Space·E 로 수락 켜고 끄기. 패널이 보일 때만 키를 받는다
## - 수락은 표시만 한다 (StageRun.accepted_codes). 의뢰 시작은 공허 지도의 "공허로 진입" (2026-12-03 사용자 결정)

## "지도에서 보기". OfficeScreen 이 공허 지도 패널을 열고 이 의뢰 핀을 고른다
signal map_requested(request: RequestData)

## 카드 한 장 틀 씬 (의뢰 수만큼 instantiate)
const CARD_SCENE := preload("res://Scenes/ui/office_screen/request_card.tscn")
## 필터 칩 그림: 고른 칩(연보라 꽉 참) / 안 고른 칩(연보라 테두리, 반복 의뢰는 청록 테두리)
const CHIP_FILLED := preload("res://Art/ui/requests/chip_filled.svg")
const CHIP_MAIN := preload("res://Art/ui/requests/chip_main.svg")
const CHIP_REPEAT := preload("res://Art/ui/requests/chip_repeat.svg")

## 의뢰 데이터(.tres) 폴더. 시작할 때 이 폴더의 의뢰를 모두 읽는다
@export_dir var request_dir := "res://requests"
## 필터 칩 안 글자 양옆 여백 (px, Figma 10)
@export var chip_padding := 10.0

## 게시판의 의뢰 전부 (기본 정렬 순서, 수락 표시와 무관)
var requests: Array[RequestData] = []
## 지금 종류 탭
var filter := RequestData.Filter.ALL
## 지금 수락 보기 (모두 / 수락함 / 미수락)
var view := RequestData.Show.ALL
## 지금 정렬
var sort := RequestData.Sort.DEFAULT
## 수락 상태를 가진 노드 (기본 = 자동 로드 StageRun. 테스트는 stage_run.gd 를 new() 해서 넣는다)
var run: Node = null
## 지금 고른 의뢰 (없으면 null)
var selected: RequestData = null

var _cards: Array[RequestCard] = []  # 지금 목록에 보이는 카드 (필터 적용 후, 화면 순서)
var _objective_rows: Array[Control] = []  # 템플릿에서 복제한 목표 줄


func _ready() -> void:
	# 1. 종류 탭 클릭 연결 (탭 = NinePatchRect, 순서 = Filter 값)
	var chips := _chips()
	for i in chips.size():
		chips[i].gui_input.connect(_on_chip_input.bind(i))
	# 2. 수락 보기 버튼 (순서 = Show 값), 정렬 버튼
	var shows := _show_buttons()
	for i in shows.size():
		shows[i].pressed.connect(set_view.bind(i))
	%SortButton.pressed.connect(func(): set_sort((sort + 1) % RequestData.Sort.size()))
	# 3. 오른쪽 버튼
	%AcceptButton.pressed.connect(accept)
	%MapButton.pressed.connect(func(): if selected: map_requested.emit(selected))
	%ObjectiveTemplate.visible = false
	# 4. 수락 상태 (자동 로드 StageRun)
	if run == null:
		set_run(get_node_or_null("/root/StageRun"))
	# 5. 데이터 읽기
	set_requests(RequestData.load_all(request_dir))


## 수락 상태를 가진 노드를 바꾼다 (테스트용). 수락이 바뀌면 목록을 다시 그린다
func set_run(node: Node) -> void:
	if run and run.accepted_changed.is_connected(_rebuild):
		run.accepted_changed.disconnect(_rebuild)
	run = node
	if run:
		run.accepted_changed.connect(_rebuild)
	if is_node_ready():
		_rebuild()


## 지금 수락해 둔 의뢰 번호들
func accepted_codes() -> PackedStringArray:
	return run.accepted_codes if run else PackedStringArray()


## 이 의뢰를 수락해 두었는지
func is_accepted(r: RequestData) -> bool:
	return r != null and r.code in accepted_codes()


func _unhandled_input(event: InputEvent) -> void:
	# 패널이 닫혀 있으면(안 보이면) 키를 받지 않는다
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_up") or _is_key(event, KEY_W):
		move_selection(-1)
	elif event.is_action_pressed("ui_down") or _is_key(event, KEY_S):
		move_selection(1)
	elif event.is_action_pressed("ui_accept") or _is_key(event, KEY_E):
		accept()
	else:
		return
	get_viewport().set_input_as_handled()


## 의뢰 목록을 바꾼다 (기본 정렬로 보관). 필터는 그대로, 선택은 첫 고를 수 있는 의뢰
func set_requests(list: Array[RequestData]) -> void:
	requests = RequestData.sort_for_board(list)
	selected = null
	_rebuild()


## 종류 탭을 바꾼다. 고른 의뢰가 걸러지면 첫 고를 수 있는 의뢰로
func set_filter(f: RequestData.Filter) -> void:
	filter = f
	_rebuild()


## 수락 보기를 바꾼다 (모두 / 수락함 / 미수락)
func set_view(s: RequestData.Show) -> void:
	view = s
	_rebuild()


## 정렬을 바꾼다. 수락한 의뢰는 어느 정렬이든 맨 앞
func set_sort(s: RequestData.Sort) -> void:
	sort = s
	_rebuild()


## 의뢰를 고른다 (잠긴 의뢰·목록에 없는 의뢰는 무시)
func select(r: RequestData) -> void:
	if r == null or not r.is_selectable() or not r in visible_requests():
		return
	selected = r
	_refresh_selection()


## 지금 탭·보기·정렬로 목록에 보이는 의뢰들 (화면 순서)
func visible_requests() -> Array[RequestData]:
	var codes := accepted_codes()
	return RequestData.filtered(RequestData.sort_for_board(requests, codes, sort), filter, view, codes)


## 선택을 dir(+1 아래, -1 위) 방향 다음 고를 수 있는 의뢰로. 끝에서는 멈춘다
func move_selection(dir: int) -> void:
	var list := visible_requests()
	var i := list.find(selected)
	while true:
		i += dir
		if i < 0 or i >= list.size():
			return
		if list[i].is_selectable():
			select(list[i])
			return


## 고른 의뢰의 수락 표시를 켜고 끈다 (없으면 아무 일 없음). 목록은 accepted_changed 로 다시 그려진다
func accept() -> void:
	if selected and run:
		run.toggle_accepted(selected)


## 필터에 맞게 카드를 다시 만들고 선택·칩·자세히를 맞춘다
func _rebuild() -> void:
	# 1. 기존 카드 지우기 (틀 씬에서 복제한 것들).
	#    목록에서 바로 빼야 새 카드가 지워질 카드 뒤에 붙지 않는다 (수락하면 목록이 맨 아래로 구르던 원인)
	for c in _cards:
		%CardList.remove_child(c)
		c.queue_free()
	_cards.clear()
	# 2. 보이는 의뢰마다 카드 하나
	var list := visible_requests()
	for r in list:
		var card: RequestCard = CARD_SCENE.instantiate()
		%CardList.add_child(card)
		card.set_request(r)
		card.set_accepted(is_accepted(r))
		card.pressed.connect(select.bind(r))
		_cards.append(card)
	# 3. 고른 의뢰가 목록에 없으면 첫 고를 수 있는 의뢰로
	if selected == null or not selected in list:
		selected = null
		for r in list:
			if r.is_selectable():
				selected = r
				break
	_refresh_chips()
	_refresh_toolbar()
	_refresh_selection()


## 카드 선택 모양 + 오른쪽 자세히를 지금 선택에 맞춘다. 고른 카드가 보이게 목록을 굴린다
func _refresh_selection() -> void:
	for c in _cards:
		c.set_selected(c.request == selected)
		if c.request == selected and is_inside_tree():
			# 지연 호출: 카드 목록 정렬(이것도 지연 호출, 먼저 줄 섬)이 끝난 뒤 새 자리로 굴린다
			_scroll_to.call_deferred(c)
	_refresh_detail()


## 카드 c 가 보이게 목록을 굴린다. 그사이 목록을 또 다시 만들어 c 가 빠졌으면 아무것도 안 한다
## (c 는 타입 없이 받는다: 이미 지워진 카드가 넘어오면 타입 변환에서 오류가 나므로)
func _scroll_to(c) -> void:
	if not is_instance_valid(c) or not %CardScroll.is_ancestor_of(c):
		return
	# 맨 앞 카드면 목록 맨 위(위 여백까지)로, 아니면 그 카드가 보일 만큼만
	if not _cards.is_empty() and c == _cards[0]:
		%CardScroll.scroll_vertical = 0
	else:
		%CardScroll.ensure_control_visible(c)


## 수락 보기 버튼 글·눌림, 정렬 버튼 글
func _refresh_toolbar() -> void:
	var codes := accepted_codes()
	var on := 0
	for r in requests:
		if r.code in codes:
			on += 1
	var texts := [tr("UI_BOARD_SHOW_ALL") % requests.size(), tr("UI_BOARD_SHOW_ACCEPTED") % on, tr("UI_BOARD_SHOW_OPEN") % (requests.size() - on)]
	var shows := _show_buttons()
	for i in shows.size():
		shows[i].text = texts[i]
		shows[i].set_pressed_no_signal(i == view)
	%SortButton.text = tr("UI_BOARD_SORT").format({"sort": tr(RequestData.SORT_KEYS[sort])})


## 필터 칩 글·그림 (v7: 고른 칩 = 밀랍 빨강 꼬리표 + 양피지색 글, 나머지 = 종이 꼬리표 + 잉크 글)
func _refresh_chips() -> void:
	var chips := _chips()
	var texts := [tr("UI_BOARD_FILTER_ALL") % requests.size(), tr("UI_REQ_KIND_MAIN"), tr("UI_REQ_KIND_SIDE"), tr("UI_REQ_KIND_REPEAT")]
	var idle_tex: Array[Texture2D] = [CHIP_MAIN, CHIP_MAIN, CHIP_MAIN, CHIP_REPEAT]
	var idle_color: Array[Color] = [UiPaletteV7.SEPIA, UiPaletteV7.SEPIA, UiPaletteV7.SEPIA, UiPaletteV7.TEAL]
	for i in chips.size():
		var on := i == filter
		var label: Label = chips[i].get_child(0)
		label.text = texts[i]
		label.add_theme_color_override("font_color", UiPaletteV7.PARCHMENT if on else idle_color[i])
		chips[i].texture = CHIP_FILLED if on else idle_tex[i]
		chips[i].custom_minimum_size.x = label.get_minimum_size().x + chip_padding * 2


## 오른쪽 자세히 보기를 고른 의뢰로 채운다. 고른 의뢰가 없으면 숨긴다
func _refresh_detail() -> void:
	%Detail.visible = selected != null
	if selected == null:
		return
	var r := selected
	# 1. 의뢰인
	%Portrait.texture = r.portrait
	%PortraitHint.visible = r.portrait == null
	%ClientKo.text = r.loc_client()
	# 작은 글: 한국어 이름 밑에 영문 이름 (지금 언어와 같은 글이면 중복이라 비움 — 언어별 화면은 Task 6~8)
	%ClientEn.text = r.client_loc.get("en", "") if r.client_loc.get("en", "") != r.loc_client() else ""
	# 2. 장 줄 · 제목 · 인용 · 정보
	%ChapterLine.text = r.chapter_line()
	%DetailTitle.text = r.loc_title()
	%Quote.text = r.loc_quote()
	%Rank.text = r.loc_rank()
	%Region.text = r.loc_region()
	%Enemies.text = r.loc_enemies()
	# 긴 글은 말줄임(...)으로 잘리므로 마우스를 올리면 전체 글이 툴팁으로 (영어 넘침 대비)
	for label: Label in [%Rank, %Region, %Enemies]:
		label.tooltip_text = label.text
	# 나올 수 있는 날씨: "맑음 · 비 · 안개". 마우스를 올리면 효과까지. 날씨가 없는 의뢰면 줄째로 숨긴다
	var names := PackedStringArray()
	var lines := PackedStringArray()
	for w in r.weathers:
		names.append(w.loc_name())
		lines.append(w.line())
	%Weather.text = " · ".join(names)
	%Weather.tooltip_text = "\n".join(lines)
	for node: CanvasItem in [%WeatherKey, %Weather, %WeatherLine]:
		node.visible = not names.is_empty()
	# 3. 목표 줄: 템플릿을 복제해 목표 수만큼 (체크는 아직 없음 — 모두 빈 칸)
	for row in _objective_rows:
		row.queue_free()
	_objective_rows.clear()
	for text in r.loc_objectives():
		var row: Control = %ObjectiveTemplate.duplicate()
		row.visible = true
		%ObjectiveList.add_child(row)
		row.get_node("Text").text = text
		_objective_rows.append(row)
	# 4. 보상 글, 긴급 도장
	%RewardText.text = r.loc_reward_text()
	%RewardText.tooltip_text = %RewardText.text
	%Stamp.visible = r.urgent
	# 5. 수락 버튼 글: 수락했으면 "수락 취소"
	%AcceptButton.get_node("Label").text = tr("UI_BOARD_UNACCEPT") if is_accepted(r) else tr("UI_BOARD_ACCEPT")


## 수락 보기 버튼 3개 (Show 순서)
func _show_buttons() -> Array[Button]:
	var out: Array[Button] = []
	for c in %ShowButtons.get_children():
		if c is Button:
			out.append(c)
	return out


## 종류 탭 4개 (Filter 순서)
func _chips() -> Array[NinePatchRect]:
	var out: Array[NinePatchRect] = []
	for c in %Filters.get_children():
		if c is NinePatchRect:
			out.append(c)
	return out


## 칩 클릭 → 그 필터로
func _on_chip_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		set_filter(index as RequestData.Filter)


## event 가 keycode 키를 누른 순간인지 (W/S/E — ui_* 액션에 없는 키)
func _is_key(event: InputEvent, keycode: Key) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.keycode == keycode
