class_name StageNode
extends RefCounted
## 공허 지도의 칸(방) 하나. StageGenerator 가 의뢰에 들어갈 때마다 새로 만들고, StageMap 화면이 이걸 보고 그린다.
## 칸은 육각형이고 cell 은 육각 좌표 (x = q, y = r). 공허핵(보스)이 (0, 0) 이다.

## 칸 종류. 새 종류는 맨 뒤에 더한다 (번호 순서로 이름을 찾는다)
## CRYSTAL = 수호자를 이기고 정화하는 결정, LOOT = 버려진 짐 (등불 또는 공허 조각)
enum Kind { START, BATTLE, EVENT, SHOP, BOSS, REST, ELITE, CRYSTAL, LOOT }

## 이 칸의 종류
var kind: Kind
## 육각 좌표 (q, r)
var cell: Vector2i
## 구역 (north / west / east). 공허핵은 어느 구역도 아니라 빈 글자
var zone := ""
## 공허핵 둘레를 막는 칸인지 (섞어도 전투·엘리트로 남는다)
var guard := false
## 이어진 칸들의 번호 (StageProgress.nodes 안의 번호).
## ※ 노드를 직접 담으면 서로 가리켜 RefCounted 가 메모리에서 안 풀린다
var links: Array[int] = []
## 끝낸 칸인지 (결정은 정화해야 끝난 것)
var cleared := false
## 결정 칸의 수호자를 이겼는지 (이기면 정화할 수 있다)
var guardian_beaten := false
## 버려진 짐이 등불인지 (false 면 공허 조각)
var gives_lamp := false
## 이 칸에서 벌어질 전투의 날씨. 전투 칸이 아니거나 의뢰에 날씨 목록이 없으면 null (2026-12-27)
var weather: WeatherData = null


func _init(p_kind: Kind, p_cell: Vector2i) -> void:
	kind = p_kind
	cell = p_cell


## 공허핵을 (0, 0) 으로 본 자리. 육각형 한 변이 1 (화면 px 은 여기에 칸 크기를 곱한다)
func unit_position() -> Vector2:
	return Vector2(sqrt(3.0) * (cell.x + cell.y / 2.0), 1.5 * cell.y)


## 전투가 벌어지는 칸인지 (전투·엘리트·보스·결정의 수호자)
func is_battle() -> bool:
	return kind in [Kind.BATTLE, Kind.ELITE, Kind.BOSS, Kind.CRYSTAL]


## 멈추지 않고 지나갈 수 있는 칸인지 (끝낸 칸, 수호자를 이긴 결정)
func is_open() -> bool:
	return cleared or guardian_beaten
