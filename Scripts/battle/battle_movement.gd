class_name BattleMovement
extends RefCounted
## 전투 중 격자 이동 규칙. Battle 이 하나 가지고 있고, Battle.move_unit / path_length 가 이것을 부른다.
## (battle.gd 가 길어져서 이동만 따로 떼어 낸 파일 — 2026-11-04)
##
## 규칙 (설계 문서 3.7, CLAUDE.md):
## - 자기 차례에 이동속도만큼 칸을 움직일 수 있다 (남은 이동력 = BattleUnit.move_left).
## - 자기 편 격자 안에서만 움직인다. 격자 크기는 전투마다 다르다 (Battle.in_grid).
## - 상하좌우 한 칸 = 1. 대각선 이동은 없다.
## - 다른 살아 있는 유닛이 있는 칸은 들어가거나 지나갈 수 없다 (같은 편 격자만 해당 — 적은 다른 격자에 있다).
## - 카드 사용 전후로 나눠서 움직일 수 있고, 남은 이동력은 차례가 끝나면 사라진다(차례 시작 때 다시 채움).

## 상하좌우 네 방향
const _DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

## 이 이동 규칙이 속한 전투. Battle 이 이 객체를 들고 있으므로 거꾸로는 약한 참조(WeakRef)로 둔다 —
## 서로 강하게 붙잡으면 RefCounted 가 메모리에서 풀리지 않는다 (코드 리뷰 2026-11-17).
var battle:
	get:
		return _battle.get_ref() if _battle else null
var _battle: WeakRef


func _init(owner_battle) -> void:
	_battle = weakref(owner_battle)


## u 가 지금 칸에서 to 까지 가는 가장 짧은 길의 칸 수. 갈 수 없으면 −1. 제자리는 0.
## 다른 살아 있는 유닛이 있는 칸은 지나갈 수 없다 (너비 우선 탐색).
func path_length(u: BattleUnit, to: Vector2i) -> int:
	if not battle.in_grid(u.side, to):
		return -1
	if to == u.cell:
		return 0
	if _blocked(u, to):
		return -1
	var dist := {u.cell: 0}
	var queue: Array[Vector2i] = [u.cell]
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		for d in _DIRS:
			var next := cur + d
			if dist.has(next) or not battle.in_grid(u.side, next) or _blocked(u, next):
				continue
			dist[next] = dist[cur] + 1
			if next == to:
				return dist[next]
			queue.append(next)
	return -1


## u 를 to 로 옮긴다. 갈 수 있고 남은 이동력이 충분하면 옮기고 이동력을 깎은 뒤 UNIT_MOVED 발행(amount = 칸 수).
## 반환: 옮겼으면 true. 못 옮기면 아무것도 바뀌지 않는다.
func move(u: BattleUnit, to: Vector2i) -> bool:
	if not u.alive:
		return false
	var steps := path_length(u, to)
	if steps <= 0 or steps > u.move_left:
		return false
	u.cell = to
	u.move_left -= steps
	battle.events.emit(BattleEvent.make(BattleTypes.Event.UNIT_MOVED, u, null, steps))
	return true


## 카드 효과로 u 를 to 로 옮긴다 (끌어오기 등). 이동력을 쓰지 않고, 길이 막혀 있어도 도착 칸만 비어 있으면 된다.
## 움직였으면 UNIT_MOVED 를 내고 true. 제자리이거나 칸이 차 있거나 격자 밖이면 아무것도 바뀌지 않는다.
func force_move(u: BattleUnit, to: Vector2i) -> bool:
	if not can_force_move(u, to):
		return false
	var steps: int = absi(to.x - u.cell.x) + absi(to.y - u.cell.y)
	u.cell = to
	battle.events.emit(BattleEvent.make(BattleTypes.Event.UNIT_MOVED, u, null, steps))
	return true


## 카드 효과로 u 를 to 로 옮길 수 있는지 (살아 있고, 격자 안의 빈 칸)
func can_force_move(u: BattleUnit, to: Vector2i) -> bool:
	return u.alive and to != u.cell and battle.in_grid(u.side, to) and not _blocked(u, to)


## 덮치기로 갈 수 있는 칸들: 지금 칸(0칸) 포함, 가장 짧은 길이 max_steps 이하인 내 진영 칸.
## 길 규칙은 path_length 와 같다 (상하좌우, 다른 살아 있는 같은 편 유닛 칸은 지나갈 수 없음). 이동력은 보지 않는다.
func dash_cells(u: BattleUnit, max_steps: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not u.alive:
		return out
	var dist := {u.cell: 0}
	var queue: Array[Vector2i] = [u.cell]
	out.append(u.cell)
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		if dist[cur] >= max_steps:
			continue
		for d in _DIRS:
			var next := cur + d
			if dist.has(next) or not battle.in_grid(u.side, next) or _blocked(u, next):
				continue
			dist[next] = dist[cur] + 1
			out.append(next)
			queue.append(next)
	return out


## 덮치기 이동: u 를 to 로 옮긴다 (이동력 안 씀). to 가 dash_cells 안이어야 한다.
## 반환: 옮긴 칸 수(가장 짧은 길, 제자리 0), 갈 수 없으면 −1. 1칸 이상 옮겼으면 UNIT_MOVED(amount = 칸 수).
func dash(u: BattleUnit, to: Vector2i, max_steps: int) -> int:
	if not dash_cells(u, max_steps).has(to):
		return -1
	var steps := path_length(u, to)
	if steps <= 0:
		return 0
	u.cell = to
	battle.events.emit(BattleEvent.make(BattleTypes.Event.UNIT_MOVED, u, null, steps))
	return steps


## 그 칸에 u 말고 다른 살아 있는 같은 편 유닛이 있는지
func _blocked(u: BattleUnit, cell: Vector2i) -> bool:
	var other: BattleUnit = battle.unit_at(u.side, cell)
	return other != null and other != u
