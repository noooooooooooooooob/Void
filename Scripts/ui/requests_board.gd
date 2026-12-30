class_name RequestsBoard
extends OfficePanel
## 사무소 01 의뢰 게시판: 나무 보드에 핀으로 꽂힌 쪽지들과, 고른 의뢰를 크게 펼친 의뢰서 (2026-12-30).
## 씬: `Scenes/ui/office_screen/requests_board.tscn` (보드 틀 office_panel.tscn 을 상속한다)
##
## - 이름판 옆: 종류 탭(전체·본편·사이드·반복, 장수까지) + 수락 보기 꼬리표 + 정렬 꼬리표 (누를 때마다 다음 것)
## - 왼쪽: 의뢰마다 쪽지 한 장. 씬에 놓인 아홉 장의 자리·종이·핀을 그대로 쓰고, 의뢰가 더 많으면 같은 모양을 아래로 되풀이한다 (굴림 막대)
## - 오른쪽: 의뢰서. 남는 높이는 모두 사진이 쓰므로 글이 길면 사진이 낮아진다. 권장 등급과 적 이름은 마우스를 올리면 뜬다
## - 조작: 쪽지 클릭, 화살표·WASD 로 옮기기(잠긴 쪽지는 건너뜀), Enter·Space·E 로 수락하고 한 번 더 누르면 지도로
## - 수락은 표시만 한다 (StageRun.accepted_codes). 의뢰 시작은 공허 지도에서 (2026-12-03 사용자 결정)
## - 수락한 의뢰가 맨 앞이지만, 누른 순간에는 자리를 바꾸지 않는다. 보드를 다시 열거나 탭·보기·정렬을 바꿀 때 옮긴다

## "지도에서 보기". OfficeScreen 이 공허 지도 보드를 열고 이 의뢰를 고른다
signal map_requested(request: RequestData)

## 한 줄에 꽂히는 쪽지 수
const COLUMNS := 3
## 씬에 놓인 것보다 더 필요할 때 만드는 쪽지 / 의뢰서의 목표 한 줄
const NOTE := preload("res://Scenes/ui/office_screen/request_card.tscn")
const GOAL := preload("res://Scenes/ui/office_screen/goal_row.tscn")
## 종류 탭 이름 (RequestData.Filter 순서) / 수락 보기 이름 (RequestData.Show 순서)
const TAB_KEYS := ["UI_BOARD_FILTER_ALL", "UI_REQ_KIND_MAIN", "UI_REQ_KIND_SIDE", "UI_REQ_KIND_REPEAT"]
const SHOW_KEYS := ["UI_BOARD_SHOW_ALL", "UI_BOARD_SHOW_ACCEPTED", "UI_BOARD_SHOW_OPEN"]
## 글쇠마다 옮기는 쪽지 수
const STEPS := {KEY_A: -1, KEY_D: 1, KEY_W: -COLUMNS, KEY_S: COLUMNS}
const STEP_ACTIONS := {&"ui_left": -1, &"ui_right": 1, &"ui_up": -COLUMNS, &"ui_down": COLUMNS}

## 의뢰 데이터(.tres) 폴더. 시작할 때 이 폴더의 의뢰를 모두 읽는다
@export_dir var request_dir := "res://requests"
## 쪽지 한 줄의 높이 (px). 넷째 줄부터 이만큼씩 아래에 꽂는다
@export var row_height := 309.0
## 의뢰서의 말 끝에 적는 의뢰인 이름의 색
@export var client_color := UiInk.PAPER_SOFT

## 게시판의 의뢰 전부 (기본 정렬 순서, 수락 표시와 무관)
var requests: Array[RequestData] = []
## 지금 종류 탭
var filter := RequestData.Filter.ALL
## 지금 수락 보기 (모두 / 수락함 / 미수락)
var view := RequestData.Show.ALL
## 지금 정렬
var sort := RequestData.Sort.DEFAULT
## 수락·끝냄 기록을 가진 노드 (기본 = 자동 로드 StageRun. 테스트는 stage_run.gd 를 new() 해서 넣는다)
var run: Node = null
## 지금 고른 의뢰 (없으면 null)
var selected: RequestData = null
## 지금 꽂혀 있는 쪽지 (왼쪽 위부터)
var notes: Array[RequestCard] = []

var _order: Array[RequestData] = []  # 꽂혀 있는 의뢰 (notes 와 같은 순서)
var _pool: Array[RequestCard] = []   # 만들어 둔 쪽지 전부. 앞의 _placed 장은 씬에 놓인 것
var _placed := 0
var _wall_height := 0.0              # 씬에 놓인 쪽지가 다 들어가는 벽의 높이


func _ready() -> void:
	super()
	# 1. 씬에 놓인 쪽지
	for note: RequestCard in %Notes.get_children():
		_take(note)
	_placed = _pool.size()
	_wall_height = %Wall.custom_minimum_size.y
	# 2. 탭과 꼬리표, 버튼
	%Tabs.picked.connect(set_filter)
	%ShowTag.pressed.connect(func(): set_view((view + 1) % SHOW_KEYS.size()))
	%SortTag.pressed.connect(func(): set_sort((sort + 1) % RequestData.SORT_KEYS.size()))
	%AcceptButton.pressed.connect(accept)
	%CancelTag.pressed.connect(cancel)
	%MapButton.pressed.connect(func(): map_requested.emit(selected))
	# 3. 수락 기록과 의뢰
	if run == null:
		set_run(get_node_or_null("/root/StageRun"))
	set_requests(RequestData.load_all(request_dir))


## 보드를 보인다. 수락한 의뢰를 맨 앞으로 다시 꽂는다
func open() -> void:
	super()
	_arrange()


## 수락 기록을 가진 노드를 바꾼다 (테스트용)
func set_run(node: Node) -> void:
	if run and run.accepted_changed.is_connected(_refresh_marks):
		run.accepted_changed.disconnect(_refresh_marks)
	run = node
	if run:
		run.accepted_changed.connect(_refresh_marks)
	if is_node_ready():
		_arrange()


## 이 의뢰를 수락해 두었는지
func is_accepted(r: RequestData) -> bool:
	return run != null and run.is_accepted(r)


## 의뢰 목록을 바꾼다. 탭·보기·정렬은 그대로, 선택은 첫 의뢰로
func set_requests(list: Array[RequestData]) -> void:
	requests = RequestData.sort_for_board(list)
	selected = null
	_arrange()


## 종류 탭을 바꾼다. 고른 의뢰가 걸러지면 첫 의뢰로
func set_filter(f: RequestData.Filter) -> void:
	filter = f
	_arrange()


## 수락 보기를 바꾼다 (모두 / 수락함 / 미수락)
func set_view(s: RequestData.Show) -> void:
	view = s
	_arrange()


## 정렬을 바꾼다. 수락한 의뢰는 어느 정렬이든 맨 앞
func set_sort(s: RequestData.Sort) -> void:
	sort = s
	_arrange()


## 지금 꽂혀 있는 의뢰들 (왼쪽 위부터)
func visible_requests() -> Array[RequestData]:
	return _order


## 의뢰를 고른다 (잠긴 의뢰·꽂혀 있지 않은 의뢰는 무시). 의뢰서가 새로 놓인다
func select(r: RequestData) -> void:
	if r == null or r == selected or not r.is_selectable() or not _order.has(r):
		return
	selected = r
	_refresh_marks()
	_reveal()
	_play(&"drop")


## 선택을 step 장만큼 옮긴다 (±1 옆, ±3 위아래). 잠긴 쪽지는 건너뛰고 끝에서는 그대로
func move_selection(step: int) -> void:
	var at := _order.find(selected) + step
	while at >= 0 and at < _order.size():
		if _order[at].is_selectable():
			select(_order[at])
			return
		at += step


## 고른 의뢰를 수락한다 (의뢰서에 도장이 찍힌다). 이미 수락했으면 아무 일 없음
func accept() -> void:
	if selected == null or run == null or is_accepted(selected):
		return
	run.set_accepted(selected, true)
	_play(&"accept")


## 고른 의뢰의 수락을 취소한다
func cancel() -> void:
	if selected and run:
		run.set_accepted(selected, false)


func _unhandled_input(event: InputEvent) -> void:
	# 보드가 닫혀 있으면 글쇠를 받지 않는다
	if not is_visible_in_tree():
		return
	var step := _step_of(event)
	if step != 0:
		move_selection(step)
	elif event.is_action_pressed("ui_accept") or _is_key(event, KEY_E):
		if is_accepted(selected):
			map_requested.emit(selected)
		else:
			accept()
	else:
		return
	get_viewport().set_input_as_handled()


# --- 쪽지 ---

# 쪽지를 다시 꽂는다: 지금 탭·보기·정렬의 순서로, 수락한 의뢰가 맨 앞
func _arrange() -> void:
	var codes: PackedStringArray = run.accepted_codes if run else PackedStringArray()
	_order = RequestData.filtered(RequestData.sort_for_board(requests, codes, sort), filter, view, codes)
	# 1. 모자라면 씬에 놓인 쪽지의 모양을 그 아래로 되풀이한다
	while _pool.size() < _order.size():
		_take(_copy_below(_pool[_pool.size() - _placed]))
	# 2. 의뢰를 적는다
	notes = _pool.slice(0, _order.size())
	for i in _pool.size():
		_pool[i].visible = i < notes.size()
		if i < notes.size():
			_pool[i].set_request(_order[i])
	# 3. 벽의 높이와 빈자리의 종잇조각, 한 장도 없을 때의 글
	var more_rows := ceili(maxf(_order.size() - _placed, 0) / COLUMNS)
	%Wall.custom_minimum_size.y = _wall_height + more_rows * row_height
	%Scrap.visible = _order.size() < _placed
	%EmptyHint.visible = _order.is_empty()
	# 4. 고른 의뢰가 빠졌으면 첫 의뢰를 고른다
	if selected == null or not _order.has(selected):
		selected = null
		for r in _order:
			if r.is_selectable():
				selected = r
				break
	_refresh_head()
	_refresh_marks()
	_reveal.call_deferred()  # 벽의 높이가 정해진 다음에


# 쪽지를 묶음에 넣고 누르면 그 의뢰를 고르게 한다
func _take(note: RequestCard) -> void:
	_pool.append(note)
	note.pressed.connect(func(): select(note.request))


# like 와 같은 모양의 쪽지를 씬에 놓인 줄 수만큼 아래에 꽂는다
func _copy_below(like: RequestCard) -> RequestCard:
	var note: RequestCard = NOTE.instantiate()
	note.paper = like.paper
	note.locked_paper = like.locked_paper
	note.pin = like.pin
	note.done_tint = like.done_tint
	%Notes.add_child(note)
	note.position = like.position + Vector2(0, row_height * _placed / COLUMNS)
	return note


# 고른 쪽지가 보이게 벽을 굴린다
func _reveal() -> void:
	var at := _order.find(selected)
	if at < 0:
		return
	var scroll: ScrollContainer = %CardScroll
	var top := notes[at].position.y - 30.0
	var bottom := notes[at].position.y + notes[at].size.y + 30.0
	scroll.scroll_vertical = int(clampf(scroll.scroll_vertical, bottom - scroll.size.y, top))


# 탭의 이름과 장수, 보기·정렬 꼬리표
func _refresh_head() -> void:
	%Tabs.selected = filter
	for i in TAB_KEYS.size():
		var count := RequestData.filtered(requests, i).size()
		%Tabs.get_child(i).text = tr("UI_BOARD_TAB").format({"name": tr(TAB_KEYS[i]), "count": count})
	%ShowTag.text = tr("UI_BOARD_SHOW").format({"show": tr(SHOW_KEYS[view])})
	%SortTag.text = tr("UI_BOARD_SORT").format({"sort": tr(RequestData.SORT_KEYS[sort])})


# 쪽지의 표시(고름·수락함·끝냄)와 의뢰서를 지금 값으로
func _refresh_marks() -> void:
	for i in notes.size():
		notes[i].show_marks(_order[i] == selected, is_accepted(_order[i]), _is_finished(_order[i]))
	_refresh_detail()


func _is_finished(r: RequestData) -> bool:
	return run != null and run.has_finished(r)


# --- 의뢰서 ---

# 의뢰서를 고른 의뢰로 채운다. 고른 의뢰가 없으면 치운다
func _refresh_detail() -> void:
	var r := selected
	var taken := is_accepted(r)
	var done := _is_finished(r) and not taken
	# 1. 나무 위의 버튼: 수락하기 전 / 수락한 뒤
	%Detail.visible = r != null
	%AcceptButton.visible = r != null and not taken
	%AcceptButton.text = "UI_BOARD_AGAIN" if done else "UI_BOARD_ACCEPT"
	%MapButton.visible = taken
	%CancelTag.visible = taken
	if r == null:
		return
	# 2. 사진·제목·종류·의뢰인의 말
	%DetailPin.texture = notes[_order.find(r)].pin
	%Photo.picture = r.photo
	%Photo.tooltip_text = r.loc_enemies()
	UiInk.put_even(%DetailTitle, r.loc_title())
	%KindLine.text = r.kind_line()
	%Number.text = r.code
	# "- 이름" 은 한 덩어리로 줄을 넘긴다 (\u2060 과 \u00a0 = 줄을 바꾸지 않는 이음과 빈칸)
	%Quote.text = "%s [color=#%s]-\u2060\u00a0%s[/color]" % [r.loc_quote(), client_color.to_html(false), r.loc_client().replace(" ", "\u00a0")]
	# 3. 난이도(올리면 권장 등급)·날씨·보상·목표
	%Difficulty.value = r.difficulty
	%Difficulty.tooltip_text = "" if r.loc_rank() == "" else "%s: %s" % [tr("UI_BOARD_RANK"), r.loc_rank()]
	%Weather.show_weathers(r.weathers)
	%Reward.text = r.reward_markup()
	_write_goals(r.loc_objectives(), done)
	# 4. 도장
	%AcceptStamp.visible = taken
	%DoneStamp.visible = done
	%UrgentStamp.visible = r.urgent and not taken and not done


# 목표 줄을 목표 수에 맞춘다. 끝낸 의뢰면 칸마다 체크
func _write_goals(goals: PackedStringArray, done: bool) -> void:
	while %Goals.get_child_count() < goals.size():
		%Goals.add_child(GOAL.instantiate())
	while %Goals.get_child_count() > goals.size():
		var extra: Node = %Goals.get_child(-1)
		%Goals.remove_child(extra)
		extra.queue_free()
	for i in goals.size():
		%Goals.get_child(i).get_node("Text").text = goals[i]
		%Goals.get_child(i).get_node("Box/Check").visible = done


# 의뢰서의 움직임: drop = 새로 놓임, accept = 도장이 쾅
func _play(motion: StringName) -> void:
	%Motion.stop()
	%Motion.play(motion)


# --- 글쇠 ---

# 글쇠가 옮기는 쪽지 수 (옮기는 글쇠가 아니면 0)
func _step_of(event: InputEvent) -> int:
	for action: StringName in STEP_ACTIONS:
		if event.is_action_pressed(action, true):
			return STEP_ACTIONS[action]
	return STEPS.get(event.keycode, 0) if event is InputEventKey and event.pressed else 0


# keycode 를 막 누른 순간인지
func _is_key(event: InputEvent, keycode: Key) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.keycode == keycode
