class_name Lightning
extends Control
## 번개. 부품 Scenes/backgrounds/parts/lightning.tscn 의 루트. 배경 씬에서 먼 산 그림 **바로 앞 순서**에 둔다 (줄기가 산 뒤로 떨어지게).
## 같은 배경에 비(Rain)가 올 때만, min~max 초마다 한 번 친다. 게임에서만 움직이고 에디터에서는 안 친다.
## 설정의 "화면 번쩍임"(GameSettings.screen_flash)을 끄면 치지 않는다.
## 설계 docs/superpowers/specs/2026-12-23-lightning-design.md
##
## 자식 Thunder = 조금 늦게 울리는 천둥 (설계 2026-12-24-weather-sound-design.md).
## 자식 Bolt = 줄기(셰이더). 장면이 밝아지는 것은 BattleMood.set_flash 가 시간대 색 위에 더한다 (UI·카드는 안 밝아짐).

## 한 번 치는 데 걸리는 시간 (초). 이 뒤로는 원래 화면
const DURATION := 1.0
## 번쩍인 뒤 천둥이 울리기까지 (초): 가장 가까운 번개 / 가장 먼 번개
const THUNDER_FROM := 0.5
const THUNDER_TO := 2.5
## 가장 먼 천둥이 가까운 천둥보다 작은 정도 (dB)
const THUNDER_FAR_DB := -7.0

## 장면이 번쩍이는 세기 (0 = 줄기만, 1 = 화면이 하얗게)
@export_range(0.0, 1.0, 0.01) var flash := 0.3
## 번쩍일 때 더해지는 빛의 색 (세기 1 일 때)
@export var flash_color := Color(0.55, 0.62, 0.8)

@export_group("간격")
## 다음 번개까지 가장 짧은 시간 (초)
@export_range(1.0, 300.0, 1.0) var min_interval := 20.0
## 다음 번개까지 가장 긴 시간 (초)
@export_range(1.0, 300.0, 1.0) var max_interval := 40.0

@export_group("줄기 자리")
## 줄기가 떨어지는 가로 자리의 왼쪽 끝 (0 = 화면 왼쪽, 1 = 오른쪽)
@export_range(0.0, 1.0, 0.01) var left := 0.62
## 줄기가 떨어지는 가로 자리의 오른쪽 끝
@export_range(0.0, 1.0, 0.01) var right := 0.67

@export_group("소리")
## 가까운 번개의 천둥 (빨리, 크게)
@export var thunder_near: AudioStream
## 먼 번개의 천둥 (늦게, 작게)
@export var thunder_far: AudioStream
## 가까운 천둥의 크기 (dB). 설정의 효과음 음량이 여기에 곱해진다
@export_range(-40.0, 12.0, 0.5) var thunder_volume := -5.0

## 다음 번개까지 남은 시간 (초)
var _wait := 0.0
## 지금 치는 번개가 시작된 뒤 지난 시간 (초). 음수 = 안 치는 중
var _elapsed := -1.0
## 천둥이 울리기까지 남은 시간과 그 번개의 전체 늦음 (초). 음수 = 기다리는 천둥 없음
var _thunder_wait := -1.0
var _thunder_delay := 0.0
## 그림 전용 난수 (전투 시드와 무관)
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_schedule()
	_show(0.0)


func _process(delta: float) -> void:
	# 1. 비가 그치거나 설정에서 끄면 치던 것도 바로 멈춘다
	var rain := _sibling(Rain) as Rain
	if not GameSettings.screen_flash or rain == null or rain.amount <= 0.0:
		_thunder_wait = -1.0
		if is_striking():
			_finish()
		return
	if _thunder_wait >= 0.0:
		_thunder_wait -= delta
		if _thunder_wait < 0.0:
			_thunder(_thunder_delay)
	# 2. 치는 중이면 밝기를 진행, 아니면 다음 번개를 기다린다
	if is_striking():
		_elapsed += delta
		if _elapsed >= DURATION:
			_finish()
		else:
			_show(envelope(_elapsed))
		return
	_wait -= delta
	if _wait <= 0.0:
		strike()


func _exit_tree() -> void:
	# 부품이 빠지면 밝아진 채로 남지 않게
	var mood := _sibling(BattleMood) as BattleMood
	if mood:
		mood.set_flash(Color(0, 0, 0, 0))


## 지금 번개를 친다 (줄기 모양과 자리는 매번 다름)
func strike() -> void:
	_elapsed = 0.0
	_thunder_delay = _rng.randf_range(THUNDER_FROM, THUNDER_TO)
	_thunder_wait = _thunder_delay
	var m := $Bolt.material as ShaderMaterial
	var grid := Rain.grid_for(size)
	m.set_shader_parameter(&"grid", grid)
	m.set_shader_parameter(&"seed", float(_rng.randi_range(0, 999)))
	m.set_shader_parameter(&"x0", _rng.randf_range(left, maxf(left, right)) * grid.x)
	_show(envelope(0.0))


## 천둥을 울린다. delay = 번쩍인 뒤 걸린 시간 (초): 절반보다 빠르면 가까운 소리, 늦을수록 작게
func _thunder(delay: float) -> void:
	var far := inverse_lerp(THUNDER_FROM, THUNDER_TO, delay)
	var player := $Thunder as AudioStreamPlayer
	player.stream = thunder_near if far < 0.5 else thunder_far
	player.volume_linear = db_to_linear(thunder_volume + THUNDER_FAR_DB * far) * float(StageRun.sound.effects)
	player.pitch_scale = _rng.randf_range(0.92, 1.05)
	player.play()


## 번개가 치는 중인지
func is_striking() -> bool:
	return _elapsed >= 0.0


## 원래 화면으로 돌리고 다음 번개를 기다린다
func _finish() -> void:
	_elapsed = -1.0
	_show(0.0)
	_schedule()


## 다음 번개까지의 시간을 새로 뽑는다
func _schedule() -> void:
	_wait = _rng.randf_range(min_interval, maxf(min_interval, max_interval))


## 밝기 level(0~1)을 줄기와 장면에 넣는다. 줄기는 장면보다 빨리 사라진다
func _show(level: float) -> void:
	$Bolt.visible = level > 0.0
	($Bolt.material as ShaderMaterial).set_shader_parameter(&"power", clampf(level * 1.4 - 0.2, 0.0, 1.0))
	var mood := _sibling(BattleMood) as BattleMood
	if mood:
		var k := level * flash
		mood.set_flash(Color(flash_color.r * k, flash_color.g * k, flash_color.b * k, 0.0))


## 같은 배경 씬 안의 부품 (없으면 null)
func _sibling(type: Variant) -> Node:
	if get_parent() == null:
		return null
	for n in get_parent().get_children():
		if is_instance_of(n, type):
			return n
	return null


## 치기 시작한 뒤 t 초의 밝기 (0~1): 번쩍 → 잠깐 어두움 → 한 번 더 → 천천히 사라짐.
## 광과민을 생각해 번쩍임은 두 번까지만 (1초에 3번 이상은 위험 기준)
static func envelope(t: float) -> float:
	if t < 0.0 or t >= DURATION:
		return 0.0
	if t < 0.06:
		return 1.0
	if t < 0.13:
		return 0.2
	if t < 0.2:
		return 0.75
	return 0.55 * exp(-(t - 0.2) * 7.0)
