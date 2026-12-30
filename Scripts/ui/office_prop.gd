class_name OfficeProp
extends Control
## 사무소 방의 물건 하나. office_room.tscn 의 %Props 아래에, 배경 그림의 그 물건을 덮는 네모로 놓는다.
## - 칸의 가운데가 이 네모 안에 들면 그 칸은 막힌다 (OfficeRoom.prop_at)
## - 아래에 이름표(OfficeTag, 이름 Tag)를 놓으면 앞에 서서 E 로, 또는 눌러서 여는 물건이 된다. 없으면 그냥 가구

## 열 사무소 보드 번호 (0 부터: 의뢰 게시판·공허 지도·사원 명부·승급장·스파·창고·일지). -1 이면 그냥 가구
@export var panel_index := -1

## 이 물건의 이름표 (없으면 null)
var tag: OfficeTag:
	get:
		return get_node_or_null(^"Tag")
