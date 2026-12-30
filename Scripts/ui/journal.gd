class_name Journal
extends OfficePanel
## 사무소 07 일지: 지나온 장면이 사진으로 남아 붉은 실로 이어진 보드 (2026-12-30).
## 씬: `Scenes/ui/office_screen/journal.tscn` (보드 틀 office_panel.tscn 을 상속한다)
##
## - 사진은 씬에 놓인 JournalPhoto. 컷신 칸이 빈 것은 아직 겪지 않은 장면 (저장이 없어 지금은 컷신이 있는 장면이 모두 열려 있다)
## - 옆으로 끌기·휠·양옆 버튼·아래 점으로 더 본다 (SwipeRow, PageStrip)
## - 마우스를 올리면 고르고, 누르면 그 장면만 다시 본다. 끌었다 놓은 것은 누른 것이 아니다
## - 글쇠: ←/→·A/D 로 고르기, Enter·Space·E 로 보기

## 장면을 골랐다 (재생할 컷신 씬 경로). 재생은 OfficeScreen 이 한다
signal story_picked(cutscene: String)

## 마지막에 다시 본 장면 (없으면 -1). 컷신을 보고 돌아오면 그 사진이 골라져 있다
static var last_watched := -1

## 양옆 버튼이 한 번에 넘기는 칸 수
@export var side_step := 2

## 고른 장면 (0 부터)
var selected := -1


func _ready() -> void:
	super()
	# 1. 사진
	for i in photos().size():
		photos()[i].mouse_entered.connect(_point.bind(i))
		photos()[i].pressed.connect(_play.bind(i))
	# 2. 줄과 점, 양옆 버튼
	%Row.count = photos().size()
	%Strip.count = photos().size()
	%Strip.known = photos().filter(func(p): return p.is_known()).size()
	%Strip.shown = %Row.shown
	%Row.page_changed.connect(_on_page_changed)
	%Strip.picked.connect(func(index): %Row.go(index - (%Row.shown - 1) / 2.0))
	%Left.pressed.connect(func(): %Row.turn(-side_step))
	%Right.pressed.connect(func(): %Row.turn(side_step))
	%Toast.hide()
	_on_page_changed(%Row.first)


## 보드를 보인다. 마지막에 본 장면, 없으면 가장 최근에 겪은 장면이 골라져 있다
func open() -> void:
	super()
	select(last_watched if last_watched >= 0 else maxi(%Strip.known - 1, 0))
	%Row.jump(%Row.target)


## 걸려 있는 장면들 (왼쪽부터)
func photos() -> Array[JournalPhoto]:
	var list: Array[JournalPhoto] = []
	list.assign(%Photos.get_children())
	return list


## index 번 장면을 고르고, 보이지 않으면 줄을 민다. 범위를 벗어나면 양 끝에서 멈춘다
func select(index: int) -> void:
	_mark(clampi(index, 0, photos().size() - 1))
	%Row.show_item(selected)


func _unhandled_input(event: InputEvent) -> void:
	# 보드가 닫혀 있으면 글쇠를 받지 않는다
	if not is_visible_in_tree():
		return
	var way := direction_of(event)
	if way.x != 0:
		select(selected + way.x)
	elif confirms(event):
		_watch(selected)
	else:
		return
	get_viewport().set_input_as_handled()


# --- 사진 ---

# 마우스를 올린 사진을 고른다. 끄는 동안에는 바꾸지 않는다
func _point(index: int) -> void:
	if not %Row.is_dragging():
		_mark(index)


func _mark(index: int) -> void:
	selected = index
	for i in photos().size():
		photos()[i].selected = i == index


# 사진을 눌렀다. 끌었다 놓은 것이면 아무 일도 없다
func _play(index: int) -> void:
	if not %Row.is_dragged():
		_watch(index)


func _watch(index: int) -> void:
	if photos()[index].is_known():
		last_watched = index
		story_picked.emit(photos()[index].cutscene)
	else:
		%Toast.say(tr("UI_JOURNAL_NOT_YET"))


# --- 줄 ---

func _on_page_changed(first: float) -> void:
	%Strip.first = first
	%Left.visible = first > 0.05
	%Right.visible = first < %Row.last() - 0.05
