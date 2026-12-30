class_name VoidMap
extends OfficePanel
## 사무소 02 공허 지도: 나무 보드에 꽂힌 지도 한 장과, 고른 장소의 쪽지 (2026-12-30).
## 씬: `Scenes/ui/office_screen/void_map.tscn` (보드 틀 office_panel.tscn 을 상속한다)
##
## - 이름판 옆: 근교 / 데카폴리스 시내 탭 (수락한 의뢰 수까지). 두 지도는 축척이 다르다
## - 지도: 의뢰마다 장소 하나 (MapPlace, 자리 = RequestData.map_position). 수락한 곳은 등불, 정화한 곳은 색이 돌아오고,
##   잠겼거나 아직 수락하지 않은 곳은 먹에 잠겨 있다. 누르면 까닭을 알려 준다
## - 오른쪽 쪽지: 장소 이름·의뢰 제목·사진·난이도·날씨·보상·같이 갈 사람. 붉은 실이 그 장소까지 이어진다
## - "공허로 들어간다" → StageRun.start_request. 수락한 의뢰가 없으면 "의뢰 게시판으로"
## - 조작: 장소 클릭, 화살표·WASD 로 수락한 의뢰를 차례로 (다른 지도의 의뢰면 지도도 바뀐다), Enter·Space·E 로 들어간다
## - 게시판에서 수락하면 바로 등불이 켜진다 (StageRun.accepted_changed)

## "의뢰 게시판으로". OfficeScreen 이 게시판 보드를 연다
signal board_requested

const PLACE := preload("res://Scenes/ui/office_screen/map_place.tscn")
## 지도 셰이더(map_sheet.gdshader)가 받는 장소 수
const MOST_SPOTS := 24
## RequestData.map_position 의 (0,0)~(1,1) 이 가리키는 곳: 지도 그림 파일 안의 네모 (도트)
const CHART := Rect2(140, 0, 360, 360)

## 의뢰 데이터(.tres) 폴더 (의뢰 게시판과 같은 폴더)
@export_dir var request_dir := "res://requests"
@export_group("지도")  # i18n-ignore (인스펙터 묶음 이름)
## 보드에 꽂는 지도 그림. region 을 옮기면 보이는 곳이 바뀌고 장소도 같이 움직인다
@export var outskirts_map: AtlasTexture
@export var city_map: AtlasTexture
## 장소마다 먹이 번지는 반지름 (px): 수락함 / 아직 수락 안 함 / 잠김. 마지막은 정화한 곳에 색이 돌아오는 반지름
@export var accepted_ink := 75.0
@export var unknown_ink := 99.0
@export var locked_ink := 120.0
@export var cleansed_color := 150.0
## 가까이 있는 장소의 이름이 겹치지 않게 띄우는 거리 (px)
@export var place_gap := 9.0
## 붉은 실이 묶이는 곳: 장소에서 이만큼 떨어진 자리 (등불의 고리)
@export var thread_hook := Vector2(0, -24)

## 지금 보이는 지도: 켬 = 근교, 끔 = 시내
var outskirts := false
## 지금 지도에서 갈 수 있는 의뢰 (수락한 것)
var pins: Array[RequestData] = []
## 지금 지도에 놓인 장소들
var places: Array[MapPlace] = []
## 지금 고른 의뢰 (이 지도에 갈 곳이 없으면 null)
var selected: RequestData = null
## 수락·끝냄 기록을 가진 노드 (기본 = 자동 로드 StageRun. 테스트는 stage_run.gd 를 new() 해서 넣는다)
var run: Node = null

var _all: Array[RequestData] = []       # 지도에 놓을 수 있는 의뢰 전부
var _accepted: Array[RequestData] = []  # 수락한 의뢰 (두 지도 모두, 게시판 순서)


func _ready() -> void:
	super()
	_clear_places()  # 씬에 놓아 둔 보기
	%Tabs.picked.connect(func(index: int): show_area(index == 0))
	%EnterButton.pressed.connect(enter)
	%BoardButton.pressed.connect(board_requested.emit)
	if run == null:
		set_run(get_node_or_null("/root/StageRun"))
	var list := RequestData.load_all(request_dir)
	if run == StageRun:
		list.append(StageRun.first_request())
	set_requests(list)


func _unhandled_input(event: InputEvent) -> void:
	# 보드가 닫혀 있으면 글쇠를 받지 않는다
	if not is_visible_in_tree():
		return
	var way := direction_of(event)
	if way != Vector2i.ZERO:
		move_selection(way.x + way.y)
	elif confirms(event):
		# 들어가면 장면이 바뀌므로 처리 표시를 먼저
		get_viewport().set_input_as_handled()
		_confirm()
		return
	else:
		return
	get_viewport().set_input_as_handled()


## 수락 기록을 가진 노드를 바꾼다 (테스트용). 수락이 바뀌면 지도를 다시 그린다
func set_run(node: Node) -> void:
	if run and run.accepted_changed.is_connected(refresh):
		run.accepted_changed.disconnect(refresh)
	run = node
	if run:
		run.accepted_changed.connect(refresh)
	if is_node_ready():
		refresh()


## 의뢰 목록을 바꾼다
func set_requests(list: Array[RequestData]) -> void:
	_all = list.duplicate()
	refresh()


## 보드를 보인다. 그동안 정화한 곳이 있으면 색이 돌아와 있다
func open() -> void:
	super()
	refresh()


## 수락·끝냄 기록에 맞춰 지도를 다시 그린다. 다른 지도의 의뢰를 막 수락했으면 그 지도로 넘어간다
func refresh() -> void:
	var codes: PackedStringArray = run.accepted_codes if run else PackedStringArray()
	var before := _accepted
	_accepted = RequestData.filtered(RequestData.sort_for_board(_all, codes), RequestData.Filter.ALL, RequestData.Show.ACCEPTED, codes)
	for r in _accepted:
		if not before.has(r) and (selected == null or r.outskirts != outskirts):
			selected = r
			break
	if not _accepted.has(selected):
		selected = null if _accepted.is_empty() else _accepted[0]
	show_area(selected.outskirts if selected else outskirts)


## 근교(true) / 시내(false) 지도로 바꾼다. 그 지도에 갈 곳이 없으면 고른 의뢰도 없다
func show_area(outside: bool) -> void:
	outskirts = outside
	pins.assign(_accepted.filter(func(r: RequestData) -> bool: return r.outskirts == outside))
	if not pins.has(selected):
		selected = null if pins.is_empty() else pins[0]
	%MapPaper.texture = outskirts_map if outside else city_map
	_refresh_tabs()
	_place_all()
	_refresh_selection()


## 의뢰를 고른다 (이 지도에서 갈 수 있는 의뢰만). 쪽지가 새로 꽂힌다
func select(r: RequestData) -> void:
	if r == selected or not pins.has(r):
		return
	selected = r
	_refresh_selection()
	%Motion.stop()
	%Motion.play(&"drop")


## 의뢰 게시판 "지도에서 보기": 수락한 의뢰면 그 지도로 넘어가서 고른다
func focus(r: RequestData) -> void:
	if not _accepted.has(r):
		return
	if r.outskirts != outskirts:
		show_area(r.outskirts)
	select(r)


## 수락한 의뢰를 way(+1 다음, -1 앞)만큼 돌아가며 고른다. 두 지도를 이어서 돈다
func move_selection(way: int) -> void:
	if _accepted.is_empty():
		return
	focus(_accepted[posmod(_accepted.find(selected) + way, _accepted.size())] if selected else _accepted[0])


## 고른 의뢰로 공허에 들어간다. 고른 것이 없으면 아무 일 없음
func enter() -> void:
	if selected and run:
		run.start_request(selected)


# 글쇠: 갈 곳이 있으면 들어가고, 없으면 게시판으로
func _confirm() -> void:
	if selected:
		enter()
	else:
		board_requested.emit()


# --- 지도 ---

# 탭의 이름과 수락한 의뢰 수
func _refresh_tabs() -> void:
	%Tabs.selected = 0 if outskirts else 1
	var here := pins.size()
	var there := _accepted.size() - here
	for q: Array in [[0, "UI_MAP_OUTSKIRTS", here if outskirts else there], [1, "UI_MAP_CITY", there if outskirts else here]]:
		%Tabs.get_child(q[0]).text = tr("UI_BOARD_TAB").format({"name": tr(q[1]), "count": q[2]})


# 이 지도의 의뢰마다 장소를 놓고 먹을 번지게 한다
func _place_all() -> void:
	_clear_places()
	var area := Rect2(Vector2.ZERO, %MapArea.size)
	for r in _all:
		if r.outskirts != outskirts or not _is_known(r):
			continue
		var place: MapPlace = PLACE.instantiate()
		%Places.add_child(place)
		place.show_request(r, _state_of(r), false)
		place.pressed.connect(_press.bind(place))
		place.bounds = area
		place.point = _point_of(r)
		_make_room(place, area)
		places.append(place)
	_refresh_ink()


func _clear_places() -> void:
	places.clear()
	for old in %Places.get_children():
		%Places.remove_child(old)
		old.queue_free()


# 게시판에 걸리지 않는 첫 원정은 수락했거나 끝낸 뒤에만 지도에 나온다
func _is_known(r: RequestData) -> bool:
	return r.code != FirstFloor.CODE or _accepted.has(r) or (run != null and run.has_finished(r))


func _state_of(r: RequestData) -> MapPlace.State:
	if _accepted.has(r):
		return MapPlace.State.ACCEPTED
	if run and run.has_finished(r):
		return MapPlace.State.CLEANSED
	return MapPlace.State.LOCKED if r.locked else MapPlace.State.UNKNOWN


# 의뢰의 장소가 지도 종이의 어디인지 (px)
func _point_of(r: RequestData) -> Vector2:
	var shown: Rect2 = (%MapPaper.texture as AtlasTexture).region
	var at := CHART.position + r.map_position.clamp(Vector2.ZERO, Vector2.ONE) * CHART.size
	return (at - shown.position).round() * UiInk.DOT


# 먼저 놓인 장소와 이름이 겹치면 그 아래로 내린다. 지도 밖으로 나가게 되면 위로 올린다
func _make_room(place: MapPlace, area: Rect2) -> void:
	var up := false
	for i in places.size() * 2:
		var mine := place.marks_rect()
		var other := Rect2()
		for p in places:
			if p.marks_rect().grow(place_gap / 2.0).intersects(mine):
				other = p.marks_rect()
				break
		if not other.has_area():
			return
		if not up and other.end.y + place_gap + mine.size.y > area.end.y:
			up = true
		place.position.y += other.position.y - place_gap - mine.end.y if up else other.end.y + place_gap - mine.position.y


# 장소마다 번질 먹과 돌아올 색을 지도 셰이더에 넣는다
func _refresh_ink() -> void:
	var spots := PackedVector4Array()
	spots.resize(MOST_SPOTS)
	for i in mini(places.size(), MOST_SPOTS):
		var place := places[i]
		var radius := accepted_ink
		match place.state:
			MapPlace.State.UNKNOWN:
				radius = unknown_ink
			MapPlace.State.LOCKED:
				radius = locked_ink
			MapPlace.State.CLEANSED:
				radius = cleansed_color
		spots[i] = Vector4(place.point.x, place.point.y, radius, 2.0 if place.state == MapPlace.State.CLEANSED else 1.0)
	(%MapPaper.material as ShaderMaterial).set_shader_parameter("spots", spots)


# 장소를 눌렀다: 갈 수 있으면 고르고, 못 가면 까닭을 알려 준다
func _press(place: MapPlace) -> void:
	match place.state:
		MapPlace.State.ACCEPTED:
			select(place.request)
		MapPlace.State.LOCKED:
			%Toast.say(place.request.loc_unlock_hint())
		MapPlace.State.UNKNOWN:
			%Toast.say(tr("UI_MAP_ACCEPT_FIRST"))


# --- 장소 쪽지 ---

# 고른 장소의 등불·붉은 실·쪽지·버튼을 지금 선택에 맞춘다
func _refresh_selection() -> void:
	%Thread.visible = selected != null
	for place in places:
		place.selected = place.request == selected
		if place.selected:
			%Thread.to = %MapArea.position + place.point + thread_hook
	%Place.visible = selected != null
	%EnterButton.visible = selected != null
	%Nothing.visible = selected == null
	%NothingHint.text = "UI_MAP_NOTHING_HINT" if _accepted.is_empty() else "UI_MAP_NO_LOCAL_HINT"
	%BoardButton.visible = selected == null
	if selected:
		_write_sheet(selected)


func _write_sheet(r: RequestData) -> void:
	%PlaceName.text = r.loc_place()
	%RequestTitle.text = r.loc_title()
	%Photo.picture = r.photo
	%Photo.tooltip_text = r.loc_enemies()
	%Difficulty.value = r.difficulty
	%Difficulty.tooltip_text = "" if r.loc_rank() == "" else "%s: %s" % [tr("UI_BOARD_RANK"), r.loc_rank()]
	%Weather.show_weathers(r.weathers)
	%Reward.text = r.reward_markup()
	# 같이 갈 사람의 얼굴. 씬에 놓인 칸보다 많으면 같은 칸을 더한다
	var crew: Array[UnitData] = run.crew_of(r) if run else []
	while %Faces.get_child_count() < crew.size():
		%Faces.add_child(%Faces.get_child(0).duplicate())
	for i in %Faces.get_child_count():
		var face: UnitPortrait = %Faces.get_child(i)
		face.visible = i < crew.size()
		if face.visible:
			face.set_unit(crew[i], true)
			face.tooltip_text = crew[i].loc_name()
