class_name ParallaxDepth
extends Control
## 전투 배경 레이어 하나를 마우스 위치에 따라 살짝 움직이는 패럴랙스 (2026-12-04).
## 배경 씬(Scenes/backgrounds/*.tscn)의 레이어(TextureRect 등, 화면 전체 앵커)에 붙인다.
##
## - 기준면 = 격자판이 놓인 바닥 레이어 (strength 0, 안 움직임 → 유닛·격자와 어긋나지 않음)
## - 바닥보다 **뒤** 레이어는 strength 양수 (마우스 쪽으로, 멀수록 크게)
## - 바닥보다 **앞** 레이어는 strength 음수 (마우스 반대쪽으로)
## - 마우스가 가만히 있어도 아주 천천히 흔들린다 (SWAY, 모든 레이어가 같은 시계라 맞춰 움직임)
## - 움직이는 만큼 레이어를 사방으로 키워서 가장자리가 비지 않는다
## - 에디터에서는 움직이지 않는다 (@tool 아님) — 배치는 원래 크기로 보임

## 화면 가장자리에 마우스가 있을 때 가로로 움직이는 거리 (px, 1920×1080 기준).
## 양수 = 바닥 뒤(먼 것일수록 크게, 예: 하늘 24), 0 = 바닥과 같은 면, 음수 = 바닥 앞
@export var strength := 0.0
## 세로 움직임 비율 (가로 대비, 0 = 가로로만)
@export_range(0.0, 1.0) var vertical := 0.4

## 저절로 흔들리는 크기 (마우스 입력 −1~1 기준)
const SWAY := Vector2(0.12, 0.08)
## 저절로 흔들리는 속도 (라디안/초, 가로·세로)
const SWAY_SPEED := Vector2(0.31, 0.23)
## 마우스를 따라가는 빠르기 (클수록 바로 따라감)
const FOLLOW := 6.0

var _input := Vector2.ZERO  # 부드럽게 따라가는 지금 입력 (−1~1)
var _base := [0.0, 0.0, 0.0, 0.0]  # 씬에 저장된 offset (왼·위·오른·아래)


func _ready() -> void:
	_base = [offset_left, offset_top, offset_right, offset_bottom]
	_apply()


func _process(delta: float) -> void:
	var vp := get_viewport()
	var target := pointer_input(vp.get_mouse_position(), vp.get_visible_rect().size)
	target += sway_at(Time.get_ticks_msec() / 1000.0)
	_input = _input.lerp(target, 1.0 - exp(-FOLLOW * delta))
	_apply()


## 마우스 위치 → 화면 가운데 0, 가장자리 ±1 (밖은 ±1 로 자름)
static func pointer_input(mouse: Vector2, view_size: Vector2) -> Vector2:
	if view_size.x <= 0.0 or view_size.y <= 0.0:
		return Vector2.ZERO
	var n := (mouse / view_size) * 2.0 - Vector2.ONE
	return n.clamp(-Vector2.ONE, Vector2.ONE)


## t 초에 저절로 흔들리는 입력 (모든 레이어 같은 값)
static func sway_at(t: float) -> Vector2:
	return Vector2(sin(t * SWAY_SPEED.x) * SWAY.x, sin(t * SWAY_SPEED.y + 1.3) * SWAY.y)


## 입력(−1~1)에 대한 레이어 이동량 (px)
static func offset_for(input: Vector2, layer_strength: float, layer_vertical: float) -> Vector2:
	return Vector2(input.x * layer_strength, input.y * layer_strength * layer_vertical)


## 가장자리가 비지 않게 사방으로 키울 크기 (px) — 입력 최대(1 + 흔들림)일 때의 이동량
static func margin_for(layer_strength: float, layer_vertical: float) -> Vector2:
	var most := Vector2.ONE + SWAY
	return offset_for(most, absf(layer_strength), layer_vertical).ceil()


## 지금 입력으로 offset 을 맞춘다 (키운 크기 + 이동량)
func _apply() -> void:
	var m := margin_for(strength, vertical)
	var d := offset_for(_input, strength, vertical)
	offset_left = _base[0] - m.x + d.x
	offset_right = _base[2] + m.x + d.x
	offset_top = _base[1] - m.y + d.y
	offset_bottom = _base[3] + m.y + d.y
