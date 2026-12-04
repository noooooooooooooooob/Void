class_name ParallaxDepth
extends Control
## 전투 배경 레이어 하나를 마우스 가로 위치에 따라 좌우로 살짝 움직이는 패럴랙스 (2026-12-04).
## 배경 씬(Scenes/backgrounds/*.tscn)의 레이어(TextureRect 등, 화면 전체 앵커)에 붙인다.
##
## - **가로로만** 움직인다 (2026-12-04 사용자 결정: 세로까지 움직이면 바닥과 맞닿은 레이어가 들떠 보임)
## - 기준면 = 격자판이 놓인 바닥 레이어 (strength 0, 안 움직임 → 유닛·격자와 어긋나지 않음)
## - 바닥보다 **뒤** 레이어는 strength 양수 (마우스 쪽으로, 멀수록 크게)
## - 바닥보다 **앞** 레이어는 strength 음수 (마우스 반대쪽으로)
## - 마우스가 가만히 있어도 아주 천천히 흔들린다 (SWAY, 모든 레이어가 같은 시계라 맞춰 움직임)
## - 움직이는 만큼 레이어를 좌우로 키워서 가장자리가 비지 않는다
## - 에디터에서는 움직이지 않는다 (@tool 아님) — 배치는 원래 크기로 보임

## 화면 가장자리에 마우스가 있을 때 움직이는 거리 (px, 1920×1080 기준).
## 양수 = 바닥 뒤(먼 것일수록 크게, 예: 하늘 28), 0 = 바닥과 같은 면, 음수 = 바닥 앞
@export var strength := 0.0

## 저절로 흔들리는 크기 (마우스 입력 −1~1 기준)
const SWAY := 0.12
## 저절로 흔들리는 속도 (라디안/초)
const SWAY_SPEED := 0.31
## 마우스를 따라가는 빠르기 (클수록 바로 따라감)
const FOLLOW := 6.0

var _input := 0.0  # 부드럽게 따라가는 지금 입력 (−1~1)
var _base_left := 0.0  # 씬에 저장된 offset_left
var _base_right := 0.0  # 씬에 저장된 offset_right


func _ready() -> void:
	_base_left = offset_left
	_base_right = offset_right
	_apply()


func _process(delta: float) -> void:
	var vp := get_viewport()
	var target := pointer_input(vp.get_mouse_position().x, vp.get_visible_rect().size.x)
	target += sway_at(Time.get_ticks_msec() / 1000.0)
	_input = lerpf(_input, target, 1.0 - exp(-FOLLOW * delta))
	_apply()


## 마우스 가로 위치 → 화면 가운데 0, 왼쪽 끝 −1, 오른쪽 끝 +1 (밖은 ±1 로 자름)
static func pointer_input(mouse_x: float, view_width: float) -> float:
	if view_width <= 0.0:
		return 0.0
	return clampf(mouse_x / view_width * 2.0 - 1.0, -1.0, 1.0)


## t 초에 저절로 흔들리는 입력 (모든 레이어 같은 값)
static func sway_at(t: float) -> float:
	return sin(t * SWAY_SPEED) * SWAY


## 입력(−1~1)에 대한 레이어 가로 이동량 (px)
static func offset_for(input: float, layer_strength: float) -> float:
	return input * layer_strength


## 가장자리가 비지 않게 좌우로 키울 크기 (px) — 입력 최대(1 + 흔들림)일 때의 이동량
static func margin_for(layer_strength: float) -> float:
	return ceilf(offset_for(1.0 + SWAY, absf(layer_strength)))


## 지금 입력으로 좌우 offset 을 맞춘다 (키운 크기 + 이동량)
func _apply() -> void:
	var m := margin_for(strength)
	var d := offset_for(_input, strength)
	offset_left = _base_left - m + d
	offset_right = _base_right + m + d
