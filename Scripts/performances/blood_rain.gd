@tool
class_name BloodRain
extends Node2D
## 핏빛 비 (홍연 궁극기, 설계 docs/superpowers/specs/2026-12-28-hongyeon-blood-rain-performance-design.md).
## 흑백 → 핏방울이 투둑투둑 점점 잦게 → 빗줄기 → 폭우 → 옅은 비. 바닥에 핏물이 차오르고 화면에 붉은 기가 돈다.
##
## 쓰는 법: 연출 씬 루트 바로 아래, **Actor 다음 순서**에 행위자 발밑(Home)과 같은 자리로 놓고 time 속성 트랙을 0초 = 0 … 로 넣는다.
## 모든 모습이 time 하나로 정해져서 히트스톱 때 같이 멈춘다. 연출 씬의 stay 에 이 노드를 넣으면 연출이 끝난 뒤에도 옅은 비로 남는다.
## 핏물이 고이는 자리는 배경 씬의 FloorArea(그룹 floor_area 의 Polygon2D)를 따른다.
##
## 핏물의 모양은 Shape(SubViewport)가 차오르는 동안만 그리고, 다 차면 그 그림을 계속 쓴다. 웅덩이(Pool)와 유닛 반사(UnitReflection)가 같이 읽는다.
##
## 자식 순서: Copy1·Shade·Pool (z −2 = 유닛 뒤) / Copy2·Grade (유닛까지 색을 입힘) / Rain·Drops (맨 앞, 색을 안 받음)

## 배경 씬의 바닥 모양이 들어 있는 그룹
const FLOOR_GROUP := &"floor_area"
## 유닛 반사가 핏물을 찾는 그룹 (이 노드)
const GROUP := &"blood_rain"
## 핏물 모양 그림의 왼쪽 위 (격자 칸)와 크기. 화면이 16:9 보다 넓거나 높을 때까지 덮는다 (크기는 Shape 노드와 같게)
const SHAPE_FROM := Vector2i(-340, 0)
const SHAPE_SIZE := Vector2i(1320, 700)
## 비가 오기 전의 핏물 높이. 방울이 떨어진 자리 말고는 아무 데도 고이지 않는다
const DRY_LEVEL := 1.2
## 그림 1픽셀의 크기 (640×360 격자)
const DOT := 3.0
## 바닥이 납작해 보이는 비율 (가로 ÷ 세로)
const FLAT := 2.6
## 처음 떨어지는 큰 방울 수. 큰 물결이 일고 웅덩이로 번져 남는다
const BIG_DROPS := 9
## 큰 방울(첫 방울 다음 8개)이 떨어지는 칸: 바닥 너비를 8칸으로 나눈 순서. 왼쪽·오른쪽을 오가며 빠짐없이 덮는다
const BIG_SLOTS: Array[int] = [0, 5, 2, 7, 1, 4, 6, 3]
## 배경 그림의 기준 화면. 바닥이 이 끝에 닿아 있으면 화면이 더 넓거나 높을 때 이어서 그린다
const SCREEN := Vector2(1920, 1080)
const DARK := Color8(128, 12, 32)
const DEEP := Color8(206, 24, 48)
const RED := Color8(255, 60, 74)
const LIGHT := Color8(255, 226, 214)

## 지금 시각 (초). 타임라인이 움직인다
@export var time := 0.0:
	set(v):
		time = v
		_apply()

@export_group("시각 (초)")
## 흑백이 되기 시작 (피를 쏜 직후)
@export var grey_time := 1.47
## 첫 방울이 떨어짐
@export var drop_time := 2.52
## 방울이 빗줄기로 바뀌기 시작
@export var rain_time := 3.47
## 폭우
@export var pour_time := 4.57
## 옅은 비로 가라앉음
@export var settle_time := 5.67
@export_group("세기")
## 다 내린 뒤 남는 비의 세기 (폭우 = 1)
@export_range(0.0, 1.0) var rest := 0.18
## 첫 방울과 다음 방울 사이의 시간 (초). 갈수록 좁아진다
@export var first_gap := 0.36
## 핏물이 다 차올랐을 때의 높이 (낮을수록 넓게 고인다)
@export_range(0.0, 1.0) var pool_level := 0.585
## 핏물에 배경이 비치는 세기 (0 = 안 비침)
@export_range(0.0, 1.0) var reflection := 0.22
## 핏물에 유닛이 비치는 세기 (0 = 안 비침)
@export_range(0.0, 1.0) var unit_reflection := 0.22
## 밝은 배경이 어두워지는 비율
@export_range(0.0, 1.0) var shade := 0.45

var _floor := PackedVector2Array()  # 바닥 모양 (이 노드 기준). 처음 쓸 때 구한다
var _wide := PackedVector2Array()   # 화면 밖까지 넓힌 바닥 모양 (핏물을 그릴 자리)
var _drops := PackedVector3Array()  # 방울: x, y (이 노드 기준), z = 떨어지는 시각
var _lingering := false
var _shape_time := -1.0  # 핏물 모양을 마지막으로 그린 시각 (-1 = 다시 그려야 함)


func _enter_tree() -> void:
	_shape_time = -1.0  # 연출 뒤 다른 곳으로 옮겨지면 그림이 비워질 수 있어 한 번 다시 그린다


func _ready() -> void:
	$Drops.draw.connect(_draw_drops)
	_apply()


func _process(delta: float) -> void:
	if _lingering:
		time += delta


## 연출이 끝난 뒤 남을 때 (PerformanceQueue 가 부름): 스스로 시간을 흘려 옅은 비를 이어 간다
func linger() -> void:
	_lingering = true


## 비의 세기 (0~1). 천천히 늘어 pour_time 에 폭우, 그 뒤 rest 까지 옅어진다. 셰이더 heavy_at 과 같은 식
func heaviness(t: float) -> float:
	var up := pow(clampf((t - rain_time) / (pour_time - rain_time), 0.0, 1.0), 2.2)
	return up * (1.0 - (1.0 - rest) * smoothstep(pour_time + 0.7, settle_time, t))


## 흑백인 정도 (0~1)
func greyness(t: float) -> float:
	return smoothstep(grey_time, grey_time + 0.25, t) * (1.0 - smoothstep(rain_time + 0.3, pour_time + 0.2, t))


## 붉은 기·바닥 젖음 (0~1)
func wetness(t: float) -> float:
	return smoothstep(rain_time, pour_time + 0.4, t)


## 바닥에 핏물이 있는지 (첫 방울이 떨어진 뒤)
func has_pool() -> bool:
	return is_visible_in_tree() and time >= drop_time


## 핏물의 두께 그림 (격자 한 칸 = 1픽셀, 왼쪽 위 = SHAPE_FROM)
func shape_texture() -> Texture2D:
	return $Shape.get_texture()


## 이 노드의 자리를 배경 좌표로 (픽셀 격자가 배경 그림과 맞게)
func floor_origin() -> Vector2:
	return position + (get_parent() as Node2D).position if get_parent() is Node2D else position


## 핏물의 높이. 비가 시작될 때부터 pool_level 까지 내려가며 넓게 고인다
func level_at(t: float) -> float:
	# 처음에 빠르게 내려가서 폭우 전부터 웅덩이가 보인다
	var left := 1.0 - smoothstep(rain_time - 0.1, pour_time + 0.7, t)
	return lerpf(DRY_LEVEL, pool_level, 1.0 - pow(left, 1.6))


## 핏물이 다 차올라 더는 모양이 바뀌지 않는 시각
func full_time() -> float:
	return maxf(pour_time + 0.7, drops()[-1].z + 0.6)


## 바닥 모양 (이 노드 기준). 배경에 FloorArea 가 없으면 발보다 조금 위부터 화면 아래까지 전체
func floor_polygon() -> PackedVector2Array:
	if _floor.is_empty():
		var area := get_tree().get_first_node_in_group(FLOOR_GROUP) as Polygon2D if is_inside_tree() else null
		if area:
			var to_here := global_transform.affine_inverse() * area.global_transform
			_floor = to_here * area.polygon
			_wide = to_here * _widen(area.polygon)
		else:
			_floor = PackedVector2Array([Vector2(-2000, -200), Vector2(2000, -200), Vector2(2000, 900), Vector2(-2000, 900)])
			_wide = _floor
	return _floor


# 기준 화면 끝(왼쪽·오른쪽·아래)에 닿은 바닥을 그 바깥으로 1000px 잇는다. 닿은 만큼만 이어서,
# 위쪽 비스듬한 모서리나 앞쪽 구석에서 빼 둔 자리(바위·통)는 비워 둔다
func _widen(area: PackedVector2Array) -> PackedVector2Array:
	# 1. 화면 끝마다 바닥이 닿은 구간 (x = 시작, y = 끝)
	var left := Vector2(INF, -INF)
	var right := Vector2(INF, -INF)
	var low := Vector2(INF, -INF)
	for p in area:
		if p.x <= 0.0:
			left = Vector2(minf(left.x, p.y), maxf(left.y, p.y))
		if p.x >= SCREEN.x:
			right = Vector2(minf(right.x, p.y), maxf(right.y, p.y))
		if p.y >= SCREEN.y:
			low = Vector2(minf(low.x, p.x), maxf(low.y, p.x))
	# 2. 아래 구석까지 바닥이면 구석 바깥도 채운다
	if left.y >= SCREEN.y:
		left.y += 1000.0
	if right.y >= SCREEN.y:
		right.y += 1000.0
	# 3. 닿은 구간을 바깥으로 이어 붙인다 (1px 겹쳐서 하나로 합쳐지게)
	var out := area
	for r: Rect2 in [Rect2(-1000, left.x, 1001, left.y - left.x), Rect2(SCREEN.x - 1.0, right.x, 1001, right.y - right.x), Rect2(low.x, SCREEN.y - 1.0, low.y - low.x, 1001)]:
		if r.size.x > 0.0 and r.size.y > 0.0:
			out = Geometry2D.merge_polygons(out, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]))[0]
	return out


## 바닥과 방울 자리를 다시 구한다 (자리가 바뀌었을 때)
func reset_floor() -> void:
	_floor.clear()
	_wide.clear()
	_drops.clear()
	_shape_time = -1.0


## 떨어지는 방울들 (x, y, 떨어지는 시각). 첫 방울은 행위자 발 옆, 나머지는 바닥 위 무작위 (늘 같은 자리)
func drops() -> PackedVector3Array:
	if not _drops.is_empty():
		return _drops
	var area := floor_polygon()
	var box := _box(area)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	_drops.append(Vector3(39, 15, drop_time))
	var t := drop_time
	var gap := first_gap
	while t < pour_time - 0.1 and _drops.size() < 40:
		t += gap * rng.randf_range(0.75, 1.25)
		gap = maxf(0.02, gap * 0.8)
		# 큰 방울은 칸마다 하나씩, 나머지는 앞의 방울과 떨어진 자리를 고른다. 아래쪽은 손패에 가려서 뺀다
		var at := Vector2.ZERO
		var from := box.position.x + 100.0
		var to := box.end.x - 100.0
		var big := _drops.size() < BIG_DROPS
		if big:
			var slot := (to - from) / BIG_SLOTS.size()
			from += slot * BIG_SLOTS[_drops.size() - 1]
			to = from + slot
		for _try in 99:
			at = Vector2(rng.randf_range(from, to), rng.randf_range(box.position.y + 30.0, box.position.y + box.size.y * 0.72))
			if Geometry2D.is_point_in_polygon(at, area) and (big or absf(at.x - _drops[-1].x) > 75.0):
				break
		_drops.append(Vector3(at.x, at.y, t))
	return _drops


# 바닥 모양을 둘러싼 네모
func _box(area: PackedVector2Array) -> Rect2:
	var box := Rect2(area[0], Vector2.ZERO)
	for p in area:
		box = box.expand(p)
	return box


# 지금 시각의 모습을 자식들에 넣는다
func _apply() -> void:
	if not is_node_ready() or not is_inside_tree():
		return
	var grey := greyness(time)
	var wet := wetness(time)
	# 1. 화면 색
	$Copy1.visible = time >= drop_time  # 핏물이 배경을 비추려고 읽는다
	$Shade.visible = wet > 0.0
	$Shade.material.set_shader_parameter(&"strength", shade * wet)
	$Copy2.visible = grey > 0.0 or wet > 0.0
	$Grade.visible = $Copy2.visible
	$Grade.material.set_shader_parameter(&"grey", grey)
	$Grade.material.set_shader_parameter(&"red", wet)
	# 2. 핏물과 빗줄기
	$Pool.visible = time >= drop_time
	$Rain.visible = time >= rain_time
	if time >= drop_time:
		_apply_floor()
	$Drops.queue_redraw()


# 바닥에 고이는 핏물과 비의 값
func _apply_floor() -> void:
	var area := floor_polygon()
	var origin := floor_origin()
	var box := _box(area)
	var top := (box.position.y + origin.y) / DOT
	var shape: ShaderMaterial = $Shape/Thickness.material
	if $Pool.polygon != _wide:
		$Pool.polygon = _wide
		var spots := PackedVector4Array()
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		for d in drops():
			var size := 16.0 + 8.0 * rng.randf() if spots.size() < BIG_DROPS else 7.0 + 5.0 * rng.randf()
			spots.append(Vector4((d.x + origin.x) / DOT, (d.y + origin.y) / DOT, d.z, size))
		shape.set_shader_parameter(&"spot_count", spots.size())
		spots.resize(40)
		shape.set_shader_parameter(&"spots", spots)
	# 1. 모양: 차오르는 동안만 다시 그린다
	var grown := minf(time, full_time())
	if grown != _shape_time:
		_shape_time = grown
		shape.set_shader_parameter(&"shape_from", Vector2(SHAPE_FROM))
		shape.set_shader_parameter(&"shape_size", Vector2(SHAPE_SIZE))
		shape.set_shader_parameter(&"top_y", top)
		shape.set_shader_parameter(&"bottom_y", (box.end.y + origin.y) / DOT)
		shape.set_shader_parameter(&"time", grown)
		shape.set_shader_parameter(&"level", level_at(grown))
		$Shape.render_target_update_mode = SubViewport.UPDATE_ONCE
	# 2. 색과 반사
	var pool: ShaderMaterial = $Pool.material
	pool.set_shader_parameter(&"shape", shape_texture())
	pool.set_shader_parameter(&"shape_from", Vector2(SHAPE_FROM))
	pool.set_shader_parameter(&"reflect_strength", reflection)
	pool.set_shader_parameter(&"heavy", heaviness(time))
	pool.set_shader_parameter(&"origin", origin)
	pool.set_shader_parameter(&"top_y", top)
	pool.set_shader_parameter(&"time", time)
	# 3. 빗줄기
	var rain: ShaderMaterial = $Rain.material
	for k: StringName in [&"time", &"rain_time", &"pour_time", &"settle_time", &"rest"]:
		rain.set_shader_parameter(k, get(k))
	rain.set_shader_parameter(&"origin", origin)
	rain.set_shader_parameter(&"top_y", top)


# 떨어지는 방울, 닿은 자리의 물결과 튀는 피 (빗속의 잔물결은 blood_pool 셰이더가 핏물 위에만 그린다)
func _draw_drops() -> void:
	if time < drop_time - 0.2:
		return
	var list := drops()
	for i in list.size():
		var at := Vector2(list[i].x, list[i].y)
		var u := time - list[i].z
		# 1. 떨어지는 중: 화면 위에서 점점 빠르게. 끝이 밝다
		if u > -0.17 and u < 0.0:
			var y := lerpf(at.y - 1100.0, at.y, pow((u + 0.17) / 0.17, 1.3))
			_bar(Vector2(at.x, y - 39.0), 1, 13, RED)
			_bar(Vector2(at.x, y - 12.0), 2 if i < BIG_DROPS else 1, 4, LIGHT)
		# 2. 닿은 뒤: 물결과 튀는 피. 첫 방울이 가장 크다
		var life := 0.5 if i == 0 else 0.34
		if u < 0.0 or u >= life:
			continue
		u /= life
		var big := 1.0 if i == 0 else 0.5 if i < BIG_DROPS else 0.3
		_ring(at, (3.0 + 70.0 * big * (1.0 - (1.0 - u) * (1.0 - u))), 2 if u < 0.35 else 1, RED if u < 0.45 else DEEP)
		if i == 0 and u > 0.2:
			_ring(at, 44.0 * (u - 0.2), 1, DEEP)
		if u < 0.3:
			for a: float in [-2.4, -1.9, -1.2, -0.7]:
				var v := Vector2.from_angle(a) * u * 40.0 * sqrt(big)
				_bar(at + (v + Vector2(0, u * u * 60.0)) * DOT, 1, 1, LIGHT)


# 납작한 고리. r = 가로 반지름, w = 두께 (격자 칸)
func _ring(at: Vector2, r: float, w: int, color: Color) -> void:
	var n := maxi(12, int(r * 8.0))
	var last := Vector2.INF
	for i in n:
		var p := ((at / DOT + Vector2.from_angle(TAU * i / n) * Vector2(r, r / FLAT)).round()) * DOT
		if p != last:
			$Drops.draw_rect(Rect2(p, Vector2(w, 1) * DOT), color)
		last = p


# w × h 칸의 네모
func _bar(at: Vector2, w: int, h: int, color: Color) -> void:
	$Drops.draw_rect(Rect2((at / DOT).round() * DOT, Vector2(w, h) * DOT), color)
