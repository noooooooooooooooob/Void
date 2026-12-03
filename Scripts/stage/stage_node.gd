class_name StageNode
extends RefCounted
## 스테이지 지도의 노드(방) 하나. 시작·전투·이벤트·상점·보스·휴식·엘리트 중 하나다.
## StageGenerator 가 스테이지에 들어갈 때마다 새로 만들고, StageMap 화면이 이걸 보고 그린다.
##
## 지도 모양 (위 → 아래로 내려간다, 열은 왼 → 오):
##   row 0 = 시작 / row 1~8 = 층마다 방 2~4개 (column 0~3) / row 9 = 보스
##   시작과 보스는 가운데에 하나씩 있다 (x_offset 이 0)

## 노드 종류. 휴식·엘리트는 자리만 있고 내용은 아직 정하지 않았다 (2026-12-03).
## 새 종류는 맨 뒤에 더한다 (번호 순서로 이름·색을 찾는다)
enum Kind { START, BATTLE, EVENT, SHOP, BOSS, REST, ELITE }

## 이 노드의 종류
var kind: Kind
## 몇 번째 열인지. 0(왼쪽) ~ 3(오른쪽). 시작·보스는 0 이지만 화면에서는 가운데에 놓인다
var column: int
## 몇 층인지. 0 = 시작, 1 ~ 8, 9 = 보스
var row: int
## 이 노드에서 갈 수 있는 다음 노드들 (바로 아래층 노드만).
## ※ 거꾸로 가는 참조(이전 노드)는 두지 않는다. 서로 가리키면 RefCounted 가 메모리에서 안 풀린다
var next: Array[StageNode] = []
## 이미 실행(클리어)한 노드인지
var cleared := false


func _init(p_kind: Kind, p_column: int, p_row: int) -> void:
	kind = p_kind
	column = p_column
	row = p_row


## 다음 노드로 가는 길을 하나 잇는다. 이미 이어져 있으면 아무것도 안 한다.
## (이름이 connect 가 아닌 이유: connect 는 Godot 의 시그널 연결 함수라 이름이 겹친다)
func link_to(other: StageNode) -> void:
	if other not in next:
		next.append(other)


## other 로 바로 갈 수 있는지 (커서 이동·실행 가능 여부 판단용)
func can_go_to(other: StageNode) -> bool:
	return other in next


## 지도 위 위치. x = 열, y = 층
func cell() -> Vector2i:
	return Vector2i(column, row)


## 지도 가운데에서 몇 열 떨어져 있는지. 왼쪽이 음수 (4열이면 -1.5 ~ 1.5). 시작·보스는 항상 0
func x_offset() -> float:
	if kind == Kind.START or kind == Kind.BOSS:
		return 0.0
	return column - (StageGenerator.COLUMNS - 1) / 2.0


## 전투가 벌어지는 노드인지 (전투·엘리트·보스)
func is_battle() -> bool:
	return kind == Kind.BATTLE or kind == Kind.ELITE or kind == Kind.BOSS
