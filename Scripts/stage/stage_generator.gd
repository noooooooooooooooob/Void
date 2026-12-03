class_name StageGenerator
extends RefCounted
## 슬레이 더 스파이어 방식으로 스테이지 지도를 만든다. 의뢰를 시작할 때마다 StageRun 이 부른다.
## 슬더스와 반대로 위(시작)에서 아래(보스)로 내려간다.
##
## 규칙 (설계 docs/superpowers/specs/2026-12-03-sts-map-design.md):
##   - 5열 × 8층 격자에 길을 5번 긋고, 길이 지나간 칸에만 방이 있다. 층마다 방 2개 이상
##   - 한 층 내려갈 때 왼쪽 아래·바로 아래·오른쪽 아래 중 하나. 길끼리 X 자로 엇갈리지 않는다
##   - 시작은 1층의 모든 방과, 8층의 모든 방은 보스와 이어진다
##   - 1층 전투, 5층 상점, 8층 휴식. 나머지 층은 비율대로 전투·이벤트·엘리트·휴식 (상점은 5층에만)

const COLUMNS := 5                ## 열 수
const FLOORS := 8                 ## 층 수 (시작·보스 빼고)
const PATHS := 5                  ## 길을 긋는 횟수
const SHOP_FLOOR := 5             ## 모두 상점인 층
const REST_FLOOR := 8             ## 모두 휴식인 층 (바로 위층에는 휴식이 안 나온다)
const SPECIAL_MIN_FLOOR := 4      ## 엘리트·휴식이 나오기 시작하는 층
const EVENT_RATIO := 0.22         ## 무작위 층의 이벤트 비율
const ELITE_RATIO := 0.12         ## 무작위 층의 엘리트 비율
const REST_RATIO := 0.10          ## 무작위 층의 휴식 비율 (남는 방은 전투)
const MIN_ROOMS_PER_FLOOR := 2    ## 층마다 있어야 하는 최소 방 수 (외길 방지)
const MAX_TRIES := 100            ## 길을 다시 긋는 최대 횟수 (사실상 몇 번 안에 통과)

var _rng := RandomNumberGenerator.new()


## seed_value: 같은 값이면 항상 같은 지도 (테스트용). 0 이면 매번 다른 지도.
func _init(seed_value: int = 0) -> void:
	if seed_value == 0:
		_rng.randomize()
	else:
		_rng.seed = seed_value


## 지도 한 장을 만든다.
## 돌려주는 배열: [0] = 시작, 그다음 1층부터 층 순서(같은 층은 왼쪽부터), 마지막 = 보스
func generate() -> Array[StageNode]:
	# 1. 길을 긋고, 길이 지나간 칸마다 방을 만든다 (종류는 일단 전투)
	var edges := _roll_edges()
	var rooms: Array[StageNode] = []
	var by_cell := {}
	for row in range(1, FLOORS + 1):
		for column in COLUMNS:
			var cell := Vector2i(column, row)
			if _is_used(cell, edges):
				var node := StageNode.new(StageNode.Kind.BATTLE, column, row)
				rooms.append(node)
				by_cell[cell] = node
	# 2. 방끼리 잇는다
	for edge in edges:
		by_cell[edge[0]].link_to(by_cell[edge[1]])
	# 3. 시작 → 1층 전부, 마지막 층 전부 → 보스
	var start := StageNode.new(StageNode.Kind.START, 0, 0)
	var boss := StageNode.new(StageNode.Kind.BOSS, 0, FLOORS + 1)
	for node in rooms:
		if node.row == 1:
			start.link_to(node)
		elif node.row == FLOORS:
			node.link_to(boss)
	# 4. 방 종류를 정하고 한 배열로 모은다
	_assign_kinds(rooms)
	var all: Array[StageNode] = [start]
	all.append_array(rooms)
	all.append(boss)
	return all


# --- 길 긋기 ---

## 모든 층에 방이 MIN_ROOMS_PER_FLOOR 개 이상이 될 때까지 길을 다시 긋는다.
## 돌려주는 사전의 키 = [출발 칸, 도착 칸] (겹치는 길은 하나로 합쳐진다). 칸은 Vector2i(열, 층)
func _roll_edges() -> Dictionary:
	for t in MAX_TRIES:
		var edges := {}
		var first_column := -1
		for i in PATHS:
			var column := _rng.randi_range(0, COLUMNS - 1)
			# 처음 두 길은 서로 다른 방에서 시작한다 (슬더스 규칙)
			while i == 1 and column == first_column:
				column = _rng.randi_range(0, COLUMNS - 1)
			if i == 0:
				first_column = column
			_draw_path(column, edges)
		if _enough_rooms(edges):
			return edges
	# 끝내 못 찾으면 열마다 곧은 길
	var straight := {}
	for column in COLUMNS:
		for row in range(1, FLOORS):
			straight[[Vector2i(column, row), Vector2i(column, row + 1)]] = true
	return straight


## 1층 column 열에서 마지막 층까지 길 하나를 그어 edges 에 넣는다
func _draw_path(column: int, edges: Dictionary) -> void:
	for row in range(1, FLOORS):
		var options: Array[int] = []
		for d in [-1, 0, 1]:
			var to: int = column + d
			if to < 0 or to >= COLUMNS:
				continue
			# 대각선은 반대 대각선이 이미 있으면 X 자가 되므로 뺀다. 바로 아래는 언제나 된다
			if d != 0 and edges.has([Vector2i(to, row), Vector2i(column, row + 1)]):
				continue
			options.append(to)
		var target: int = options[_rng.randi_range(0, options.size() - 1)]
		edges[[Vector2i(column, row), Vector2i(target, row + 1)]] = true
		column = target


## 길이 지나간 칸인지
func _is_used(cell: Vector2i, edges: Dictionary) -> bool:
	for edge in edges:
		if edge[0] == cell or edge[1] == cell:
			return true
	return false


## 모든 층에 방이 충분한지
func _enough_rooms(edges: Dictionary) -> bool:
	for row in range(1, FLOORS + 1):
		var count := 0
		for column in COLUMNS:
			if _is_used(Vector2i(column, row), edges):
				count += 1
		if count < MIN_ROOMS_PER_FLOOR:
			return false
	return true


# --- 종류 정하기 ---

## 고정 층은 정해진 종류로, 나머지 층은 비율만큼 휴식·엘리트·이벤트를 무작위 방에 놓는다.
## 슬더스처럼 위층부터 나눠 주면 엘리트·휴식이 처음 나올 수 있는 4층에 몰려서 바꿨다 (2026-12-03 사용자 결정)
func _assign_kinds(rooms: Array[StageNode]) -> void:
	# 1. 고정 층 (1층은 처음부터 전투). 나머지는 random 에 모은다
	var random: Array[StageNode] = []
	for node in rooms:
		if node.row == SHOP_FLOOR:
			node.kind = StageNode.Kind.SHOP
		elif node.row == REST_FLOOR:
			node.kind = StageNode.Kind.REST
		elif node.row > 1:
			random.append(node)
	# 2. 놓을 수 있는 층이 적은 종류부터, 규칙에 맞는 방 중 하나를 같은 확률로 골라 놓는다. 남은 방은 전투.
	#    휴식은 REST_FLOOR 바로 위층에 못 오므로 그 층에 엘리트 자리가 남아 엘리트는 항상 1개 이상이다
	for pair in [[StageNode.Kind.REST, REST_RATIO], [StageNode.Kind.ELITE, ELITE_RATIO], [StageNode.Kind.EVENT, EVENT_RATIO]]:
		for i in roundi(random.size() * pair[1]):
			var options := random.filter(func(n: StageNode): return n.kind == StageNode.Kind.BATTLE and _fits(n, pair[0], rooms))
			if options.is_empty():
				break
			options[_rng.randi_range(0, options.size() - 1)].kind = pair[0]


## node 를 kind(휴식·엘리트·이벤트)로 해도 되는지. 아직 안 정한 방은 전투라 걸리지 않는다
func _fits(node: StageNode, kind: StageNode.Kind, rooms: Array[StageNode]) -> bool:
	# 1. 층 제한: 엘리트·휴식은 SPECIAL_MIN_FLOOR 부터, 휴식 층 바로 위에는 휴식 없음
	if kind != StageNode.Kind.EVENT and node.row < SPECIAL_MIN_FLOOR:
		return false
	if kind == StageNode.Kind.REST and node.row == REST_FLOOR - 1:
		return false
	# 2. 엘리트·휴식은 연달아 나오지 않는다 (이벤트는 된다). 놓는 순서가 섞여 있어 위·아래층을 모두 본다
	if kind != StageNode.Kind.EVENT and node.next.any(func(n: StageNode): return n.kind == kind):
		return false
	for parent in rooms:
		if node not in parent.next:
			continue
		if kind != StageNode.Kind.EVENT and parent.kind == kind:
			return false
		# 3. 한 방에서 갈라지는 방끼리 같은 종류가 아니다
		for sibling in parent.next:
			if sibling != node and sibling.kind == kind:
				return false
	return true
