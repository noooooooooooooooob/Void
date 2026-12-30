@tool  # 에디터에서 지도에 놓아 둔 보기가 게임과 똑같이 보이게
class_name MapPlace
extends Button
## 공허 지도 위의 장소 하나 (`Scenes/ui/office_screen/map_place.tscn`). VoidMap 이 의뢰마다 하나씩 놓는다.
##
## - 수락함: 등불 + 이름표 (고르면 등불색이 되고 등불이 살짝 흔들린다)
## - 정화함: 체크가 붙은 이름표. 누를 수 없다
## - 잠김 / 아직 수락 안 함: 먹 위의 자물쇠 / 물음표와 이름. 누르면 VoidMap 이 이유를 알려 준다
## 자리는 %Point 가 지도의 그 장소에 오게 놓는다. 먹이 번지고 색이 돌아오는 것은 지도의 셰이더가 한다 (map_sheet.gdshader)

enum State { UNKNOWN, LOCKED, ACCEPTED, CLEANSED }

## 이 장소의 지금 모습
@export var state := State.ACCEPTED:
	set(v):
		state = v
		_refresh()
## 고른 장소인지 (수락한 곳만)
@export var selected := false:
	set(v):
		selected = v
		_refresh()
## 장소 이름
@export var place_name := "":
	set(v):
		place_name = v
		_refresh()

@export_group("모습")  # i18n-ignore (인스펙터 묶음 이름)
## 등불의 테두리: 평소 / 마우스를 올림 / 고름
@export var plain_edge: Material
@export var hover_edge: Material
@export var selected_edge: Material
## 못 가는 곳의 기호와 색: 잠김 / 아직 수락 안 함
@export var locked_icon: Texture2D
@export var unknown_icon: Texture2D
@export var locked_color := UiInk.GREY
@export var unknown_color := UiInk.WHITE
## 이름표 위쪽 끝이 %Point 에서 떨어진 거리 (px): 등불 아래 / 체크만 있을 때
@export var tag_below_lamp := 24.0
@export var tag_alone := 6.0

## 이 장소의 의뢰
var request: RequestData
## 지도에서 이 장소의 자리 (부모 기준 px). 먹이 번지고 색이 돌아오는 가운데이고, 붉은 실이 묶이는 곳
var point: Vector2:
	get:
		return position + %Point.position
	set(v):
		position = v - %Point.position
		_refresh()
## 이름이 이 네모(부모 기준 px) 밖으로 나가지 않게 옆으로 민다. 비어 있으면 그대로 둔다
var bounds := Rect2():
	set(v):
		bounds = v
		_refresh()

var _hovered := false


func _ready() -> void:
	mouse_entered.connect(_hover.bind(true))
	mouse_exited.connect(_hover.bind(false))
	_refresh()


## 의뢰와 상태를 한꺼번에 정한다
func show_request(r: RequestData, new_state: State, is_selected: bool) -> void:
	request = r
	state = new_state
	selected = is_selected
	place_name = r.loc_place()


## 보이는 기호와 이름을 모두 감싸는 네모 (부모 기준 px)
func marks_rect() -> Rect2:
	var all := Rect2(point, Vector2.ZERO)
	for mark: Control in [%Lamp, %Tag, %ClosedIcon, %ClosedName]:
		if mark.is_visible_in_tree() or (mark.visible and mark.get_parent().visible):
			all = all.merge(Rect2(position + mark.position, mark.size))
	return all


# 넓은 이름표도 눌리게
func _has_point(at: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).has_point(at) or (%Tag.visible and %Tag.get_rect().has_point(at))


func _hover(on: bool) -> void:
	_hovered = on
	_refresh()


# 상태에 맞는 노드만 보이고 색을 맞춘다
func _refresh() -> void:
	if not is_node_ready():
		return
	var lit := state == State.ACCEPTED
	var closed := state in [State.UNKNOWN, State.LOCKED]
	var hot := lit and _hovered
	# 1. 등불
	%Lamp.visible = lit
	%Lamp.material = selected_edge if selected else hover_edge if hot else plain_edge
	# 2. 이름표
	%Tag.visible = not closed
	%Tag.theme_type_variation = &"MapTagOn" if selected else &"MapTagHover" if hot else &"MapTag"
	%Check.visible = state == State.CLEANSED
	%Name.text = place_name
	%Tag.reset_size()
	%Tag.position = Vector2(_left_of(%Tag), %Point.position.y + (tag_below_lamp if lit else tag_alone))
	# 3. 못 가는 곳
	%ClosedIcon.visible = closed
	%ClosedIcon.texture = locked_icon if state == State.LOCKED else unknown_icon
	%ClosedName.visible = closed
	%ClosedName.text = place_name
	%ClosedName.reset_size()
	%ClosedName.position.x = _left_of(%ClosedName)
	for mark: Control in [%ClosedIcon, %ClosedName]:
		mark.self_modulate = locked_color if state == State.LOCKED else unknown_color
	# 4. 누를 수 있는지
	disabled = state == State.CLEANSED
	tooltip_text = "UI_MAP_CLEANSED" if state == State.CLEANSED else ""
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if lit else Control.CURSOR_ARROW
	# 5. 고른 등불은 살짝 흔들린다
	if selected and lit and not Engine.is_editor_hint() and GameSettings.ink_motion:
		%Player.play(&"sway")
	else:
		%Player.play(&"RESET")


# 이름을 장소의 가운데에 맞춘 왼쪽 끝. 화면의 점에 맞추고, 지도 밖으로 나가면 그만큼 안으로 민다
func _left_of(mark: Control) -> float:
	var left := roundf((%Point.position.x - mark.size.x / 2.0) / UiInk.DOT) * UiInk.DOT
	if bounds.has_area():
		left = minf(left, bounds.end.x - position.x - mark.size.x)
		left = maxf(left, bounds.position.x - position.x)
	return left
