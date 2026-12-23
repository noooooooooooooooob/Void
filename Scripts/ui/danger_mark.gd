class_name DangerMark
extends Control
## 붉은 칸(적의 칸 공격)의 테두리와 예상 피해 숫자. 격자 칸(grid_cell.tscn)의 자식으로, 캐릭터보다 위에 그려서
## 뒷줄 칸이 앞줄 캐릭터에 가려도 보이게 한다. 붉은 바닥은 칸(GridCell)이 캐릭터 아래에 그린다.
## 씬의 재질이 조명을 받지 않게 해서 밤에도 숫자가 읽힌다.
## 임팩트 프레임 동안엔 전투 화면이 숨긴다 (그룹 impact_hidden).

## 테두리 색
@export var line_color := Color("ff7051")
## 테두리 굵기 (px)
@export var line_width := 4.0
## 변마다 모서리에서 그리는 길이 (변 길이의 비율, 0~0.5). 0.5 면 끊김 없는 테두리, 작으면 모서리만 (사용자 결정 2026-12-24: 모서리만)
@export_range(0.0, 0.5, 0.01) var corner := 0.25
## 숫자 뒤판 색
@export var plate_color := Color("490f25")
## 숫자 색
@export var text_color := Color("ffdf9c")

var _points := PackedVector2Array()  # 칸의 네 꼭짓점 (칸 기준 좌표)
var _center := Vector2.ZERO  # 칸 중심
var _count := 0  # 예정된 타격 횟수
var _amount := 0  # 방어를 적용하기 전의 피해 합계


## 표시를 바꾼다. points = 칸의 네 꼭짓점, at = 칸 중심, count = 타격 횟수(0 이면 숨김), amount = 방어 전 피해 합계.
func show_danger(points: PackedVector2Array, at: Vector2, count: int, amount: int) -> void:
	_points = points
	_center = at
	_count = count
	_amount = amount
	visible = count > 0
	queue_redraw()


## 칸에 적는 글: "피해  /  ×횟수"
func text() -> String:
	return "%d  /  ×%d" % [_amount, _count]


func _draw() -> void:
	# 1. 테두리: 변마다 양 끝에서 corner 만큼
	for i in _points.size():
		var a := _points[i]
		var b := _points[(i + 1) % _points.size()]
		if corner >= 0.5:
			draw_line(a, b, line_color, line_width)
		else:
			draw_line(a, a.lerp(b, corner), line_color, line_width)
			draw_line(b, b.lerp(a, corner), line_color, line_width)
	# 2. 숫자
	var p := _center + Vector2(0, 20)
	draw_rect(Rect2(p - Vector2(44, 11), Vector2(88, 24)), plate_color)
	draw_string(ThemeDB.fallback_font, p + Vector2(-44, 7), text(), HORIZONTAL_ALIGNMENT_CENTER, 88, 16, text_color)
