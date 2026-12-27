class_name ShieldEffect
extends Node2D
## 에너지 쉴드 이펙트 (2026-12-28, 설계 docs/superpowers/specs/2026-12-28-energy-shield-effect-design.md).
## 유닛을 감싸는 육각 무늬 막을 한 번 보여 주고 스스로 지워진다. 원점 = 막의 가운데.
## 전투 화면(BattleScreen.shield_effect)이 쉴드를 얻을 때 play_gain, 쉴드가 피해를 막을 때 play_block 을 부른다.
## 그림은 shield_effect.gdshader 가 그린다. 색·진하기는 씬의 Panel 재질에서 고친다.

## 쉴드를 얻을 때 막이 켜졌다 흩어질 때까지 (초). 이 동안 다음 카드를 못 쓴다
@export var gain_time := 0.8
## 쉴드가 막을 때 막이 비치는 시간 (초)
@export var block_time := 0.25
## 막의 픽셀 한 칸 크기 (화면 px). 캐릭터 그림의 픽셀 크기와 같게 (2.8)
@export var pixel_size := 2.8
## 유닛 그림보다 막을 얼마나 넓게 두르는지 (막의 픽셀 칸 수, 한쪽)
@export var margin := 5.0

## 외곽선 둘레의 빛이 잘리지 않게 판을 막보다 넓히는 폭 (막의 픽셀 칸 수, 한쪽)
const GLOW_ROOM := 7.0

@onready var _panel: ColorRect = %Panel

var _time := 0.0   # 시작 뒤 지난 시간 (초)
var _life := 0.0   # 이번 재생 길이 (초). 0 이면 아직 시작 안 함


## 쉴드를 얻을 때: 육각 칸이 발밑부터 켜졌다가 하나씩 흩어진다. body = 유닛 그림 크기 (px)
func play_gain(body: Vector2) -> void:
	_play(body, gain_time, false, 1.0)


## 쉴드가 막을 때: 맞은 쪽이 또렷하고 반대쪽으로 갈수록 투명하다. side = 맞은 쪽 (1 오른쪽, −1 왼쪽)
func play_block(body: Vector2, side: float) -> void:
	_play(body, block_time, true, side)


func _play(body: Vector2, life: float, blocking: bool, side: float) -> void:
	# 1. 막의 반지름과 판 크기 (막의 픽셀 칸 단위). 홀쭉한 유닛도 막이 너무 좁지 않게 한다
	var half := body / pixel_size / 2.0
	var radius := Vector2(maxf(half.x + margin, half.y * 0.72), half.y + margin)
	var grid := (radius * 2.0).ceil() + Vector2(2, 2) * GLOW_ROOM
	_panel.size = grid * pixel_size
	_panel.position = -_panel.size / 2.0
	# 2. 셰이더 값 (재질은 씬마다 따로 — Local to Scene)
	_time = 0.0
	_life = maxf(life, 0.01)
	_set_param(&"grid", grid)
	_set_param(&"radius", radius)
	_set_param(&"blocking", blocking)
	_set_param(&"side", side)
	_set_param(&"progress", 0.0)


func _process(delta: float) -> void:
	if _life <= 0.0:
		return
	_time += delta
	_set_param(&"progress", minf(_time / _life, 1.0))
	if _time >= _life:
		queue_free()


func _set_param(param: StringName, value: Variant) -> void:
	(_panel.material as ShaderMaterial).set_shader_parameter(param, value)
