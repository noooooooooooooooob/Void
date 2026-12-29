class_name AimVeil
extends Control
## 조준하는 동안 배경을 어둡게 덮는 판 (2026-12-29, 설계 docs/superpowers/specs/2026-12-29-aim-focus-design.md).
## 전투 화면의 World 에서 배경 바로 위, 유닛 아래에 둔다. 유닛은 유닛 박스가 따로 어둡게 한다 (UnitToken.dim).
## 표시한 칸(범위·이동)은 이 판 위에 다시 그려서 어두워지지 않고, 조명을 안 받아 밤에도 보인다.

## 판 위에 그리는 칸 표시의 진하기 (1 = 칸이 직접 그릴 때와 같은 색). 조명을 안 받아 더 진해 보이므로 줄인다
@export_range(0.0, 1.0, 0.05) var mark_strength := 0.65

## 어두워진 비율 (0 = 그대로, 0.2 = 눈에 보이는 밝기가 20% 줄어듦)
var dim := 0.0:
	set(v):
		if dim != v:
			dim = v
			queue_redraw()
## 판 위에 그릴 표시 칸들
var cells: Array[GridCell] = []


## 판 위에 그릴 칸을 바꾼다. 같은 칸이어도 표시 색이 달라졌을 수 있어 다시 그린다
func show_cells(list: Array[GridCell]) -> void:
	if list.is_empty() and cells.is_empty():
		return
	cells = list
	queue_redraw()


func _draw() -> void:
	if dim > 0.0:
		# HDR 화면은 선형으로 섞이므로, 보이는 밝기 기준 비율을 선형 값으로 바꾼다
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 1.0 - pow(1.0 - dim, 2.2)))
	var inv := get_global_transform().affine_inverse()
	for c in cells:
		if is_instance_valid(c) and c.is_visible_in_tree():
			draw_set_transform_matrix(inv * c.get_global_transform())
			c.paint_mark(self, mark_strength)
