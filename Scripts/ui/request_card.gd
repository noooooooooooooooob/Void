@tool  # 에디터에서 쪽지마다 고른 종이와 핀이 바로 보이게
class_name RequestCard
extends Button
## 의뢰 게시판에 핀으로 꽂힌 쪽지 한 장 (풍경 사진 · 제목 · 난이도 점 · 자금, 2026-12-30). 씬: `Scenes/ui/office_screen/request_card.tscn`.
## 자리·종이·핀은 게시판 씬(requests_board.tscn)에 놓인 쪽지마다 인스펙터에서 다르게 한다. 내용은 RequestsBoard 가 넣는다.
## - 잠긴 의뢰: 먹에 잠긴 종이에 자물쇠와 조건만 보이고 누를 수 없다
## - 수락한 의뢰: "수락함" 도장 / 끝낸 의뢰: "끝냄" 도장과 바랜 사진. 도장이 찍히면 그 자리의 자금 글은 비킨다
## - 마우스를 올리거나 고르면 한 도트 떠오르고 종이 둘레에 테두리가 생긴다

## 쪽지 종이
@export var paper: Texture2D:
	set(v):
		paper = v
		_refresh()
## 잠긴 의뢰일 때의 종이 (같은 종이가 먹에 잠긴 그림)
@export var locked_paper: Texture2D
## 핀
@export var pin: Texture2D:
	set(v):
		pin = v
		_refresh()

@export_group("상태")  # i18n-ignore (인스펙터 묶음 이름)
## 마우스를 올렸을 때 종이 둘레의 테두리
@export var hover_edge: ShaderMaterial
## 고른 쪽지의 테두리
@export var selected_edge: ShaderMaterial
## 끝낸 의뢰의 종이에 곱하는 색 (바랜 종이). 처음부터 바랜 종이면 흰색으로 둔다
@export var done_tint := Color(0.92, 0.9, 0.84)
## 끝낸 의뢰의 제목 색
@export var done_title := UiInk.PAPER_SOFT

## 이 쪽지의 의뢰
var request: RequestData
## 지금 고른 쪽지인지
var selected := false
## 수락해 둔 의뢰인지
var accepted := false
## 성공으로 끝낸 의뢰인지
var finished := false

var _hovered := false


func _ready() -> void:
	mouse_entered.connect(_hover.bind(true))
	mouse_exited.connect(_hover.bind(false))
	_refresh()


## 의뢰를 적는다
func set_request(r: RequestData) -> void:
	request = r
	_refresh()


## 표시를 맞춘다: 고름 · 수락함 · 끝냄
func show_marks(is_selected: bool, is_accepted: bool, is_finished: bool) -> void:
	selected = is_selected
	accepted = is_accepted
	finished = is_finished
	_refresh()


func _hover(on: bool) -> void:
	_hovered = on
	_refresh()


# 지금 값으로 쪽지를 맞춘다
func _refresh() -> void:
	if not is_node_ready():
		return
	var locked := request != null and request.locked
	%Paper.texture = locked_paper if locked else paper
	%Pin.texture = pin
	if request == null:
		return  # 에디터에서는 예시 글 그대로
	# 1. 잠긴 의뢰: 자물쇠와 조건만
	disabled = locked
	%Open.visible = not locked
	%Locked.visible = locked
	if locked:
		UiInk.put_even(%LockedTitle, request.loc_title())
		%LockedHint.text = request.loc_unlock_hint()
	else:
		_write()
	# 2. 고르거나 올린 쪽지는 한 도트 떠오르고 테두리가 생긴다
	var lifted := not locked and (selected or _hovered)
	%Body.position.y = -UiInk.DOT if lifted else 0.0
	%Paper.material = null if not lifted else selected_edge if selected else hover_edge


# 열린 의뢰의 내용. 다시 수락하면 "수락함" 도장이 "끝냄" 대신 찍힌다
func _write() -> void:
	var done := finished and not accepted
	%Photo.picture = request.note_photo
	%Photo.washed = done
	UiInk.put_even(%Title, request.loc_title())
	%Title.self_modulate = done_title if done else UiInk.PAPER_TEXT
	%Difficulty.value = request.difficulty
	%Money.text = request.money_text()
	%Money.visible = not accepted and not done
	%AcceptedStamp.visible = accepted
	%DoneStamp.visible = done
	%Urgent.visible = request.urgent and not accepted and not done
	%Paper.self_modulate = done_tint if done else Color.WHITE
