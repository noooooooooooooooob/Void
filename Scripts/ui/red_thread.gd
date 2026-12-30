@tool  # 에디터에서 끝을 옮기면 바로 보이게
class_name RedThread
extends Control
## 핀과 핀을 잇는 붉은 실 (공허 지도의 쪽지 → 장소, 일지의 사진 줄). 두 끝에 묶이고 가운데가 처진다.
## 그림이 아니라 화면의 한 점(3px)씩 찍어 그린다. 두 끝의 자리만 정하면 길이는 저절로 맞는다.

## 실의 두 끝 (이 노드 기준 px)
@export var from := Vector2.ZERO:
	set(v):
		from = v
		queue_redraw()
@export var to := Vector2(300, 90):
	set(v):
		to = v
		queue_redraw()
## 실의 끝을 맨 노드 (없으면 위의 자리 그대로). 에디터에서 그 노드를 옮기면 실이 따라간다
@export var from_node: Control
@export var to_node: Control
## 맨 노드의 왼쪽 위에서 핀까지 (px)
@export var node_point := Vector2(285, 12)
## 가운데가 처지는 깊이 (px)
@export var sag := 42.0:
	set(v):
		sag = v
		queue_redraw()
## 실의 색
@export var color := Color("b93426"):
	set(v):
		color = v
		queue_redraw()
## 실이 뒤에 드리우는 그림자의 색과 자리 (px)
@export var shade := Color(0.078, 0.039, 0.027, 0.675):
	set(v):
		shade = v
		queue_redraw()
@export var shade_offset := Vector2(3, 6):
	set(v):
		shade_offset = v
		queue_redraw()


func _ready() -> void:
	set_process(Engine.is_editor_hint())
	_follow()


# 에디터에서 핀을 옮기는 동안 따라간다
func _process(_delta: float) -> void:
	_follow()


# 실의 끝을 맨 노드의 핀 자리로. 두 노드는 같은 부모의 좌표를 쓴다고 본다 (둘 다 돌리거나 키우지 않는다)
func _follow() -> void:
	if from_node and from != _pin_of(from_node):
		from = _pin_of(from_node)
	if to_node and to != _pin_of(to_node):
		to = _pin_of(to_node)


func _pin_of(node: Control) -> Vector2:
	return get_global_transform().affine_inverse() * (node.get_global_transform() * node_point)


## 실을 이루는 네모들. 한 점씩 나아가고, 가파른 곳은 앞 네모에 닿게 길어진다
func steps() -> Array[Rect2]:
	var a := (from / UiInk.DOT).round()
	var b := (to / UiInk.DOT).round()
	var count := int(maxf(maxf(absf(b.x - a.x), absf(b.y - a.y)), 1.0))
	var list: Array[Rect2] = []
	var last := a.y
	for i in count + 1:
		var part := float(i) / count
		var x := roundf(lerpf(a.x, b.x, part))
		var y := roundf(lerpf(a.y, b.y, part) + sin(part * PI) * sag / UiInk.DOT)
		list.append(Rect2(Vector2(x, minf(y, last)) * UiInk.DOT, Vector2(1.0, maxf(1.0, absf(y - last))) * UiInk.DOT))
		last = y
	return list


func _draw() -> void:
	var list := steps()
	for part in list:
		draw_rect(Rect2(part.position + shade_offset, part.size), shade)
	for part in list:
		draw_rect(part, color)
