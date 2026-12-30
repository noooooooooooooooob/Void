class_name Roster
extends OfficePanel
## 사무소 03 사원 명부: 나무 보드에 꽂힌 사진 벽과, 고른 사람의 종이 (2026-12-30).
## 씬: `Scenes/ui/office_screen/roster.tscn` (보드 틀 office_panel.tscn 을 상속한다)
##
## - 나오는 사람은 `entities/roster.tres` (RosterData). 급이 높은 사람부터 다섯 장씩 꽂힌다
## - 이름판 옆의 탭 = 급마다 거르기, 숫자는 그 급의 사람 수
## - 씬에 놓인 사진의 자리·종이·핀을 그대로 쓰고, 사람이 더 많으면 같은 모양을 아래로 되풀이한다 (굴림 막대)
## - "덱 보기"는 늘 같은 자리. 누르면 이 보드 위에 그 사람의 덱(DeckView)이 펼쳐진다
## - 조작: 사진 클릭, 화살표·WASD 로 옮기기, Enter·Space·E 로 덱 보기, ESC 로 덱을 덮는다

## 한 줄에 꽂히는 사진 수
const COLUMNS := 5
## 씬에 놓인 것보다 더 필요할 때 만드는 사진
const PHOTO := preload("res://Scenes/ui/office_screen/roster_photo.tscn")
## 거르지 않음 (filter)
const EVERYONE := -1

## 명부에 나오는 사람들
@export var roster: RosterData
## 사진 한 줄의 높이 (px). 씬에 놓인 줄 아래로 이만큼씩 되풀이한다
@export var row_height := 234.0
## 패시브 설명 쪽지와 패시브 사이의 거리 (px)
@export var tip_gap := 9.0

## 명부의 사람 전부 (급이 높은 순서)
var people: Array[UnitData] = []
## 지금 고른 사람 (아무도 없으면 null)
var selected: UnitData = null
## 지금 거르는 급 (UnitGrade.Rank, EVERYONE = 모두)
var filter := EVERYONE
## 지금 꽂혀 있는 사진 (왼쪽 위부터)
var photos: Array[RosterPhoto] = []

var _pool: Array[RosterPhoto] = []  # 만들어 둔 사진 전부. 앞의 _placed 장은 씬에 놓인 것
var _placed := 0
var _wall_height := 0.0             # 씬에 놓인 사진이 다 들어가는 벽의 높이
var _cards: Array[CardData] = []    # 모든 카드 (다음 급에 열릴 카드, 덱 보기)


func _ready() -> void:
	super()
	_cards = CardPool.load_all()
	# 1. 씬에 놓인 사진
	for photo: RosterPhoto in %Photos.get_children():
		_take(photo)
	_placed = _pool.size()
	_wall_height = %Photos.custom_minimum_size.y
	# 2. 탭과 버튼, 종이, 덱
	%Tabs.picked.connect(func(index): set_filter(EVERYONE if index == 0 else UnitGrade.Rank.size() - index))
	%DeckButton.pressed.connect(open_deck)
	%Person.passive_hovered.connect(_show_tip)
	%Person.passive_unhovered.connect(%Tip.hide)
	%DeckView.close_requested.connect(close_deck)
	%DeckView.close()
	%Tip.hide()
	# 3. 사람들
	var nobody: Array[UnitData] = []
	set_people(roster.units if roster else nobody)


## 보드를 보인다. 늘 사진 벽부터
func open() -> void:
	super()
	close_deck()
	_reveal.call_deferred()


## 보드를 숨긴다. 펼쳐 둔 덱도 덮는다
func close() -> void:
	super()
	close_deck()


## 명부의 사람을 바꾼다. 급은 거르지 않고, 첫 사람을 고른다
func set_people(list: Array[UnitData]) -> void:
	people = RosterData.sorted_by_grade(list)
	selected = null
	filter = EVERYONE
	_arrange()


## 한 급만 본다 (UnitGrade.Rank, EVERYONE = 모두). 고른 사람이 걸러지면 그 급의 첫 사람을 고른다
func set_filter(rank: int) -> void:
	filter = rank
	_arrange()


## 사람을 고른다 (꽂혀 있지 않은 사람은 무시). 종이가 새로 놓인다
func select(who: UnitData) -> void:
	if who == selected or _shown().find(who) < 0:
		return
	selected = who
	_refresh_marks()
	_reveal()
	%Motion.stop()
	%Motion.play(&"drop")


## 고른 사람의 덱을 펼친다
func open_deck() -> void:
	if selected:
		%Tip.hide()
		%DeckView.show_deck(selected, _cards)
		%DeckView.open()


## 덱을 덮고 사진 벽으로 돌아간다
func close_deck() -> void:
	%DeckView.close()


func _unhandled_input(event: InputEvent) -> void:
	# 보드가 닫혀 있으면 글쇠를 받지 않는다
	if not is_visible_in_tree():
		return
	# 덱이 펼쳐져 있으면 ESC 는 덱만 덮는다. 나머지 글쇠는 덱이 쓴다
	if %DeckView.visible:
		if not event.is_action_pressed("ui_cancel"):
			return
		close_deck()
	else:
		var way := direction_of(event)
		if way != Vector2i.ZERO:
			_move_selection(way.x + way.y * COLUMNS)
		elif confirms(event):
			open_deck()
		else:
			return
	get_viewport().set_input_as_handled()


# --- 사진 ---

# 지금 거르는 급의 사람들
func _shown() -> Array[UnitData]:
	return people if filter == EVERYONE else people.filter(func(u): return u.grade == filter)


# 사진을 다시 꽂는다
func _arrange() -> void:
	var list := _shown()
	# 1. 모자라면 씬에 놓인 사진의 모양을 그 아래로 되풀이한다
	while _pool.size() < list.size():
		_take(_copy_below(_pool[_pool.size() - _placed]))
	# 2. 사람을 적는다
	photos = _pool.slice(0, list.size())
	for i in _pool.size():
		_pool[i].visible = i < list.size()
		if i < list.size():
			_pool[i].unit = list[i]
	# 3. 벽의 높이, 아무도 없을 때의 글, 탭의 사람 수
	var more_rows := ceili(maxf(list.size() - _placed, 0) / COLUMNS)
	%Photos.custom_minimum_size.y = _wall_height + more_rows * row_height
	%EmptyHint.visible = list.is_empty()
	_refresh_tabs()
	# 4. 고른 사람이 빠졌으면 첫 사람을 고른다. 아무도 없는 급이면 보던 사람을 그대로 둔다
	if not list.is_empty() and not list.has(selected):
		selected = list[0]
	_refresh_marks()
	_reveal.call_deferred()  # 벽의 높이가 정해진 다음에


# 사진을 묶음에 넣고 누르면 그 사람을 고르게 한다
func _take(photo: RosterPhoto) -> void:
	_pool.append(photo)
	photo.pressed.connect(func(): select(photo.unit))


# like 와 같은 모양의 사진을 씬에 놓인 줄 수만큼 아래에 꽂는다
func _copy_below(like: RosterPhoto) -> RosterPhoto:
	var photo: RosterPhoto = PHOTO.instantiate()
	photo.paper = like.paper
	photo.pin = like.pin
	photo.nudge = like.nudge
	%Photos.add_child(photo)
	photo.position = like.position + Vector2(0, row_height * _placed / COLUMNS)
	return photo


# 선택을 step 장만큼 옮긴다 (±1 옆, ±5 위아래). 그 자리에 사진이 없으면 그대로
func _move_selection(step: int) -> void:
	var list := _shown()
	var at := list.find(selected) + step
	if at >= 0 and at < list.size():
		select(list[at])


# 고른 사진이 보이게 벽을 굴린다
func _reveal() -> void:
	var at := _shown().find(selected)
	if at < 0:
		return
	var wall: ScrollContainer = %Wall
	var top := photos[at].position.y - 27.0
	var bottom := top + maxf(photos[at].size.y + 36.0, row_height)
	wall.scroll_vertical = int(clampf(wall.scroll_vertical, bottom - wall.size.y, top))


# 탭: 모두, 그리고 높은 급부터 급마다 사람 수
func _refresh_tabs() -> void:
	%Tabs.selected = 0 if filter == EVERYONE else UnitGrade.Rank.size() - filter
	for i in %Tabs.get_child_count():
		var rank := UnitGrade.Rank.size() - i
		var name_text := tr("UI_BOARD_FILTER_ALL") if i == 0 else UnitGrade.loc_name(rank)
		var count := people.size() if i == 0 else people.filter(func(u): return u.grade == rank).size()
		%Tabs.get_child(i).text = tr("UI_BOARD_TAB").format({"name": name_text, "count": count})


# 고른 사진의 표시와 오른쪽 종이를 지금 값으로
func _refresh_marks() -> void:
	for photo in photos:
		photo.selected = photo.unit == selected
	%Tip.hide()
	%Person.visible = selected != null
	%DeckButton.visible = selected != null
	if selected:
		%Person.show_person(selected, _cards)


# --- 설명 쪽지 ---

# 패시브 설명을 그 위쪽 가운데에 띄운다
func _show_tip(tag: PassiveTag) -> void:
	%Tip.show_status(tag.status, 0)
	%Tip.reset_size()
	var spot := tag.get_global_rect()
	%Tip.place(Vector2(spot.get_center().x - %Tip.size.x / 2.0, spot.position.y - tip_gap - %Tip.size.y) - global_position)
