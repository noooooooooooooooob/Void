class_name DangerMark
extends Control
## 붉은 칸(적의 칸 공격)의 네 귀퉁이 표시. 격자 칸(grid_cell.tscn)의 자식으로, 캐릭터보다 위에 그려서
## 뒷줄 칸이 앞줄 캐릭터에 가려도 보이게 한다. 붉은 바닥은 칸(GridCell)이 캐릭터 아래에 그린다.
## 씬의 재질이 조명을 받지 않게 해서 밤에도 보인다. 예상 피해는 맞을 아군의 발밑(AimNotes)에 적는다.
## 임팩트 프레임 동안엔 전투 화면이 숨긴다 (그룹 impact_hidden).

## 귀퉁이 표시의 색 (모서리만 그린다 — 사용자 결정 2026-12-24)
@export var line_color := Color("ff7051")

var _dots := PackedVector2Array()  # 귀퉁이 표시의 픽셀 자리들 (칸 기준 좌표)


## 표시를 바꾼다. dots = 귀퉁이 표시의 픽셀 자리들, on = 보일지
func show_danger(dots: PackedVector2Array, on: bool) -> void:
	_dots = dots
	visible = on
	queue_redraw()


func _draw() -> void:
	for d in _dots:
		draw_rect(Rect2(d, Vector2.ONE * GridCell.PIXEL), line_color)
