class_name StageGenerator
extends RefCounted
## 큰 칸 공허 지도(육각 25칸)를 만든다. 의뢰를 시작할 때마다 StageRun 이 부른다.
##
## 규칙 (설계 docs/superpowers/specs/2026-12-15-topdown-office-big-cell-map-design.md):
##   - 칸 모양과 입구·결정 3개·공허핵 자리는 항상 같고, 나머지 칸의 종류는 판마다 섞는다
##   - 공허핵 둘레 6칸은 전투·엘리트끼리만 섞어서 항상 핵을 막는다
##   - 칸마다 가장 가까운 결정의 구역에 든다 (공허핵은 구역 없음)
##   - 전투 칸마다 의뢰의 날씨 목록에서 하나를 뽑아 둔다 (물러났다 와도 같은 날씨, 2026-12-27)

const K := StageNode.Kind

## 섞기 전 배치 {육각 좌표: 종류}. 여기 적힌 칸이 지도 전부
const LAYOUT := {
	Vector2i(0, -2): K.EVENT, Vector2i(1, -2): K.CRYSTAL, Vector2i(2, -2): K.LOOT,
	Vector2i(-1, -1): K.REST, Vector2i(0, -1): K.BATTLE, Vector2i(1, -1): K.ELITE, Vector2i(2, -1): K.SHOP,
	Vector2i(-2, 0): K.LOOT, Vector2i(-1, 0): K.ELITE, Vector2i(0, 0): K.BOSS, Vector2i(1, 0): K.BATTLE, Vector2i(2, 0): K.REST,
	Vector2i(-3, 1): K.CRYSTAL, Vector2i(-2, 1): K.SHOP, Vector2i(-1, 1): K.BATTLE, Vector2i(0, 1): K.BATTLE,
	Vector2i(1, 1): K.EVENT, Vector2i(2, 1): K.CRYSTAL,
	Vector2i(-3, 2): K.EVENT, Vector2i(-2, 2): K.BATTLE, Vector2i(-1, 2): K.LOOT, Vector2i(0, 2): K.BATTLE, Vector2i(1, 2): K.LOOT,
	Vector2i(-2, 3): K.START, Vector2i(-1, 3): K.REST,
}
## 결정이 있는 칸과 그 구역 이름 (CrystalData.zone 과 같은 이름)
const CRYSTAL_CELLS := {Vector2i(1, -2): "north", Vector2i(-3, 1): "west", Vector2i(2, 1): "east"}
## 육각형의 이웃 여섯 방향
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, -1)]
## 자리가 고정된 종류 (섞지 않는다)
const FIXED_KINDS := [K.START, K.CRYSTAL, K.BOSS]

var _rng := RandomNumberGenerator.new()


## seed_value: 같은 값이면 항상 같은 지도 (테스트용). 0 이면 매번 다른 지도.
func _init(seed_value: int = 0) -> void:
	if seed_value == 0:
		_rng.randomize()
	else:
		_rng.seed = seed_value


## 지도 한 장을 만든다. 순서는 LAYOUT 에 적힌 순서.
## weathers = 이 의뢰에 나올 수 있는 날씨 (비면 날씨 없음)
func generate(weathers: Array[WeatherData] = []) -> Array[StageNode]:
	# 1. 칸을 만들고 이웃끼리 잇는다
	var nodes: Array[StageNode] = []
	var index := {}
	for cell: Vector2i in LAYOUT:
		index[cell] = nodes.size()
		nodes.append(StageNode.new(LAYOUT[cell], cell))
	for node in nodes:
		node.zone = _zone_of(node)
		node.guard = node.cell in DIRS
		for dir in DIRS:
			if index.has(node.cell + dir):
				node.links.append(index[node.cell + dir])
	# 2. 종류를 섞는다: 핵 둘레끼리, 나머지끼리
	_shuffle_kinds(nodes.filter(func(n: StageNode): return n.guard))
	_shuffle_kinds(nodes.filter(func(n: StageNode): return not n.guard and n.kind not in FIXED_KINDS))
	# 3. 버려진 짐의 절반은 등불, 절반은 공허 조각
	var lamp := _rng.randi_range(0, 1) == 0
	for node in nodes:
		if node.kind == K.LOOT:
			node.gives_lamp = lamp
			lamp = not lamp
	# 4. 전투 칸의 날씨. 맨 끝에 뽑아야 같은 시드의 칸 배치가 날씨 목록과 상관없이 같다
	if not weathers.is_empty():
		for node in nodes:
			if node.is_battle():
				node.weather = weathers[_rng.randi_range(0, weathers.size() - 1)]
	return nodes


## 가장 가까운 결정의 구역. 거리가 같으면 CRYSTAL_CELLS 에 먼저 적힌 쪽
func _zone_of(node: StageNode) -> String:
	if node.kind == K.BOSS:
		return ""
	var best := ""
	var best_distance := INF
	for cell: Vector2i in CRYSTAL_CELLS:
		var distance := node.unit_position().distance_to(StageNode.new(K.CRYSTAL, cell).unit_position())
		# 소수 오차로 같은 거리가 뒤집히지 않게 조금 여유를 둔다
		if distance < best_distance - 0.0001:
			best = CRYSTAL_CELLS[cell]
			best_distance = distance
	return best


## 주어진 칸들끼리 종류를 섞는다 (Array.shuffle 은 시드를 못 써서 직접 섞음)
func _shuffle_kinds(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var kind: StageNode.Kind = list[i].kind
		list[i].kind = list[j].kind
		list[j].kind = kind
