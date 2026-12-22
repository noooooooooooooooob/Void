class_name OfficeRoom
extends Control
## 사무소 방을 위에서 보며 걸어 다니는 화면 (탑다운, 2026-12-15 확정). office_room.tscn 의 스크립트.
## 사무소 화면(office_screen.tscn)의 맨 뒤에 깔리고, 물건을 쓰면 prop_used 로 열 패널 번호를 알린다.
## - WASD·방향키: 한 칸씩 걷기. 막힌 칸이면 그쪽을 바라보기만 한다
## - 바라보는 칸이 물건이면 E·스페이스·엔터로 쓴다
## - 배경과 이동 격자가 함께 보이도록 방을 고정한다. 가구의 이름표도 클릭할 수 있다.
const STAFF := {"kasper_holt":Vector2i(5,3),"wes_brandt":Vector2i(2,4),"ines_halver":Vector2i(8,4)}
# 원화 안 가구의 명패 중심, 1920×1080 화면 기준.
const TAGS := [Vector2(1036,282),Vector2(575,282),Vector2(214,282),Vector2(1380,273),
	Vector2(1472,954),Vector2(1748,897),Vector2(960,671)]

## 물건을 썼다. panel_index = 열 사무소 패널 번호
signal prop_used(panel_index: int)

## 한 칸 걷는 시간 (초)
@export var step_time := 0.16
## 한 칸 걸을 때 콩 뛰는 높이 (주인공 그림 픽셀)
@export var hop := 4.0
## 주인공 발밑에서 안내 글까지의 높이 (px)
@export var prompt_height := 270.0

## 걷고 물건을 쓸 수 있는지 (패널·설정 창이 열리면 사무소 화면이 끈다)
var enabled := true:
	set(v):
		enabled = v
		if is_node_ready():
			_update_near()

## 주인공이 선 칸 / 바라보는 방향
var cell := Vector2i.ZERO
var facing := Vector2i.DOWN

var _moving := false
var _near: OfficeProp = null

@onready var _world: Control = %World
@onready var _floor: OfficeFloor = %Floor
@onready var _hero: AnimatedSprite2D = %Hero
@onready var _prompt: Label = %Prompt


func _ready() -> void:
	# 11×8의 이동·충돌 칸은 유지하고, 방 전체와 네 사람을 한 화면에 담는다.
	_floor.hide()
	var room := ExpeditionUI.picture(_world,preload("res://Art/expedition/office.png"),Rect2(-256,-28,1920,1080))
	_world.move_child(room,0)
	# 벽에 그려진 임시 지도를 금박 목재 액자와 실제 프로젝트 세계 지도로 가린다.
	var frame := ExpeditionUI.panel(room,Rect2(395,51,356,199),Color("351d22"),Color("a06a34"))
	frame.add_theme_stylebox_override("panel",ExpeditionUI.box(Color("321927"),Color("bd853f"),5))
	ExpeditionUI.picture(frame,ExpeditionUI.chart(),Rect2(84,6,187,187))
	for px in [12,279]:
		ExpeditionUI.panel(frame,Rect2(px,13,65,173),Color("49222a"),Color("99572f"))
		ExpeditionUI.label(frame,"✦",Rect2(px,48,65,90),36,ExpeditionUI.GOLD,true)
	for prop in props():
		prop.color = Color.TRANSPARENT
		prop.depth = 0
		prop.shadow = 0
		var caption := prop.get_node_or_null("Name") as Label
		if caption:
			caption.hide()
			var at: Vector2 = room.position + TAGS[prop.panel_index] - prop.position
			var tag := ExpeditionUI.button(prop,tr(prop.name_key),Rect2(at-Vector2(82,18),Vector2(164,36)),_use_prop.bind(prop),ExpeditionUI.PAPER,17)
			tag.add_theme_stylebox_override("normal",ExpeditionUI.box(Color("26131cdc"),Color("96673a"),2))
			tag.focus_mode = Control.FOCUS_NONE
	_hero.sprite_frames = CrewArt.frames("protagonist")
	_hero.scale = Vector2(3,3)
	_hero.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hero.offset.y = -32
	for key in STAFF:
		var grid: Vector2i = STAFF[key]
		var npc := CrewArt.actor(_world,key,_foot(grid))
		npc.z_index = grid.y
		npc.flip_h = grid.x > 5
	_hero.play(&"idle")
	# 씬에 놓아 둔 자리에서 가장 가까운 칸으로 맞춘다
	cell = Vector2i((_hero.position - Vector2(0, 1)) / _floor.cell)
	_hero.position = _foot(cell)
	_hero.z_index = cell.y
	# 가구는 맨 아래 칸의 줄 번호를 그리는 순서로: 주인공이 그보다 북쪽(위)에 서면 가구 윗면이 주인공을 가린다
	for prop in props():
		prop.z_index = int((prop.position.y + prop.size.y - 1) / _floor.cell)
	_prompt.z_index = _floor.grid().y + 1
	_update_near()
	_follow()


func _use_prop(prop: OfficeProp) -> void:
	if enabled:
		prop_used.emit(prop.panel_index)


## 방의 가구 전부
func props() -> Array[OfficeProp]:
	var out: Array[OfficeProp] = []
	for c in %Props.get_children():
		if c is OfficeProp:
			out.append(c)
	return out


## 그 칸을 차지한 가구 (없으면 null)
func prop_at(c: Vector2i) -> OfficeProp:
	var center := (Vector2(c) + Vector2(0.5, 0.5)) * _floor.cell
	for prop in props():
		if prop.get_rect().has_point(center):
			return prop
	return null


## 못 가는 칸인지 (방 밖이거나 가구)
func is_blocked(c: Vector2i) -> bool:
	return c.y < 2 or not Rect2i(Vector2i.ZERO, _floor.grid()).has_point(c) or prop_at(c) != null or c in STAFF.values()


## direction 쪽을 바라보고, 막히지 않았으면 한 칸 걷는다. 걷기 시작했으면 true
func walk(direction: Vector2i) -> bool:
	if not enabled or _moving:
		return false
	facing = direction
	if direction.x != 0:
		_hero.flip_h = direction.x < 0
	if is_blocked(cell + direction):
		_update_near()
		return false
	_moving = true
	cell += direction
	_hero.z_index = cell.y
	_update_near()
	# 걷는 그림이 생기기 전까지 한 칸마다 콩 뛴다
	var base_y := _hero.offset.y
	var jump := create_tween()
	jump.tween_property(_hero, "offset:y", base_y - hop, step_time / 2)
	jump.tween_property(_hero, "offset:y", base_y, step_time / 2)
	var tween := create_tween()
	tween.tween_property(_hero, "position", _foot(cell), step_time)
	tween.finished.connect(func() -> void:
		_moving = false
		_update_near())
	return true


func _process(_delta: float) -> void:
	if enabled and not _moving:
		var direction := _input_direction()
		if direction != Vector2i.ZERO:
			walk(direction)
	_follow()


func _unhandled_input(event: InputEvent) -> void:
	if not enabled or _near == null:
		return
	var key := event as InputEventKey
	if event.is_action_pressed("ui_accept") or (key and key.pressed and not key.echo and key.physical_keycode == KEY_E):
		get_viewport().set_input_as_handled()
		prop_used.emit(_near.panel_index)


# 누르고 있는 방향 하나 (가로를 먼저 본다)
func _input_direction() -> Vector2i:
	var x := int(Input.is_action_pressed("ui_right") or Input.is_physical_key_pressed(KEY_D)) \
		- int(Input.is_action_pressed("ui_left") or Input.is_physical_key_pressed(KEY_A))
	var y := int(Input.is_action_pressed("ui_down") or Input.is_physical_key_pressed(KEY_S)) \
		- int(Input.is_action_pressed("ui_up") or Input.is_physical_key_pressed(KEY_W))
	return Vector2i(x, 0) if x != 0 else Vector2i(0, y)


# 그 칸에 선 주인공의 발 위치 (칸 아래쪽, World 기준)
func _foot(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.9)) * _floor.cell


# 배경과 이동 격자가 맞도록 방 전체를 화면 가운데에 둔다.
func _follow() -> void:
	_world.position = (size / 2 - _floor.size/2).round()


# 바라보는 칸의 물건을 쓸 수 있는 물건으로 표시하고, 머리 위에 안내를 띄운다
func _update_near() -> void:
	_near = null
	if enabled and not _moving:
		var prop := prop_at(cell + facing)
		if prop and prop.panel_index >= 0:
			_near = prop
	for prop in props():
		prop.active = prop == _near
	_prompt.visible = _near != null
	if _near:
		_prompt.text = "E  " + tr(_near.name_key)
		_prompt.reset_size()
		_prompt.position = _hero.position - Vector2(_prompt.size.x / 2, prompt_height)
