class_name AmbientSound
extends Node
## 배경의 잔잔한 소리: 바람과 먼 폭포는 계속, 종은 드문드문. 산 신사 배경에 둔다. 게임에서만 난다.
## 자식 AudioStreamPlayer 셋: Wind, Waterfall (둘 다 이어지는 파일), Bell (한 번 울리고 여운이 사라짐).
## 음량은 설정의 효과음 음량을 따르고, 비가 오면 바람과 폭포가 작아진다.
## 설계 docs/superpowers/specs/2026-12-25-shrine-night-windows-and-ambience-design.md

## 소리가 끝까지 커지거나 작아지는 데 걸리는 시간 (초)
const FADE := 2.0

## 바람 소리 크기 (dB)
@export_range(-40.0, 12.0, 0.5) var wind_volume := -3.0
## 먼 폭포 소리 크기 (dB)
@export_range(-40.0, 12.0, 0.5) var waterfall_volume := -7.0
## 종소리 크기 (dB)
@export_range(-40.0, 12.0, 0.5) var bell_volume := -11.5
## 종이 다시 울리기까지의 가장 짧은 시간·가장 긴 시간 (초)
@export var bell_every := Vector2(50.0, 80.0)
## 비가 셀 때 바람과 폭포가 작아지는 비율 (0 = 그대로, 1 = 안 들림)
@export_range(0.0, 1.0, 0.01) var rain_cut := 0.6

## 다음 종까지 남은 시간 (초)
var _bell_left := 0.0


func _ready() -> void:
	# 전투가 시작되고 얼마 안 가 첫 종을 듣게 절반만 기다린다
	_bell_left = randf_range(bell_every.x, bell_every.y) * 0.5


func _process(delta: float) -> void:
	var effects := float(StageRun.sound.effects)
	# 1. 바람·폭포: 비가 세면 빗소리에 묻힌다
	var dry := 1.0 - rain_cut * minf(_rain_amount() / Rain.FULL_WET_AT, 1.0)
	_follow($Wind, db_to_linear(wind_volume), effects * dry, delta)
	_follow($Waterfall, db_to_linear(waterfall_volume), effects * dry, delta)
	# 2. 종: 시간이 되면 한 번
	var bell := $Bell as AudioStreamPlayer
	bell.volume_linear = db_to_linear(bell_volume) * effects
	_bell_left -= delta
	if _bell_left <= 0.0:
		_bell_left = randf_range(bell_every.x, bell_every.y)
		if effects > 0.0:
			bell.play()


## 이어지는 소리의 음량을 full × part 로 서서히 옮긴다. 0 이 되면 멈춘다
func _follow(player: AudioStreamPlayer, full: float, part: float, delta: float) -> void:
	var want := full * part
	if not player.playing:
		if want <= 0.0:
			return
		player.volume_linear = 0.0
		player.play()
	player.volume_linear = move_toward(player.volume_linear, want, full * delta / FADE)
	if want <= 0.0 and player.volume_linear <= 0.0:
		player.stop()


## 같은 배경에 내리는 비의 세기 (비 부품이 없으면 0)
func _rain_amount() -> float:
	for n in get_parent().get_children():
		if n is Rain:
			return n.amount
	return 0.0
