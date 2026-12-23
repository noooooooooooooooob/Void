@tool
class_name MoodLight
extends PointLight2D
## 빛나는 물품의 빛 (석등·횃불·수정 등). 부품 Scenes/backgrounds/parts/lantern_light.tscn 의 루트.
## 다른 물품은 이 부품을 복제해 색·밝기·범위만 바꿔 쓴다. 그룹 mood_light.
##
## 색·밝기·헤일로·범위(texture_scale)는 물품마다 정하고, 장면 전체 배율은 BattleMood 가 넣는다
## (설계 docs/superpowers/specs/2026-11-27-battle-mood-sliders-design.md).
## 자식 Halo (Sprite2D, 더하기·빛 안 받음): 빛 주변 번지는 동그라미.
## 자식 FloorLight (PointLight2D): 발밑 바닥에 납작하게 깔리는 빛. 물품이 바닥에 서 있는 것처럼 보이게 한다.
## 일렁임은 빛·헤일로·바닥 빛에 함께 걸리고, 물품마다 자리가 달라 박자도 다르다 (설계 2026-12-23-lantern-floor-light-design.md)

## 빛과 헤일로의 색
@export var light_color := Color(1, 0.62, 0.3):
	set(v):
		light_color = v
		_apply()
## 기본 밝기 (PointLight2D energy). 실제 밝기 = 이 값 × BattleMood 광원 밝기 배율
@export_range(0.0, 5.0, 0.05) var brightness := 2.2:
	set(v):
		brightness = v
		_apply()
## 헤일로 세기 (색에 곱함). HDR 이라 1 을 넘으면 더 번진다. 0 = 헤일로 없음
@export_range(0.0, 3.0, 0.05) var halo_strength := 0.85:
	set(v):
		halo_strength = v
		_apply()
## 헤일로 크기 (Halo 배율, 1 = 256px)
@export_range(0.0, 3.0, 0.05) var halo_size := 0.7:
	set(v):
		halo_size = v
		_apply()
## 불꽃처럼 일렁이는 폭 (0 = 안 일렁임, 0.12 = 살짝). 깜빡이지 않고 천천히 밝아졌다 어두워진다
@export_range(0.0, 0.5, 0.01) var flicker := 0.0:
	set(v):
		flicker = v
		_apply()

@export_group("바닥 빛")
## 바닥 빛의 세기 (빛 밝기에 곱함, 0 = 없음)
@export_range(0.0, 5.0, 0.1) var floor_strength := 0.0:
	set(v):
		floor_strength = v
		_apply()
## 바닥 빛의 자리 (빛에서 발밑까지, 화면 픽셀)
@export var floor_offset := Vector2(0, 165):
	set(v):
		floor_offset = v
		_apply()
## 바닥 빛의 크기 (1 = 256px). 바닥은 누워 보이므로 세로를 작게
@export var floor_size := Vector2(4.6, 1.7):
	set(v):
		floor_size = v
		_apply()

@export_group("유닛 그림자")
## 밤에 이 빛이 만드는 유닛 그림자의 진하기 (바로 옆일 때, 0 = 없음). 멀수록 옅어진다 (LanternShadow)
@export_range(0.0, 1.0, 0.01) var unit_shadow := 0.0
## 유닛 그림자가 생기는 거리 (발밑에서 px). 여기서 완전히 사라진다
@export_range(100.0, 3000.0, 10.0) var unit_shadow_range := 1300.0

## 지금 일렁임 배율 (1 = 그대로). 유닛 그림자가 같이 일렁인다
var glow := 1.0

## BattleMood 가 넣는 광원 밝기 배율 (장면 전체). BattleMood 가 없으면 1
var mood_brightness_scale := 1.0:
	set(v):
		mood_brightness_scale = v
		_apply()
## BattleMood 가 넣는 헤일로 배율 (장면 전체). BattleMood 가 없으면 1
var mood_halo_scale := 1.0:
	set(v):
		mood_halo_scale = v
		_apply()

var _time := 0.0  # 일렁임 시계 (초)
static var _noise: FastNoiseLite  # 일렁임 무늬 (모든 물품이 같이 씀)


func _ready() -> void:
	_apply()


func _process(delta: float) -> void:
	if flicker > 0.0:
		_time += delta
		_apply()


## 에디터에서 저장하기 직전에 시계를 처음으로 돌린다. 안 그러면 저장할 때마다 씬에 다른 밝기가 적힌다
func _notification(what: int) -> void:
	if what == NOTIFICATION_EDITOR_PRE_SAVE:
		_time = 0.0
		_apply()


## 일렁임 배율 (1 = 그대로). 느린 흔들림에 조금 빠른 잔떨림을 더한다. where = 물품마다 다른 값
static func flicker_scale(time: float, where: float, amount: float) -> float:
	if amount <= 0.0:
		return 1.0
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_noise.frequency = 1.0
	return maxf(1.0 + amount * (_noise.get_noise_2d(time * 0.9, where) + 0.6 * _noise.get_noise_2d(time * 3.2, where + 9.0)), 0.0)


## 물품이 바닥에 닿는 자리 (전역)
func floor_point() -> Vector2:
	return to_global(floor_offset)


## 값을 빛과 헤일로에 넣는다. 씬 로드 중(준비 전)에는 건너뛰고 _ready 에서 넣는다
func _apply() -> void:
	if not is_node_ready():
		return
	# 1. 빛: 밝기 0 이면 꺼서 비용을 아낀다
	var sway := flicker_scale(_time, position.x, flicker)
	glow = sway
	color = light_color
	energy = brightness * mood_brightness_scale * sway
	enabled = energy > 0.0
	# 2. 헤일로: 더하기 섞기라 알파 1 에 색 밝기로 세기를 낸다
	var halo := $Halo as Sprite2D
	var k := halo_strength * mood_halo_scale * sway
	halo.modulate = Color(light_color.r * k, light_color.g * k, light_color.b * k, 1.0)
	halo.scale = Vector2(halo_size, halo_size)
	# 3. 바닥 빛
	var ground := $FloorLight as PointLight2D
	ground.color = light_color
	ground.energy = energy * floor_strength
	ground.enabled = ground.energy > 0.0
	ground.position = floor_offset
	ground.scale = floor_size
