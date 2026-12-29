@tool
class_name TargetArrow
extends Node2D
## 누가 누구를 노리는지 바닥에 그리는 곧은 화살 (`target_arrow.tscn`). 전투 화면의 World 안에 하나 있다.
## 줄기는 유닛 아래, 촉(Head 노드)은 유닛 위에 그려서 앞사람 얼굴을 가리지 않는다.
## 배경과 같은 도트 크기로 그린다. 전투 화면이 set_points() 로 두 끝과 색만 바꾼다.
## (예전의 카드에서 나오는 휜 화살은 2026-12-30 먹과 양피지 UI 에서 바꿈)

## 색 (고르는 중 = 등불색, 적이 할 일 = 붉은색)
@export var color := Color("ffb93c"):
	set(v):
		color = v
		_redraw()
## 줄기 굵기 (px)
@export var width := 9.0
## 둘레의 먹 테두리 굵기 (px)
@export var edge := 3.0
## 촉의 길이와 폭의 절반 (px)
@export var head_length := 24.0
@export var head_half := 21.0
## 두 끝이 이보다 가까우면 그리지 않는다 (px)
@export var min_length := 30.0
## 시작과 끝 (이 노드 기준 px)
@export var from := Vector2.ZERO:
	set(v):
		from = v
		_redraw()
@export var to := Vector2(240, 0):
	set(v):
		to = v
		_redraw()


func _ready() -> void:
	$Head.draw.connect(_draw_head)
	_redraw()


## 화살을 from → to 로 다시 그린다 (화면 좌표)
func set_points(start: Vector2, end: Vector2, tint: Color) -> void:
	color = tint
	from = to_local(start)
	to = to_local(end)


func _redraw() -> void:
	if is_node_ready():
		queue_redraw()
		$Head.queue_redraw()


func _draw() -> void:
	var length := from.distance_to(to)
	if length < min_length:
		return
	var dir := (to - from) / length
	var side := dir.orthogonal()
	# 줄기는 촉이 시작되는 곳까지만
	var stop := to - dir * head_length
	for layer in [[width * 0.5 + edge, UiInk.INK], [width * 0.5, color]]:
		var w: Vector2 = side * layer[0]
		_fill(self, PackedVector2Array([from - w, stop - w, stop + w, from + w]), layer[1])


# 촉: 유닛보다 위에 그리도록 Head 노드에
func _draw_head() -> void:
	var length := from.distance_to(to)
	if length < min_length:
		return
	var dir := (to - from) / length
	var side := dir.orthogonal()
	var base := to - dir * head_length
	_fill($Head, PackedVector2Array([to + dir * edge * 2.0, base - side * (head_half + edge * 2.0) - dir * edge, base + side * (head_half + edge * 2.0) - dir * edge]), UiInk.INK)
	_fill($Head, PackedVector2Array([to, base - side * head_half, base + side * head_half]), color)


func _fill(on: CanvasItem, points: PackedVector2Array, tint: Color) -> void:
	for r in GridCell.fill_rects(points, Vector2.ZERO):
		on.draw_rect(r, tint)
