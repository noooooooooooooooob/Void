class_name OfficeProp
extends ColorRect
## 사무소 방의 가구 (색 상자 임시 그림). office_room.tscn 의 %Props 아래에 놓으면 그 사각형이 막힌 칸이 된다.
## panel_index 가 0 이상이면 앞에 서서 E 로 여는 물건이다.
## 윗면은 상자 위쪽 바깥(북쪽 칸)으로 튀어나와 그려져, 그 뒤에 선 주인공의 발을 가린다 (z_index 는 office_room.gd 가 정함).

## 열 사무소 패널 번호 (0 부터: 의뢰 게시판·공허 지도·사원 명부·승급장·스파·창고·일지). -1 이면 그냥 가구
@export var panel_index := -1
## 주인공 머리 위 안내에 보일 이름의 번역 키 (예: UI_OFFICE_MENU_REQUESTS)
@export var name_key := ""
## 윗면 높이 (px). 0 이면 윗면 없음
@export var depth := 0.0
## 상자 아래로 깔리는 그림자 높이 (px). 0 이면 없음
@export var shadow := 0.0
## 쓸 수 있을 때 테두리 색
@export var glow_color := Color(1.0, 0.85, 0.45, 0.9)

## 지금 쓸 수 있는 자리인지 (테두리를 그린다)
var active := false:
	set(v):
		if active != v:
			active = v
			queue_redraw()


func _draw() -> void:
	# 1. 바닥 그림자 (상자 아래)
	if shadow > 0.0:
		draw_rect(Rect2(0, size.y, size.x, shadow), Color(0, 0, 0, 0.35))
	# 2. 윗면 (상자 위, 밝게) + 모서리 하이라이트
	if depth > 0.0:
		draw_rect(Rect2(0, -depth, size.x, depth), color.lightened(0.25))
		draw_rect(Rect2(0, -depth, size.x, 3), color.lightened(0.5))
		draw_rect(Rect2(0, -1, size.x, 2), color.darkened(0.3))
	# 3. 쓸 수 있으면 윗면까지 감싸는 테두리
	if active:
		draw_rect(Rect2(0, -depth, size.x, size.y + depth), glow_color, false, 4.0)
