@tool  # 에디터에서 칸 줄을 보여 주려고. 게임에서는 아무것도 그리지 않는다
class_name OfficeFloor
extends Control
## 사무소 방에서 걸을 수 있는 자리. 이 네모를 cell 크기의 칸으로 나눈 것이 걷는 격자다 (office_room.gd 가 읽는다).
## 게임에서는 보이지 않는다. 에디터에서는 칸 줄을 그려서 가구와 사람을 맞춰 놓기 쉽게 한다.
## 자리와 칸 크기는 3px(도트 하나)의 배수로 둔다. 그래야 사람이 배경 그림의 도트와 맞는다.

## 한 칸 크기 (px)
@export_range(60, 240, 3) var cell := 126:
	set(v):
		cell = v
		queue_redraw()
## 칸의 아래쪽 끝에서 선 사람의 발까지 (px)
@export_range(0, 60, 3) var foot_gap := 12:
	set(v):
		foot_gap = v
		queue_redraw()


## 격자 크기 (열, 행)
func grid() -> Vector2i:
	return Vector2i(size / cell)


## 그 칸에 선 사람의 발 위치 (이 노드의 부모 기준)
func foot_of(c: Vector2i) -> Vector2:
	return position + Vector2((c.x + 0.5) * cell, (c.y + 1) * cell - foot_gap)


## 칸의 가운데 (이 노드의 부모 기준)
func center_of(c: Vector2i) -> Vector2:
	return position + (Vector2(c) + Vector2(0.5, 0.5)) * cell


## 발 위치가 든 칸 (이 노드의 부모 기준)
func cell_of(foot: Vector2) -> Vector2i:
	return Vector2i(((foot - position) / cell).floor())


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var g := grid()
	var line := Color(1, 1, 1, 0.35)
	for x in g.x + 1:
		draw_line(Vector2(x * cell, 0), Vector2(x * cell, g.y * cell), line, 3.0)
	for y in g.y + 1:
		draw_line(Vector2(0, y * cell), Vector2(g.x * cell, y * cell), line, 3.0)
