@tool
class_name GroundLeaves
extends Control
## 유닛이 움직이거나 맞을 때 발밑에서 튀어 오르는 바닥 낙엽. 배경 씬에서 격자판보다 앞 순서에 둔다.
## 잎은 모두 유닛 뒤에 그린다 — 앞에 그리면 몸에 묻은 핏자국처럼 보인다. 대신 발 양옆에서 바깥으로 튄다.
## 전투 화면이 그룹 ground_leaves 의 kick 을 부른다. 이 부품이 없는 배경에서는 아무 일도 없다.
## 잎은 떠올랐다가 흔들리며 내려앉고, 잠시 뒤 흐려져 사라진다. 순수 그래픽이라 전투 시드를 쓰지 않는다.
## 설계 docs/superpowers/specs/2026-12-25-shrine-birds-and-ground-leaves-design.md

const GROUP := &"ground_leaves"
## 잎을 끌어내리는 힘 (1초마다 줄어드는 속도, 그림 픽셀/초)
const GRAVITY := 70.0
## 흔들리며 내려오는 가장 빠른 속도 (1초에 그림 픽셀)
const FALL_MAX := 16.0
## 바닥에 놓여 있는 시간과 사라지는 시간 (초)
const REST := 1.5
const FADE := 1.0
## 한꺼번에 떠 있는 잎의 최대 수
const LIMIT := 90
## 도는 잎 모양 (그림 픽셀)
const SHAPES: Array = [
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, -1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, -1)],
	[Vector2i(1, 0), Vector2i(1, -1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)],
]

## 튀는 잎의 양 (0 = 없음). 2 = 사용자 결정 — 3 은 피격 때 피가 튄 것처럼 보인다
@export_range(0.0, 3.0, 0.05) var amount := 2.0
## 잎 색. 하나씩 무작위로 고른다
@export var colors := PackedColorArray([Color8(194, 56, 49), Color8(164, 45, 41), Color8(94, 23, 21)])
## 비가 셀 때 줄어드는 비율 (0 = 비와 상관없음). 젖은 잎은 덜 튄다
@export_range(0.0, 1.0, 0.01) var rain_cut := 0.6

## 잎 하나
class Leaf:
	var at: Vector2      ## 바닥 위 자리 (그림 픽셀)
	var speed: Vector2   ## 바닥 위 속도
	var up := 0.0        ## 떠 있는 높이
	var rise := 0.0      ## 올라가는 속도 (음수 = 내려옴)
	var spin := 0.0      ## 도는 모양이 바뀌는 때
	var rest := 0.0      ## 바닥에 놓인 뒤 지난 시간
	var color: Color

var leaves: Array[Leaf] = []


func _enter_tree() -> void:
	add_to_group(GROUP)


## 그림 픽셀 하나의 크기
func _px() -> float:
	return maxf(maxf(size.x / 640.0, size.y / 360.0), 0.01)


## at(전역 좌표, 발밑)에서 잎을 튀긴다. dir = 쏠리는 방향(길이 0 이면 사방으로), power = 세기 (1 = 걷기)
func kick(at: Vector2, dir: Vector2, power := 1.0) -> void:
	var wet := 0.0
	for n in get_parent().get_children():
		if n is Rain:
			wet = minf(n.amount / Rain.FULL_WET_AT, 1.0)
	var strength := power * (1.0 - rain_cut * wet)
	var foot := get_global_transform().affine_inverse() * at / _px()
	for i in roundi(7.0 * amount * strength):
		if leaves.size() >= LIMIT:
			break
		var l := Leaf.new()
		# 발 양옆 가운데 한쪽에서, 그쪽 바깥으로
		var side := -1.0 if randf() < 0.5 else 1.0
		l.at = foot + Vector2(side * randf_range(9.0, 24.0), randf_range(-4.0, 5.0))
		l.speed = Vector2(side * randf_range(8.0, 34.0), randf_range(-5.0, 5.0)) + dir * randf_range(4.0, 22.0) * strength
		l.rise = randf_range(24.0, 54.0) * sqrt(strength)
		l.spin = randf() * 4.0
		l.color = colors[randi() % colors.size()] if not colors.is_empty() else Color.WHITE
		leaves.append(l)
	queue_redraw()


func _process(delta: float) -> void:
	if leaves.is_empty():
		return
	for l in leaves:
		step(l, delta)
	leaves = leaves.filter(func(l: Leaf) -> bool: return l.rest < REST + FADE)
	queue_redraw()


## 잎 하나를 delta 초만큼 움직인다
static func step(l: Leaf, delta: float) -> void:
	if l.rest > 0.0:
		l.rest += delta
		return
	l.rise = maxf(l.rise - GRAVITY * delta, -FALL_MAX)
	l.up += l.rise * delta
	l.speed *= exp(-1.8 * delta)
	l.at += l.speed * delta
	l.spin += delta * 7.0
	# 내려올 때는 좌우로 흔들린다
	if l.rise < 0.0:
		l.at.x += sin(l.spin) * 8.0 * delta
	if l.up <= 0.0 and l.rise < 0.0:
		l.up = 0.0
		l.rest = maxf(delta, 0.001)


func _draw() -> void:
	var px := _px()
	for l in leaves:
		var c := l.color
		c.a *= clampf((REST + FADE - l.rest) / FADE, 0.0, 1.0)
		var o := (l.at - Vector2(0, l.up)).floor()
		for p: Vector2i in SHAPES[int(l.spin) % 4]:
			draw_rect(Rect2((o + Vector2(p)) * px, Vector2.ONE * px), c)
