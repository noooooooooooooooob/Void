@tool
class_name BloodSpears
extends Node2D
## 흘린 피가 꼬챙이가 되어 날아가 박히는 이펙트 (2026-12-28, 광란 연출).
## 순서: 심장에서 핏줄기가 뿜어 나와 뭉침 → 길게 늘어나 굳음 → 떠서 겨눔 → 적 몸 가운데로 똑바로 날아가 한꺼번에 박힘 → 깨짐.
## 쓰는 법: 연출 씬 루트 바로 아래에 Scenes/performances/blood_spears.tscn 을 행위자 발밑(Home)에 놓고,
## 맞는 쪽 몸 가운데에 Marker2D 를 역시 루트 바로 아래에 두어 aim 에 넣는다 (둘 다 실제 칸 자리에 맞춰진다).
## AnimationPlayer 에 이 노드의 time 속성 트랙을 0초 = 0, 끝 = 끝 시각으로 넣으면 그 시각의 모습을 그린다.
## 모든 모습이 time 하나로 정해져서 히트스톱 때 같이 멈추고, 에디터에서 막대를 끌어도 그대로 보인다.
## hit·show_results 키는 hit_time 과 같은 시각에 둘 것.
## 꼬챙이 수 = 카드를 쓴 순간 잃은 HP 10%마다 하나 (1 ~ 10개, 사용자 결정).

## 꼬챙이가 가장 많을 때의 수
const MAX_COUNT := 10
## 그림 한 칸의 크기 (px)
const CELL := 96.0
## 그림 1픽셀의 크기 (64px 격자에 그려 2배로 키운 그림이라 2)
const DOT := 2.0
## 그림에 있는 각도들 (도, 오른쪽 아래로). 시트의 1~17줄
const ANGLES: Array[float] = [0.0, 4.0, 8.0, 12.0, 16.0, 20.0, 24.0, 28.0, 32.0, 36.0, 40.0, 44.0, 48.0, 52.0, 56.0, 60.0, 64.0]
## 피가 뿜어 나오는 자리 (움켜쥔 왼쪽 가슴, 발밑 기준)
const HEART := Vector2(2, -58)
## 꼬챙이 그림의 가운데에서 앞끝까지 (px)
const TIP := 42.0
## 몸에 파고드는 깊이 (꼬챙이 방향으로 px). 이만큼은 그리지 않는다
const BURIED := 14.0
const RED := Color8(255, 36, 57)
const DARK := Color8(182, 40, 51)

## 지금 시각 (초). 타임라인이 움직인다
@export var time := 0.0:
	set(v):
		time = v
		queue_redraw()
## 꼬챙이 그림 (96×96 칸, 12열 18줄: 0줄 뭉침 5장, 1~17줄 각도별 늘어남 3·굳음 1·완성 1·빛 2·깨짐 5)
@export var sheet: Texture2D
## 맞는 쪽 몸 가운데의 노드
@export var aim: NodePath
## 에디터에서 볼 때의 꼬챙이 수 (게임에서는 잃은 HP 로 정해짐)
@export_range(1, 10) var preview_count := 6:
	set(v):
		preview_count = v
		queue_redraw()

@export_group("시각 (초)")
## 심장에서 피가 튀기 시작
@export var spray_time := 0.09
## 첫 꼬챙이의 핏줄기가 솟기 시작
@export var form_time := 0.12
## 첫 꼬챙이와 마지막 꼬챙이의 시작 차이. 몇 개든 전체 길이는 같다
@export var form_span := 0.2
## 핏줄기가 다 모여 덩어리가 되는 데 걸리는 시간
@export var gather_time := 0.22
## 솟기 시작해서 다 굳을 때까지
@export var harden_time := 0.31
## 한꺼번에 날아가기 시작
@export var launch_time := 0.7
## 모두 몸에 박힘
@export var hit_time := 0.8
## 박힌 채 있다가 깨지기까지
@export var stay_time := 0.2
## 깨지는 그림 한 장의 길이
@export var break_frame_time := 0.05
## 박힌 뒤의 색 (곱함). 빨간 피해 숫자보다 튀지 않게 살짝 가라앉힌다
@export var landed_color := Color(0.78, 0.62, 0.66)


## 잃은 HP 비율(0~1)에 맞는 꼬챙이 수. 10%마다 하나 (카드의 단계 계산과 같게 내림)
static func count_for(missing: float) -> int:
	return clampi(1 + floori(missing * 10.0 + 0.00001), 1, MAX_COUNT)


## 지금 그릴 꼬챙이 수
func count() -> int:
	var perf := get_parent() as CardPerformance
	# 에디터에서는 CardPerformance 스크립트가 돌지 않아 값을 읽을 수 없다
	if perf == null or Engine.is_editor_hint() or perf.missing_hp < 0.0:
		return preview_count
	return count_for(perf.missing_hp)


## 맞는 쪽 몸 가운데 (이 노드 기준). aim 이 비면 앞쪽 적당한 자리
func aim_point() -> Vector2:
	var a := get_node_or_null(aim) as Node2D
	return to_local(a.global_position) if a else Vector2(190, -64)


## i 번째 꼬챙이의 핏줄기가 솟기 시작하는 시각
func born_at(i: int, n: int) -> float:
	return form_time + (form_span * i / (n - 1) if n > 1 else 0.0)


## i 번째 꼬챙이가 떠 있는 자리: 머리 위에 부채처럼. 많으면 안팎 두 겹
func hover(i: int, n: int) -> Vector2:
	var t := i / float(n - 1) * 2.0 - 1.0 if n > 1 else -0.25
	var angle := -PI / 2.0 + t * 1.4
	var r := (66.0 if i % 2 == 0 else 104.0) if n > 4 else (74.0 if i % 2 == 0 else 86.0)
	return Vector2(-20.0 + cos(angle) * r * 1.05, -80.0 + sin(angle) * r * 0.95)


## i 번째 꼬챙이 끝이 몸에 박히는 자리 (to = 맞는 쪽 몸 가운데). 가운데로 모이되 조금씩 어긋난다
func landing(i: int, n: int, to: Vector2) -> Vector2:
	var y := fposmod(i * 0.618 + 0.4, 1.0) * 28.0 - 14.0 if n > 1 else 0.0
	return to + Vector2(4.0 + _spread(i, n) * minf(4.0 + n * 1.6, 18.0), y)


# n 개 중 i 번째의 왼쪽(-1) ~ 오른쪽(1) 자리. 하나면 가운데
func _spread(i: int, n: int) -> float:
	return i / float(n - 1) * 2.0 - 1.0 if n > 1 else 0.0


## t 초에 i 번째 꼬챙이가 있는 자리와 방향. x·y = 그림 가운데 (이 노드 기준), z = 각도 (도).
## 떠 있던 자리에서 박힐 자리까지 일직선으로 날아가고 각도는 바뀌지 않는다
func spear_pose(i: int, n: int, t: float, to: Vector2) -> Vector3:
	var home := hover(i, n)
	var dir := home.direction_to(landing(i, n, to))
	var degrees := rad_to_deg(dir.angle())
	# 떠 있는 동안 살짝 출렁이다 쏘기 직전에 멎으며 뒤로 당긴다
	var pull := clampf((t - launch_time + 0.08) / 0.08, 0.0, 1.0)
	var from := home - dir * 14.0 * pull
	if t < launch_time:
		return Vector3(from.x, from.y + sin(t * 6.0 + i * 1.7) * 2.0 * (1.0 - pull), degrees)
	var k := clampf((t - launch_time) / maxf(hit_time - launch_time, 0.001), 0.0, 1.0)
	var p := from.lerp(landing(i, n, to) - dir * (TIP - BURIED), k * k)
	return Vector3(p.x, p.y, degrees)


func _draw() -> void:
	if sheet == null:
		return
	var n := count()
	var to := aim_point()
	_draw_spray(n)
	for i in n:
		_draw_spear(i, n, to)


# 심장에서 사방으로 튀는 핏방울
func _draw_spray(n: int) -> void:
	for i in 8 + n * 2:
		var u := (time - spray_time - _rand(i, 3) * 0.08) / 0.24
		if u < 0.0 or u >= 1.0:
			continue
		var v := Vector2.from_angle(_rand(i, 4) * TAU) * lerpf(26.0, 62.0, _rand(i, 5))
		# 지나온 자리를 이어 꼬리가 가는 줄기로 그린다 (꼬리부터, 머리가 위에)
		for k in range(8, -1, -1):
			var w := maxf(u - k * 0.03, 0.0)
			var p := HEART + v * (1.0 - (1.0 - w) * (1.0 - w)) + Vector2(0, 34.0 * w * w)
			_blob(p, 2 if k < 3 and u < 0.5 else 1, RED if k < 5 and u < 0.6 else DARK)


func _draw_spear(i: int, n: int, to: Vector2) -> void:
	var u := time - born_at(i, n)
	if u < 0.0:
		return
	var home := hover(i, n)
	# 1. 심장에서 핏줄기가 뿜어 나와 덩어리로 모인다
	if u < gather_time:
		_draw_stream(i, n, home, u / gather_time)
		return
	var pose := spear_pose(i, n, time, to)
	var p := Vector2(pose.x, pose.y)
	var dir := Vector2.from_angle(deg_to_rad(pose.z))
	var row := _row(pose.z)
	# 2. 덩어리가 적 쪽으로 길게 늘어난다
	if u < harden_time:
		_cell(p, row, mini(int((u - gather_time) / (harden_time - gather_time) * 3.0), 2))
		return
	# 날아가는 꼬리. 박히는 순간(히트스톱으로 멈춘 장)까지 남긴다
	if time > launch_time and time < hit_time + 0.03:
		for k in 5:
			draw_line(p - dir * (20.0 + k * 12.0), p - dir * (32.0 + k * 12.0), Color(RED, 0.6 - k * 0.11), DOT)
	# 3. 굳는 순간 하얗게, 이어서 빛이 훑고 지나감. hit 키의 히트스톱에 멈춘 장부터는 박힌 모습이어야 해서 조금 먼저 넘긴다
	if time < hit_time - 0.002:
		var q := u - harden_time
		_cell(p, row, 3 if q < 0.045 else 5 if q > 0.07 and q < 0.11 else 6 if q >= 0.11 and q < 0.15 else 4)
		return
	# 4. 몸에 박혀 있음: 몸속에 들어간 끝은 잘라 내고, 박힌 자리에 피가 튄다
	var wound := landing(i, n, to)
	var age := maxf(time - hit_time, 0.0)
	_draw_splash(i, wound, age)
	if age < stay_time:
		# 박히는 순간 부르르 떨린다
		var shake := Vector2(sin(age * 110.0 + i) * 3.0 * clampf(1.0 - age / 0.1, 0.0, 1.0), 0.0)
		_cell(p + shake, row, 4, Color.WHITE.lerp(landed_color, clampf(age / 0.06, 0.0, 1.0)), wound.x)
		return
	# 5. 깨짐: 많을 때는 하나 걸러 하나만 조각을 끝까지 날리고 첫 장의 흰 조각은 건너뛴다 (적이 조각에 다 가려지지 않게)
	var f := int((age - stay_time) / break_frame_time)
	if f < 5 and (f == 0 or n <= 4 or i % 2 == 0):
		_cell(p, row, 7 + (maxi(f, 1) if n > 4 else f), landed_color)


# 박힌 자리에서 튀는 핏방울
func _draw_splash(i: int, wound: Vector2, age: float) -> void:
	var u := age / 0.22
	if u >= 1.0:
		return
	for k in 5:
		var x := (k - 2) * 9.0 * (0.4 + _rand(i * 7 + k, 9)) * u
		_dot(wound + Vector2(x, -26.0 * (0.4 + _rand(i * 7 + k, 10)) * sin(u * PI)), RED if u < 0.6 else DARK, 2 if u < 0.4 else 1, 2 if u < 0.4 else 1)


# 이어진 핏줄기 하나 (k = 0~1). 앞머리가 먼저 올라가고 꼬리가 몸에서 떨어져 따라간다
func _draw_stream(i: int, n: int, to: Vector2, k: float) -> void:
	var from := HEART + Vector2((_rand(i, 6) - 0.5) * 12.0, (_rand(i, 7) - 0.5) * 14.0)
	# 옆으로 뿜어 나와 휘어 올라간다 (얼굴을 가로지르지 않게)
	var side := -1.0 if to.x < -14.0 or (absf(to.x + 14.0) < 6.0 and i % 2 == 0) else 1.0
	var mid := Vector2(side * lerpf(58.0, 88.0, _rand(i, 8)), -58.0)
	var head := smoothstep(0.0, 0.6, k)
	var tail := smoothstep(0.4, 1.0, k)
	const STEPS := 60
	for s in STEPS + 1:
		var f := s / float(STEPS)
		if f < tail or f > head:
			continue
		var p := from.lerp(mid, f).lerp(mid.lerp(to, f), f)
		p.x += sin(f * 9.0 - time * 22.0 + i) * 3.0
		# 앞머리 쪽이 굵고 꼬리로 갈수록 가늘고 어둡다 (둥근 붓이라 모서리가 안 생긴다)
		var near := clampf((f - tail) / maxf(head - tail, 0.01), 0.0, 1.0)
		_blob(p, 1 + int(2.9 * near), RED if near > 0.35 else DARK)
	# 앞머리가 닿은 뒤로 덩어리가 점점 커진다
	if k > 0.5:
		_cell(to, 0, mini(int((k - 0.5) * 10.0), 4))


# 시트의 한 칸을 p 가운데에 그린다. cut_x 오른쪽은 몸속이라 그리지 않는다
func _cell(p: Vector2, row: int, col: int, tint := Color.WHITE, cut_x := INF) -> void:
	var at := _snap(p) - Vector2(CELL, CELL) / 2.0
	var w := minf(CELL, _snap(Vector2(cut_x, 0)).x - at.x) if cut_x != INF else CELL
	if w > 0.0:
		draw_texture_rect_region(sheet, Rect2(at, Vector2(w, CELL)), Rect2(col * CELL, row * CELL, w, CELL), tint)


# 그림 픽셀 크기의 네모 (w × h 픽셀)
func _dot(p: Vector2, color: Color, w := 1, h := 1) -> void:
	draw_rect(Rect2(_snap(p), Vector2(w, h) * DOT), color)


# p 가운데의 둥근 점 (3픽셀 이상이면 네 귀퉁이를 뺀다)
func _blob(p: Vector2, w: int, color: Color) -> void:
	var at := p - Vector2.ONE * floorf(w / 2.0) * DOT
	if w < 3:
		_dot(at, color, w, w)
		return
	_dot(at + Vector2(DOT, 0), color, w - 2, w)
	_dot(at + Vector2(0, DOT), color, w, w - 2)


# 그림 픽셀 격자에 맞춘다
func _snap(p: Vector2) -> Vector2:
	return (p / DOT).round() * DOT


# 가장 가까운 각도의 줄
func _row(degrees: float) -> int:
	var best := 0
	for i in ANGLES.size():
		if absf(degrees - ANGLES[i]) < absf(degrees - ANGLES[best]):
			best = i
	return best + 1


# 늘 같은 무작위 값 0~1 (막대를 앞뒤로 끌어도 모습이 같게)
func _rand(i: int, salt: int) -> float:
	return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.5453, 1.0)
