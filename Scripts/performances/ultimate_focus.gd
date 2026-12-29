@tool
class_name UltimateFocus
extends Node2D
## 궁극기의 공통 시작: 유닛들만 빼고 배경과 UI 가 흐려지고 약간 어두워진다 (2026-12-28 사용자 결정).
## 쓰는 법: 연출 씬 루트 바로 아래, **Actor 보다 앞 순서**에 Scenes/performances/ultimate_focus.tscn 을 놓고
## AnimationPlayer 에서 amount 를 0 → 1 → 0 으로 움직인다. 끝날 때는 반드시 0 으로.
##
## - 배경: Veil 이 지금까지 그려진 화면을 읽어 흐리게 덮는다. z_index −2 라 연출 층(2) 안에서 배경 높이에 그려져 유닛보다 뒤다
## - UI: 그룹 ultimate_blur_ui 의 CanvasLayer 들. 노드는 옮기지 않고 그리기 서버에서만 잠깐 한 묶음(캔버스 그룹)으로 바꿔 흐린다

## 흐리게 할 UI 층(CanvasLayer)이 들어 있는 그룹 (전투 화면이 _ready 에서 넣는다)
const UI_GROUP := &"ultimate_blur_ui"
## UI 묶음이 번질 여유 (px)
const MARGIN := 40.0

## 흐려진 정도 (0 = 그대로, 1 = 다 흐려짐)
@export_range(0.0, 1.0) var amount := 0.0:
	set(v):
		amount = v
		_apply()
## 여기에 더해 순간적으로 어두워지는 비율 (쏘기 직전 등)
@export_range(0.0, 1.0) var dark := 0.0:
	set(v):
		dark = v
		_apply()
## 배경·UI 를 흑백으로 (0~1)
@export_range(0.0, 1.0) var grey := 0.0:
	set(v):
		grey = v
		_apply()
## UI 를 흐리는 재질 (ui_blur.gdshader)
@export var ui_material: ShaderMaterial

var _groups: Array[RID] = []  # 만든 UI 묶음들
var _moved: Array = []        # 묶음으로 옮겨 그리는 것: [노드, 원래 캔버스]


func _ready() -> void:
	_apply()


func _exit_tree() -> void:
	_ungroup_ui()


## UI 를 지금 묶어 그리고 있는지
func is_ui_grouped() -> bool:
	return not _groups.is_empty()


# 지금 값을 덮개와 UI 에 넣는다
func _apply() -> void:
	if not is_node_ready() or not is_inside_tree():
		return
	var on := amount > 0.0 or grey > 0.0 or dark > 0.0
	$Copy.visible = on
	$Veil.visible = on
	for m: ShaderMaterial in [$Veil.material, ui_material]:
		m.set_shader_parameter(&"amount", amount)
		m.set_shader_parameter(&"dark", dark)
		m.set_shader_parameter(&"grey", grey)
	# 에디터에서는 에디터 화면을 건드리지 않는다
	if Engine.is_editor_hint():
		return
	if on and not is_ui_grouped():
		_group_ui()
	elif not on:
		_ungroup_ui()


# UI 층마다 묶음 하나를 만들고, 층 바로 아래 노드들을 그 안에서 그리게 한다
func _group_ui() -> void:
	for layer: CanvasLayer in get_tree().get_nodes_in_group(UI_GROUP):
		var g := RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(g, layer.get_canvas())
		RenderingServer.canvas_item_set_canvas_group_mode(g, RenderingServer.CANVAS_GROUP_MODE_TRANSPARENT, MARGIN, true, MARGIN)
		RenderingServer.canvas_item_set_material(g, ui_material.get_rid())
		_groups.append(g)
		for c in layer.get_children():
			if c is CanvasItem:
				RenderingServer.canvas_item_set_parent(c.get_canvas_item(), g)
				_moved.append([c, layer.get_canvas()])


# 원래 캔버스로 되돌리고 묶음을 지운다 (그사이 지워지거나 다른 곳으로 옮겨진 노드는 건너뜀)
func _ungroup_ui() -> void:
	for m in _moved:
		if is_instance_valid(m[0]) and m[0].is_inside_tree() and m[0].get_canvas() == m[1]:
			RenderingServer.canvas_item_set_parent(m[0].get_canvas_item(), m[1])
	_moved.clear()
	for g in _groups:
		RenderingServer.free_rid(g)
	_groups.clear()
