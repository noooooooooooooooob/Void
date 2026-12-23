class_name StageProgress
extends RefCounted
## 공허 지도 위에서 지금 어디인지와 등불·잠식·정화를 기억하는 순수 로직.
## StageRun(자동 로드)이 하나 가지고 있고, StageMap 화면이 이걸 보고 그린다.
##
## 흐름: 입구에서 출발 → route_to() 로 길을 찾아 step() 으로 한 칸씩
##       → 멈춘 칸이 전투·상점·이벤트·휴식이면 enter() → 끝나면 complete()
##       → 결정은 수호자를 이긴 뒤 purify() → 공허핵을 끝내면 is_finished()

## 이 지도의 모든 칸 (StageGenerator.generate() 결과)
var nodes: Array[StageNode] = []
## 지금 서 있는 칸의 번호 / 바로 앞에 있던 칸의 번호 (물러날 때 돌아갈 곳)
var at := 0
var previous := 0
## 폐촌처럼 지형이 드러난 지도에서도 미해결 칸을 통과할 수는 없다.
var charted := false
## 지금 실행 중인 칸 (전투·이벤트·상점 화면에 들어가 있는 동안). 없으면 null
var entering: StageNode = null
## 남은 등불
var lamp := 0
## 잠식: 등불 없이 걸은 칸 수
var erosion := 0

var _purified := {}  # 정화한 구역 {구역: true}
var _seen := {}  # 가까이 가서 무엇인지 본 칸 {번호: true}


## p_nodes: 지도. start_lamp: 시작 등불
func _init(p_nodes: Array[StageNode], start_lamp: int) -> void:
	nodes = p_nodes
	lamp = start_lamp
	for i in nodes.size():
		if nodes[i].kind == StageNode.Kind.START:
			at = i
	previous = at
	nodes[at].cleared = true  # 입구는 처음부터 지나온 칸
	_look_around()


## 지금 서 있는 칸
func current() -> StageNode:
	return nodes[at]


## 그 구역을 정화했는지
func is_purified(zone: String) -> bool:
	return _purified.has(zone)


## 무엇이 있는지 보이는 칸인지. 결정·공허핵은 처음부터, 정화한 구역은 전부 보인다
func is_known(i: int) -> bool:
	if charted:
		return true
	return _seen.has(i) or is_purified(nodes[i].zone) or nodes[i].kind in [StageNode.Kind.CRYSTAL, StageNode.Kind.BOSS]


## 그 칸에 들어설 때 드는 등불. 정화한 구역은 공짜
func lamp_cost(i: int) -> int:
	return 0 if is_purified(nodes[i].zone) else 1


## 등불이 가장 적게 드는 길 (지금 칸은 빼고 target 까지, 번호 목록). 갈 수 없으면 빈 배열.
## 중간에는 이미 아는, 지나갈 수 있는 칸만 밟는다
func route_to(target: int) -> Array[int]:
	var path: Array[int] = []
	if target == at or not is_known(target):
		return path
	var best := {at: 0.0}
	var came := {}
	var queue: Array[int] = [at]
	while not queue.is_empty():
		queue.sort_custom(func(a: int, b: int) -> bool: return best[a] < best[b])
		var i: int = queue.pop_front()
		if i == target:
			break
		if i != at and not (nodes[i].is_open() and is_known(i)):
			continue
		for j in nodes[i].links:
			# 등불이 같으면 짧은 길이 이기게 한 칸마다 조금 더한다
			var cost: float = best[i] + lamp_cost(j) + 0.01
			if is_known(j) and cost < best.get(j, INF) - 0.000001:
				best[j] = cost
				came[j] = i
				if j not in queue:
					queue.append(j)
	if not came.has(target):
		return path
	var back := target
	while back != at:
		path.push_front(back)
		back = came[back]
	return path


## 지금 갈 수 있는 칸의 번호들
func reachable() -> Array[int]:
	var out: Array[int] = []
	for i in nodes.size():
		if not route_to(i).is_empty():
			out.append(i)
	return out


## 이웃 칸으로 한 걸음. 등불이 없으면 대신 잠식이 오른다
func step(i: int) -> void:
	previous = at
	at = i
	if lamp_cost(i) > 0:
		if lamp > 0:
			lamp -= 1
		else:
			erosion += 1
	_look_around()


## 바로 앞 칸으로 물러난다. 쓴 등불은 돌아오지 않는다
func retreat() -> void:
	at = previous


## 지금 칸의 실행을 시작하고 그 칸을 돌려준다. 이미 끝낸 칸이면 null
func enter() -> StageNode:
	entering = null if current().is_open() else current()
	return entering


## 실행 중인 칸을 끝낸다. 결정은 수호자만 이긴 것이고, 정화해야 끝난다
func complete() -> void:
	if entering == null:
		return
	at = nodes.find(entering)
	if entering.kind == StageNode.Kind.CRYSTAL:
		entering.guardian_beaten = true
	else:
		entering.cleared = true
	entering = null


## 지금 칸의 결정을 정화할 수 있는지 (수호자를 이겼고 아직 정화하지 않음)
func can_purify() -> bool:
	return current().kind == StageNode.Kind.CRYSTAL and current().guardian_beaten and not current().cleared


## 그 구역에 남은 전투·엘리트 수 (정화하면 사라진다)
func battles_left(zone: String) -> int:
	return _battles_in(zone).size()


## 지금 칸의 결정을 정화한다: 등불이 lamp_gain 차고, 구역의 남은 전투·엘리트가 사라진다
func purify(lamp_gain: int) -> void:
	if not can_purify():
		return
	var zone := current().zone
	for node in _battles_in(zone):
		node.cleared = true
	_purified[zone] = true
	current().cleared = true
	lamp += lamp_gain


## 공허핵까지 끝냈는지 (= 의뢰 성공)
func is_finished() -> bool:
	return nodes.any(func(n: StageNode): return n.kind == StageNode.Kind.BOSS and n.cleared)


func _battles_in(zone: String) -> Array[StageNode]:
	return nodes.filter(func(n: StageNode):
		return n.zone == zone and not n.cleared and n.kind in [StageNode.Kind.BATTLE, StageNode.Kind.ELITE])


# 지금 칸과 이웃 칸을 본 것으로 한다
func _look_around() -> void:
	_seen[at] = true
	for i in current().links:
		_seen[i] = true
