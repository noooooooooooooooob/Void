@tool
class_name BloodShot
extends Node2D
## 심장으로 피를 모았다가 하늘로 쏘아 올리는 이펙트 (홍연 궁극기, 2026-12-28).
## 꼬리 줄기들이 휘어 들어와 심장에 모이고 → 손끝이 번쩍하며 가는 피 두 가닥이 꼬이며 하늘로 → 끊어지며 사라진다.
## 쓰는 법: 연출 씬 루트 바로 아래, Actor 다음 순서에 행위자 발밑(Home)과 같은 자리로 놓고 time 속성 트랙을 0초 = 0 … 로 넣는다.

## 그림 1픽셀의 크기 (640×360 격자)
const DOT := 3.0
## 모이는 줄기 수
const STREAMS := 18
## 어두운 색 → 밝은 색
const COLORS: Array[Color] = [Color8(60, 4, 14), Color8(128, 12, 32), Color8(206, 24, 48), Color8(255, 60, 74), Color8(255, 226, 214)]

## 지금 시각 (초). 타임라인이 움직인다
@export var time := 0.0:
	set(v):
		time = v
		queue_redraw()
## 피가 모이는 자리 (움켜쥔 가슴, 발밑 기준)
@export var heart := Vector2(-1.5, -87)
## 손끝 자리 (쏘는 순간의 장, 발밑 기준)
@export var tip := Vector2(-2.8, -171)
@export_group("시각 (초)")
## 모이기 시작
@export var gather_time := 0.3
## 다 모임
@export var gathered_time := 0.92
## 하늘로 쏨
@export var shoot_time := 1.42
## 쏜 피가 다 사라지기까지
@export var shot_length := 0.75


func _draw() -> void:
	if time > gather_time and time < gathered_time:
		_draw_streams((time - gather_time) / (gathered_time - gather_time))
	var u := time - shoot_time
	if u >= 0.0 and u < shot_length:
		_draw_shot(u)
		if u < 0.13:
			_draw_flash(u)


# 심장으로 휘어 들어오는 줄기들 (u = 0~1). 머리가 굵고 밝고 꼬리로 갈수록 가늘고 어둡다
func _draw_streams(u: float) -> void:
	for i in STREAMS:
		var p := u * 1.45 - _rand(i, 2) * 0.45
		if p <= 0.0 or p >= 1.1:
			continue
		var wide: float = [0.7, 0.9, 1.3][i % 3] * minf(1.0, p * 3.0)
		var hot := 4 if p > 0.7 else 3
		var last := Vector2.INF
		# 꼬리부터 그려 머리가 위에 오게
		for s in range(40, -1, -1):
			var k := s / 40.0
			var at := minf(1.0, p - (0.1 + 0.2 * minf(p, 1.0)) * k)
			if at < 0.0:
				continue
			var r := (1.0 - pow(at, 2.2)) * 62.0 * lerpf(0.5, 1.0, _rand(i, 1)) + 2.0
			var a := TAU * i / STREAMS + pow(1.0 - at, 1.3) * 1.2 * lerpf(0.6, 1.2, _rand(i, 3))
			var q := (heart / DOT + Vector2(cos(a) * r, sin(a) * r * 0.85)).round()
			if q == last:
				continue
			last = q
			_blob(q, wide * pow(sin(PI * minf(1.0, 0.5 + k * 0.5)), 0.8), COLORS[maxi(0, hot - int(k * 2.6))])


# 하늘로 솟는 피 두 가닥 (u = 쏜 뒤 지난 초). 서로 꼬이며 올라가다 아래부터 끊어진다
func _draw_shot(u: float) -> void:
	var from := (tip / DOT).round()
	var top := from.y - u * 5200.0
	var bottom := from.y - maxf(0.0, u - 0.16) * 620.0
	# 화면 위 끝까지만 (발에서 화면 위까지는 360칸보다 짧다)
	for y in range(int(maxf(top, -360.0)), int(bottom)):
		if u > 0.22 and _noise(y) < 0.3 + (u - 0.22):
			continue
		var up := from.y - y
		var wide := minf(3.2, 0.6 + u * 16.0) * minf(1.0, up / 40.0 + 0.15)
		var turn := up * 0.075 - time * 30.0
		for side: float in [1.0, -1.0]:
			# 앞으로 돌아 나온 가닥이 밝고 굵다
			var front := cos(turn) * side > 0.0
			_dot(Vector2(roundf(from.x + side * wide * sin(turn)), y), 2 if front and u < 0.3 else 1, COLORS[3 if front else 1])
		if u < 0.12:
			_dot(Vector2(from.x, y), 1, COLORS[4])


# 손끝에서 여덟 갈래로 번쩍
func _draw_flash(u: float) -> void:
	for i in 8:
		var a := TAU * i / 8.0
		for r in range(int(3.0 + u * 40.0), int(9.0 + u * 130.0)):
			_dot((tip / DOT + Vector2(cos(a) * r, sin(a) * r * 0.7)).round(), 1, COLORS[4 if u < 0.07 else 3])


# w × 1 칸 (at = 격자 칸)
func _dot(at: Vector2, w: int, color: Color) -> void:
	draw_rect(Rect2(at * DOT, Vector2(w, 1) * DOT), color)


# 둥근 점 (at = 가운데 격자 칸, r = 반지름 칸)
func _blob(at: Vector2, r: float, color: Color) -> void:
	if r < 1.0:
		_dot(at, 1, color)
		return
	# 가운데 가로줄 + 가운데 세로줄 = 네 귀퉁이가 빠진 3×3
	draw_rect(Rect2((at - Vector2(1, 0)) * DOT, Vector2(3, 1) * DOT), color)
	draw_rect(Rect2((at - Vector2(0, 1)) * DOT, Vector2(1, 3) * DOT), color)


# 끊어지는 자리: 여러 칸이 한 덩어리로 없어지게 부드러운 무작위 값
func _noise(y: int) -> float:
	var f := y / 7.0
	return lerpf(_rand(floori(f), 9), _rand(floori(f) + 1, 9), smoothstep(0.0, 1.0, f - floorf(f)))


# 늘 같은 무작위 값 0~1
func _rand(i: int, salt: int) -> float:
	return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.5453, 1.0)
