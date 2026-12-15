class_name OfficeFloor
extends ColorRect
## 사무소 방의 바닥 (임시 그림). 칸마다 색을 번갈아 칠하고 얇은 줄을 긋는다.
## 이 사각형이 걸을 수 있는 격자이고 cell 이 한 칸 크기다 (office_room.gd 가 읽는다).

## 한 칸 크기 (px)
@export var cell := 128
## 번갈아 칠할 두 번째 색 (첫 번째는 color)
@export var alt_color := Color(0.26, 0.2, 0.17)
## 칸 경계 줄 색
@export var line_color := Color(0, 0, 0, 0.18)


## 격자 크기 (열, 행)
func grid() -> Vector2i:
	return Vector2i(size / cell)


func _draw() -> void:
	var g := grid()
	for y in g.y:
		for x in g.x:
			if (x + y) % 2 == 1:
				draw_rect(Rect2(x * cell, y * cell, cell, cell), alt_color)
	for x in g.x + 1:
		draw_line(Vector2(x * cell, 0), Vector2(x * cell, g.y * cell), line_color, 2.0)
	for y in g.y + 1:
		draw_line(Vector2(0, y * cell), Vector2(g.x * cell, y * cell), line_color, 2.0)
