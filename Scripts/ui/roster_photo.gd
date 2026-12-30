@tool  # 에디터에서 사람을 바꾸면 사진과 이름이 바로 보이게
class_name RosterPhoto
extends Button
## 사원 명부의 사진 벽에 꽂힌 사진 한 장 (`Scenes/ui/office_screen/roster_photo.tscn`): 얼굴, 이름의 첫마디, 급.
## 벽(roster.tscn)에 놓인 사진마다 인스펙터에서 종이·핀·어긋난 자리를 다르게 정한다. 사람이 더 많으면 Roster 가 같은 모양을 되풀이한다.
## 누르면 pressed. 고른 사진은 등불색 테두리, 마우스를 올린 사진은 흰 테두리가 되고 조금 떠오른다.

## 이 사진의 사람
@export var unit: UnitData:
	set(v):
		unit = v
		_refresh()
## 고른 사진인지
@export var selected := false:
	set(v):
		selected = v
		_paint()

@export_group("모습")  # i18n-ignore (인스펙터 묶음 이름)
## 사진 뒤의 종이와 핀
@export var paper: Texture2D:
	set(v):
		paper = v
		_refresh()
@export var pin: Texture2D:
	set(v):
		pin = v
		_refresh()
## 줄에서 어긋나게 꽂힌 만큼 (px, 3의 배수)
@export var nudge := Vector2.ZERO:
	set(v):
		nudge = v
		_paint()
## 종이 테두리: 마우스를 올림 / 고름
@export var hover_outline: Material
@export var selected_outline: Material
## 고르거나 마우스를 올리면 떠오르는 높이 (px)
@export var lift := 3.0
## 이름과 급이 함께 쓸 수 있는 가장 넓은 폭 (px). 넘으면 이름 끝을 줄인다
@export var words_width := 180.0

var _home := Vector2.ZERO  # 씬에서 정한 종이의 자리
var _hovered := false


func _ready() -> void:
	_home = %Body.position
	mouse_entered.connect(_hover.bind(true))
	mouse_exited.connect(_hover.bind(false))
	_refresh()


# 종이 위만 눌린다 (옆 사진과 자리가 겹치지 않게)
func _has_point(point: Vector2) -> bool:
	return Rect2(%Body.position, %Paper.size).has_point(point)


func _hover(on: bool) -> void:
	_hovered = on
	_paint()


# 사람을 적는다
func _refresh() -> void:
	if not is_node_ready():
		return
	%Paper.texture = paper
	%Pin.texture = pin
	%Print.picture = unit.photo_small if unit else null
	# 이름은 첫마디만 ("브람 웰번" → "브람")
	var short: Label = %Name
	short.text = unit.loc_name().get_slice(" ", 0) if unit else ""
	%Grade.text = UnitGrade.loc_name(unit.grade) if unit else ""
	# 길면 이름 끝을 줄인다
	short.custom_minimum_size.x = 0.0
	var room: float = words_width - %Grade.get_combined_minimum_size().x - %Words.get_theme_constant("separation")
	var full := short.get_theme_font("font").get_string_size(short.text, HORIZONTAL_ALIGNMENT_LEFT, -1, short.get_theme_font_size("font_size")).x
	short.custom_minimum_size.x = minf(ceilf(full), room)
	_paint()


# 테두리와 떠오른 높이
func _paint() -> void:
	if not is_node_ready():
		return
	var up := selected or _hovered
	%Paper.material = selected_outline if selected else (hover_outline if _hovered else null)
	%Body.position = _home + nudge - Vector2(0.0, lift if up else 0.0)
