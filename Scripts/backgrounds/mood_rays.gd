@tool
class_name MoodRays
extends Node2D
## 빛줄기 묶음. 부품 Scenes/backgrounds/parts/light_rays.tscn 의 루트. 그룹 mood_rays.
## 빔(자식 Polygon2D)마다 노드 위치 = 해·달이 한가운데일 때 빛이 닿는 곳. 에디터 2D 화면에서 빔을 끌어 옮긴다.
## 실제로 닿는 곳은 조금씩 바뀐다 (2026-12-01 사용자 결정): 해·달이 옆으로 가면 높은 틈새를 지나는 빛처럼 반대쪽으로 밀리고
## (pivot_height), 게임 중에는 빔마다 따로 천천히 좌우로 흔들린다 (sway_px·sway_period).
## 빛줄기는 해·달에서 나오지 않는다 (2026-12-01 사용자 결정): 해·달 위치(source)는 방향만 정하고,
## 빔은 모두 나란히 화면 위 바깥(SKY_TOP_Y)에서 들어와 닿는 곳까지 온다 — 아주 먼 곳에서 비추는 햇살.
## 빔 모양은 이 스크립트가 채운다 (빔 노드를 새로 만들지는 않음). source·색·세기(modulate)는 BattleMood 가 넣는다
## (설계 docs/superpowers/specs/2026-11-27-battle-mood-sliders-design.md).

## 빔이 시작하는 높이 (이 노드 기준 y, px — 부품은 배경 원점에 놓이므로 배경 위 가장자리 = 0). 그보다 위라 빔 끝이 화면 안에서 안 보인다
const SKY_TOP_Y := -100.0
## 빔이 이보다 짧으면 (닿는 곳이 시작 높이보다 위) 안 그린다 (px)
const MIN_LENGTH := 1.0
## 빔 텍스처(light_beam.tres) 가로 크기. 빔 폭 방향으로 0 → 이 값까지 uv 를 깐다
const UV_WIDTH := 64.0
## 해·달이 빔들 가운데에서 이만큼 옆(px, 이 노드 좌표)이면 최대 기울기 (기준 해상도 화면 너비의 반)
const TILT_SPAN := 960.0
## 빔 진하기 모양 (레퍼런스 영상: 공중의 빛 기둥은 거의 안 보이고 땅에 닿는 쪽이 밝다, 2026-12-01).
## 위쪽 끝 진하기 = beam_alpha × TOP_FADE, 빔 길이의 PEAK_AT 지점에서 beam_alpha 로 가장 밝고, 닿는 곳에서 0
const TOP_FADE := 0.15
const PEAK_AT := 0.8

## 위쪽(빛이 들어오는 쪽) 빔 폭 (px)
@export_range(0.0, 1000.0, 1.0) var width_near := 200.0:
	set(v):
		width_near = v
		_redraw()
## 닿는 곳 빔 폭 (px)
@export_range(0.0, 1000.0, 1.0) var width_far := 420.0:
	set(v):
		width_far = v
		_redraw()
## 해·달이 화면 맨 가장자리(가운데에서 TILT_SPAN 만큼 옆)에 있을 때 빔 기울기 (도). 해·달은 실제로는 아주 높이 있으므로
## 빛은 거의 똑바로 위에서 오고, 해·달이 옆으로 간 만큼만 이 각도까지 살짝 기운다 (2026-12-01 사용자 결정)
@export_range(0.0, 45.0, 0.5) var max_tilt_deg := 12.0:
	set(v):
		max_tilt_deg = v
		_redraw()
## 빔에서 가장 밝은 곳(땅 가까이, PEAK_AT)의 진하기 (0~1). 빛줄기는 은은하게 (2026-12-01 사용자 결정). 전체 세기는 BattleMood 의 rays_strength
@export_range(0.0, 1.0, 0.01) var beam_alpha := 0.3:
	set(v):
		beam_alpha = v
		_redraw()
## 빛이 지나는 틈새 높이 (닿는 곳에서 위로 px). 기울기가 바뀌면 닿는 곳이 이 높이의 점을 축으로 옆으로 밀린다
## (밀리는 거리 = 이 값 × tan 기울기). 0 = 닿는 곳 고정
@export_range(0.0, 2000.0, 10.0) var pivot_height := 700.0:
	set(v):
		pivot_height = v
		_redraw()
## 게임 중 닿는 곳이 좌우로 흔들리는 폭 (px, 한쪽). 0 = 안 흔들림. 에디터에서는 안 흔들린다 (빔 모양이 씬 파일에 계속 바뀌어 저장되지 않게)
@export_range(0.0, 300.0, 1.0) var sway_px := 40.0
## 흔들림 한 번 왕복 시간 (초). 빔마다 조금씩 다르게 늘려 같이 움직이지 않게 한다
@export_range(1.0, 120.0, 0.5) var sway_period := 11.0

## 해·달 위치 (전역 좌표). has_source 가 true 일 때만 쓴다. 빛 방향 = 이곳 → 빔들 가운데. BattleMood 가 넣는다
var source := Vector2.ZERO:
	set(v):
		source = v
		_redraw()
## false 면 해·달이 없다는 뜻: 빔이 똑바로 위에서 내려온다
var has_source := false:
	set(v):
		has_source = v
		_redraw()

## 에디터에서 빔을 끌었는지 알아보려고 지난번 빔 위치를 기억 (빔 이름 → 전역 위치)
var _last_positions := {}
## 게임 중 흐른 시간 (초). 흔들림에 쓴다
var _sway_time := 0.0


func _ready() -> void:
	_redraw()


func _process(delta: float) -> void:
	# 게임 중: 흔들림 시간을 흘리고 다시 그린다
	if not Engine.is_editor_hint():
		if sway_px > 0.0:
			_sway_time += delta
			_redraw()
		return
	# 에디터: 빔 노드를 끌어 옮기면 부모에게 알림이 안 오므로 위치를 살펴 다시 그린다
	for b in _beams():
		if _last_positions.get(b.name) != b.global_position:
			_redraw()
			return


## 빔 전부를 같은 방향(light_direction)으로 다시 그린다. 준비 전에는 건너뛴다
func _redraw() -> void:
	if not is_node_ready():
		return
	_last_positions.clear()
	var beams := _beams()
	# 계산은 이 노드 좌표로 (전투 화면에서 배경이 옮겨지거나 커져도 SKY_TOP_Y 가 배경 위 가장자리 기준이게)
	# 빔들 가운데: 해·달에서 여기로 오는 방향을 모든 빔이 같이 쓴다 (평행 = 먼 빛)
	var center := Vector2.ZERO
	for b in beams:
		center += b.position
	if not beams.is_empty():
		center /= beams.size()
	var dir := light_direction(to_local(source), center, has_source, max_tilt_deg)
	# 해·달 쪽 기울기만큼 닿는 곳이 밀리는 거리 (모든 빔 같음)
	var shift := dir.x / dir.y * pivot_height
	for i in beams.size():
		var b := beams[i]
		_last_positions[b.name] = b.global_position
		var sway := sway_offset(i, _sway_time) if not Engine.is_editor_hint() else 0.0
		_shape_beam(b, dir, Vector2(shift + sway, 0.0))


## 빛이 나아가는 방향 (단위 벡터, 화면 아래 쪽, 이 노드 좌표). 해·달은 아주 높이 있다고 보고 높이는 안 쓴다:
## 기울기 = 해·달이 center 에서 옆으로 떨어진 정도(TILT_SPAN 에서 최대) × max_tilt. 해가 오른쪽이면 빛은 왼쪽 아래로.
## 해·달이 없으면 똑바로 아래 (0, 1)
static func light_direction(src: Vector2, center: Vector2, has_src: bool, max_tilt: float) -> Vector2:
	if not has_src:
		return Vector2.DOWN
	var tilt := deg_to_rad(max_tilt) * clampf((center.x - src.x) / TILT_SPAN, -1.0, 1.0)
	return Vector2(sin(tilt), cos(tilt))


## i 번째 빔의 흔들림 (px, 좌우). 빔마다 주기(sway_period × (1 + 0.27 i))와 시작 위상이 달라 따로 움직인다
func sway_offset(i: int, t: float) -> float:
	var period := sway_period * (1.0 + 0.27 * i)
	return sway_px * sin(TAU * t / period + 1.9 * i)


## 빔 하나의 모양: 위쪽(SKY_TOP_Y 높이, 폭 width_near, 거의 투명) → PEAK_AT 지점(가장 밝음) → 닿는 곳(폭 width_far, 투명).
## 꼭짓점 순서: 위 두 점(0·1) → 한쪽 가운데(2) → 닿는 곳 두 점(3·4) → 다른 쪽 가운데(5). dir = 빛이 나아가는 방향 (light_direction),
## offset = 빔 노드 위치에서 실제 닿는 곳까지 (이 노드 좌표)
func _shape_beam(b: Polygon2D, dir: Vector2, offset: Vector2) -> void:
	# 닿는 곳에서 빛을 거슬러 올라가 SKY_TOP_Y 높이에 닿는 점이 빔의 시작 (이 노드 좌표)
	var land_at := b.position + offset
	var length := (land_at.y - SKY_TOP_Y) / dir.y
	if length < MIN_LENGTH:
		b.polygon = PackedVector2Array()
		b.uv = PackedVector2Array()
		b.vertex_colors = PackedColorArray()
		return
	var to_beam := b.transform.affine_inverse()
	var land := to_beam * land_at
	var src := to_beam * (land_at - dir * length)
	var mid := land.lerp(src, 1.0 - PEAK_AT)  # 닿는 곳에서 src 쪽으로 (1 - PEAK_AT) 만큼
	# 빔 방향에 수직인 쪽으로 폭을 벌린다 (가운데 폭은 위·아래 폭 사이)
	var side := (src - land).normalized().orthogonal()
	var hn := side * width_near * 0.5
	var hf := side * width_far * 0.5
	var hm := side * lerpf(width_near, width_far, PEAK_AT) * 0.5
	b.polygon = PackedVector2Array([src + hn, src - hn, mid - hm, land - hf, land + hf, mid + hm])
	var v := 4.0 * PEAK_AT
	b.uv = PackedVector2Array([Vector2(0, 0), Vector2(UV_WIDTH, 0), Vector2(UV_WIDTH, v), Vector2(UV_WIDTH, 4), Vector2(0, 4), Vector2(0, v)])
	var top := Color(1, 1, 1, beam_alpha * TOP_FADE)
	var peak := Color(1, 1, 1, beam_alpha)
	var faded := Color(1, 1, 1, 0)
	b.vertex_colors = PackedColorArray([top, top, peak, faded, faded, peak])


func _beams() -> Array[Polygon2D]:
	var out: Array[Polygon2D] = []
	for c in get_children():
		if c is Polygon2D:
			out.append(c)
	return out
