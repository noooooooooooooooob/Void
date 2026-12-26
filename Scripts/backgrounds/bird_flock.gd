@tool
class_name BirdFlock
extends Control
## 가끔 멀리 지나가는 새 떼. 배경 씬에 둔 순서가 곧 거리다 — 먼 산(Peaks) 앞 순서면 산 뒤 하늘을, 먼 구름 다음이면 산 앞을 난다.
## 같은 배경에 여러 개 두면 한 떼씩 번갈아 난다 (2026-12-25 사용자 결정: 산 뒤·산 앞 번갈아).
## 낮에만 날고, 비가 오면 새로 날아오르지 않는다. 시각과 비는 같은 배경의 BattleMood·Rain 에서 읽는다.
## 순수 그래픽이라 전투 시드를 쓰지 않는다. 설계 docs/superpowers/specs/2026-12-25-shrine-birds-and-ground-leaves-design.md

## 날갯짓 모양 (위 → 중간 → 아래 → 중간). 새의 몸 가운데에서 떨어진 픽셀
const FRAMES: Array = [
	[Vector2i(-1, -1), Vector2i(0, 0), Vector2i(1, -1)],
	[Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0)],
	[Vector2i(-1, 1), Vector2i(0, 0), Vector2i(1, 1)],
	[Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0)],
]
## 화면 밖에서 나오고 들어가는 여유 (그림 픽셀)
const MARGIN := 60.0

## 새의 색. 알파가 낮을수록 먼 산처럼 흐리다
@export var color := Color(0.27, 0.27, 0.38, 0.75)
## 한 떼의 새 수 (최소, 최대)
@export var count := Vector2i(5, 8)
## 나는 빠르기 (1초에 그림 픽셀)
@export_range(2.0, 80.0, 0.5) var speed := 9.0
## 앞 떼가 지나간 뒤 이 떼가 나올 때까지 쉬는 시간 (초, 최소~최대). 전투의 첫 떼는 그 절반쯤에 나온다
@export var every := Vector2(40, 80)
## 나는 높이 (그림 픽셀, 화면 위에서 최소~최대)
@export var height := Vector2(55, 100)
@export_group("나는 시각")
## 날기 시작하는 시각 (시, 0~24)
@export_range(0.0, 24.0, 0.1) var start_hour := 5.5
## 더는 날지 않는 시각 (시, 0~24)
@export_range(0.0, 24.0, 0.1) var end_hour := 19.0

## 지금 나는 새마다 (뒤로 처진 거리, 위아래, 날갯짓 시작). 비면 쉬는 중
var birds: Array[Vector3] = []
## 지금 이 떼의 차례인지 (번갈아 날기)
var my_turn := false
var _wait := 0.0
var _travel := 0.0
var _dir := 1.0
var _y := 0.0


func _ready() -> void:
	# 배경에서 맨 앞 순서의 떼가 먼저 난다
	if _flocks()[0] == self:
		start_turn(0.5)


func _process(delta: float) -> void:
	# 1. 쉬는 중: 날 수 있는 때만 시간이 간다
	if birds.is_empty():
		if not my_turn or not can_fly():
			return
		_wait -= delta
		if _wait <= 0.0:
			launch()
		return
	# 2. 나는 중: 맨 뒤 새까지 화면을 벗어나면 끝
	_travel += speed * delta
	if _travel > 640.0 + MARGIN * 2.0:
		birds.clear()
		pass_turn()
	queue_redraw()


## 이 떼의 차례를 시작한다. 쉬는 시간의 scale 배 뒤에 날아오른다
func start_turn(scale_by := 1.0) -> void:
	my_turn = true
	_wait = randf_range(every.x, every.y) * scale_by


## 다음 순서의 떼에게 차례를 넘긴다 (혼자면 자신에게)
func pass_turn() -> void:
	var all := _flocks()
	my_turn = false
	all[(all.find(self) + 1) % all.size()].start_turn()


## 같은 배경의 새 떼들 (순서대로)
func _flocks() -> Array[BirdFlock]:
	var out: Array[BirdFlock] = []
	for n in get_parent().get_children():
		if n is BirdFlock:
			out.append(n)
	return out


## 지금 새가 날아오를 수 있는지 (낮이고 비가 안 올 때)
func can_fly() -> bool:
	for n in get_parent().get_children():
		if n is BattleMood and AirParticles.hour_strength(n.time_of_day, start_hour, end_hour, 0.0) <= 0.0:
			return false
		if n is Rain and n.amount > 0.0:
			return false
	return true


## 새 떼 하나를 화면 밖에서 날려 보낸다
func launch() -> void:
	_travel = 0.0
	_dir = -1.0 if randf() < 0.5 else 1.0
	_y = randf_range(height.x, height.y)
	birds = formation(randi_range(count.x, count.y))


## 새 n 마리의 느슨한 V 자 대형. 맨 앞이 첫 번째
static func formation(n: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in n:
		var row := ceili(i / 2.0)
		var side := 1.0 if i % 2 == 1 else -1.0
		var loose := Vector2(randf_range(-1.5, 1.5), randf_range(-1.0, 1.0)) if i > 0 else Vector2.ZERO
		out.append(Vector3(row * 6.0 + loose.x, side * row * 2.5 + loose.y, randf() * 4.0))
	return out


func _draw() -> void:
	# 배경 그림(640×360)과 같은 픽셀 크기로 그린다
	var px := maxf(size.x / 640.0, size.y / 360.0)
	var wide := size.x / px
	for b in birds:
		var ahead := _travel - MARGIN - b.x
		var x := ahead if _dir > 0.0 else wide - ahead
		var y := _y + b.y + sin(_travel * 0.05 + b.z) * 2.0
		# 몇 번 치고 잠깐 미끄러지듯 난다
		var beat := _travel / speed * 5.0 + b.z
		var frame: Array = FRAMES[int(beat) % 4] if fposmod(beat, 16.0) < 11.0 else FRAMES[1]
		for p: Vector2i in frame:
			draw_rect(Rect2((Vector2(floorf(x), floorf(y)) + Vector2(p)) * px, Vector2.ONE * px), color)
