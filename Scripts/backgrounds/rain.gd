@tool
class_name Rain
extends Control
## 비. 부품 Scenes/backgrounds/parts/rain.tscn 의 루트. 배경 씬에서 WetFloor **바로 다음 순서**에 둔다.
## 인스펙터에서 세기·색을 바꾸면 에디터 2D 화면에서 바로 보인다. amount 0 이면 비가 없고 배경은 원래 그대로다.
## 설계 docs/superpowers/specs/2026-12-22-rain-design.md
##
## 자식: Far(먼 비, 유닛 뒤) / Splash(돌에 튀는 물방울·웅덩이 물결) / Near(가까운 비, 유닛 앞 — z_index).
## 자식 Sound: 빗소리. 게임에서만 나고 세기를 따라 커진다 (설계 2026-12-24-weather-sound-design.md).
## 같은 배경 안의 WetFloor 를 적시고(평소 젖음 값은 안 바꿈), BattleMood 의 색을 흐리게 한다(시간대 색 위에 덧씌움).

## 그림 한 장의 픽셀 격자. 빗줄기도 이 격자에 맞춘다
const PIXEL_GRID := Vector2(640, 360)
## 이 세기부터 바닥이 다 젖고 하늘이 다 흐려진다 (그 아래는 비례)
const FULL_WET_AT := 0.5
## 빗소리가 끝까지 커지거나 작아지는 데 걸리는 시간 (초)
const SOUND_FADE := 2.0

## 비의 세기 (0 = 비 없음, 0.6 = 보통 비, 1 = 폭우). 빗줄기·물방울 수와 바닥 젖음이 같이 늘어난다
@export_range(0.0, 1.0, 0.01) var amount := 0.0:
	set(v):
		amount = v
		_apply()
## 빗줄기·물방울 색. 알파 = 진하기
@export var rain_color := Color(0.85, 0.92, 1.0, 0.46):
	set(v):
		rain_color = v
		_apply()

@export_group("흐린 하늘")
## 비가 올 때 장면이 어둡고 뿌옇게 되는 정도 (0 = 색을 안 바꿈)
@export_range(0.0, 1.0, 0.01) var gloom := 1.0:
	set(v):
		gloom = v
		_apply()
## 흐려질 때 섞이는 색 (회청색 = 보통 비, 붉은색 = 불길한 비 …)
@export var gloom_color := Color(0.84, 0.89, 1.0):
	set(v):
		gloom_color = v
		_apply()

@export_group("소리")
## 빗소리 크기 (dB, 폭우일 때). 설정의 효과음 음량이 여기에 곱해진다
@export_range(-40.0, 12.0, 0.5) var sound_volume := -4.0


func _ready() -> void:
	resized.connect(_apply)
	_apply()


func _process(delta: float) -> void:
	# 빗소리. 에디터에서는 소리를 안 낸다
	if Engine.is_editor_hint():
		return
	var full := db_to_linear(sound_volume)
	var want := sqrt(amount) * full * float(StageRun.sound.effects)
	var player := $Sound as AudioStreamPlayer
	if not player.playing:
		if want <= 0.0:
			return
		player.volume_linear = 0.0
		player.play()
	player.volume_linear = move_toward(player.volume_linear, want, full * delta / SOUND_FADE)
	if want <= 0.0 and player.volume_linear <= 0.0:
		player.stop()


func _exit_tree() -> void:
	# 비가 빠지면 바닥과 하늘을 원래대로
	_affect_scene(0.0)


## 지금 값을 빗줄기·물방울·바닥·하늘에 넣는다
func _apply() -> void:
	if not is_node_ready() or not is_inside_tree():
		return
	visible = amount > 0.0
	var grid := grid_for(size)
	# 1. 빗줄기: 세기 = 비가 내리는 열의 비율. 먼 비는 조금 옅게, 가까운 비는 조금 진하게
	_set_layer($Far, {&"grid": grid, &"density": minf(amount * 1.4, 1.0), &"tint": _tint(0.9)})
	_set_layer($Near, {&"grid": grid, &"density": amount * 0.53, &"tint": _tint(1.1)})
	# 2. 튀는 물방울: 젖은 바닥의 마스크 안에서만
	var wet := _sibling(WetFloor) as WetFloor
	$Splash.visible = wet != null
	if wet:
		$Splash.texture = wet.texture
		_set_layer($Splash, {&"mask": wet.texture, &"density": minf(amount * 1.6, 1.0), &"tint": _tint(1.8)})
	# 3. 바닥 젖음·흐린 하늘
	_affect_scene(minf(amount / FULL_WET_AT, 1.0))


## 바닥을 적시고 하늘을 흐리게 한다. level = 0(원래대로) ~ 1
func _affect_scene(level: float) -> void:
	var wet := _sibling(WetFloor) as WetFloor
	if wet:
		wet.rain = level
	var mood := _sibling(BattleMood) as BattleMood
	if mood:
		mood.set_gloom(gloom * level, gloom_color)


func _set_layer(layer: CanvasItem, params: Dictionary) -> void:
	var m := layer.material as ShaderMaterial
	for k in params:
		m.set_shader_parameter(k, params[k])


## 비 색에서 진하기만 k 배
func _tint(k: float) -> Color:
	return Color(rain_color, minf(rain_color.a * k, 1.0))


## 같은 배경 씬 안의 부품 (없으면 null)
func _sibling(type: Variant) -> Node:
	if get_parent() == null:
		return null
	for n in get_parent().get_children():
		if is_instance_of(n, type):
			return n
	return null


## 화면 크기 area 에 보이는 픽셀 격자 수. 배경 그림이 '비율 유지하며 덮기'라 한 칸 크기가 그림과 같아지게 맞춘다
static func grid_for(area: Vector2) -> Vector2:
	var cell := maxf(area.x / PIXEL_GRID.x, area.y / PIXEL_GRID.y)
	return area / cell if cell > 0.0 else PIXEL_GRID
