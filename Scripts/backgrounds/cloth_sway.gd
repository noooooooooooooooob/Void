@tool
class_name ClothSway
extends TextureRect
## 배경에 매달린 천 (깃발·줄 등)을 바람에 흔든다. 부품 cloth_sway.tscn 의 루트 (Scenes/backgrounds/parts/).
## 천이 그려져 있던 바닥 그림(예: Terrace)의 **자식**으로 두고, 바닥 그림에서는 천을 떼어 둔다.
## texture = 천만 있는 그림 (바닥 그림과 같은 크기, 노멀맵이 있으면 CanvasTexture). 방식·세기가 다른 천은 노드를 따로 두고,
## 같은 것끼리는 cloth_rects 에 칸을 여러 개 넣는다 (칸마다 박자가 조금씩 어긋난다). 설계 docs/superpowers/specs/2026-12-23-cloth-and-prop-shadow-design.md

## 한 노드가 그릴 수 있는 칸 수 (셰이더 배열 크기)
const MAX_RECTS := 12
## 칸마다 박자가 어긋나는 크기 (라디안)
const PHASE_STEP := 1.3

## 흔들리고 밀린 천이 칸 밖으로 나갈 수 있는 최대 픽셀 (셰이더의 CLOTH_REACH 와 같다). 넘으면 끝이 잘린다
const MAX_REACH := 7.0

## 흔들리는 방식
enum Style {
	DRIFT,  ## 살랑임: 통째로 잔잔하게
	FLUTTER,  ## 펄럭임: 물결과 주름 명암이 아래로 흐름
}

## 천이 있는 칸들 (그림 픽셀, 최대 12개). 칸의 맨 윗줄은 매단 곳이라 안 움직인다
@export var cloth_rects: Array[Rect2i] = []:
	set(v):
		cloth_rects = v
		_apply()
## 흔들리는 방식
@export var style := Style.DRIFT:
	set(v):
		style = v
		_apply()
## 흔들리는 폭 (그림 픽셀, 0 = 안 흔들림). 크게 하면 천이 찢어진 것처럼 어긋난다
@export_range(0.0, 2.0, 0.1) var amount := 1.5:
	set(v):
		amount = v
		_apply()
## 바람에 밀리는 폭 (끝에서, 그림 픽셀). 음수 = 화면 왼쪽, 양수 = 오른쪽, 0 = 제자리에서 좌우로.
## 바람 세기가 천천히 변해 이 값의 30~100% 사이에서 움직인다. 단풍잎·비·구름 그림자와 같은 쪽으로 둘 것
@export_range(-4.0, 4.0, 0.1) var wind := 0.0:
	set(v):
		wind = v
		_apply()
## 흔들리는 빠르기 (0 = 멈춤)
@export_range(0.0, 6.0, 0.1) var speed := 2.0:
	set(v):
		speed = v
		_apply()
## 주름 명암의 세기 (펄럭임일 때만)
@export_range(0.0, 0.5, 0.01) var fold := 0.16:
	set(v):
		fold = v
		_apply()
## 다른 천과 박자를 어긋나게 하는 값 (라디안)
@export_range(0.0, 6.28, 0.01) var phase := 0.0:
	set(v):
		phase = v
		_apply()

@export_group("깊이 안개")
## 부모(바닥 그림)의 깊이 안개를 받는 비율 (0 = 가까움, 1 = 가장 멂). 부모 재질이 depth_fog 일 때만
@export_range(0.0, 1.0, 0.01) var distance := 0.7

var _fog := Vector4(-1, 0, 0, 0)  # 마지막으로 받은 안개 색(rgb)·양 (바뀔 때만 넣으려고)


func _ready() -> void:
	_apply()


func _process(_delta: float) -> void:
	_follow_fog()


## 셰이더에 넣는 칸마다의 움직임 값: 방식·폭·빠르기·어긋남. PropShadow 도 읽어 그림자를 같이 흔든다
func motions() -> Array[Vector4]:
	var list: Array[Vector4] = []
	for i in mini(cloth_rects.size(), MAX_RECTS):
		list.append(Vector4(style, amount, speed, phase + i * PHASE_STEP))
	return list


## 셰이더에 넣는 칸마다의 바람. PropShadow 도 읽는다
func winds() -> PackedFloat32Array:
	var list := PackedFloat32Array()
	list.resize(mini(cloth_rects.size(), MAX_RECTS))
	list.fill(wind)
	return list


## 셰이더에 넣는 칸들 (x, y, 너비, 높이)
func rect_vectors() -> Array[Vector4]:
	var list: Array[Vector4] = []
	for r in cloth_rects.slice(0, MAX_RECTS):
		list.append(Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
	return list


func _apply() -> void:
	var m := material as ShaderMaterial
	if m == null or not is_node_ready():
		return
	var rects := rect_vectors()
	var moves := motions()
	var pushes := winds()
	m.set_shader_parameter(&"count", rects.size())
	rects.resize(MAX_RECTS)
	moves.resize(MAX_RECTS)
	pushes.resize(MAX_RECTS)
	m.set_shader_parameter(&"rects", rects)
	m.set_shader_parameter(&"motions", moves)
	m.set_shader_parameter(&"winds", pushes)
	m.set_shader_parameter(&"fold", fold if style == Style.FLUTTER and amount > 0.0 else 0.0)


## 바닥 그림에 걸린 깊이 안개(BattleMood 가 시간대마다 바꿈)를 거리만큼 따라 한다
func _follow_fog() -> void:
	var p := get_parent() as CanvasItem
	var from := p.material as ShaderMaterial if p else null
	var m := material as ShaderMaterial
	if m == null or from == null or from.shader != BattleMood.DEPTH_FOG_SHADER:
		return
	var color: Variant = from.get_shader_parameter(&"haze")
	var fog_amount: Variant = from.get_shader_parameter(&"amount")
	if color == null or fog_amount == null:
		return
	var fog := Vector4(color.r, color.g, color.b, fog_amount * distance)
	if fog == _fog:
		return
	_fog = fog
	m.set_shader_parameter(&"haze", color)
	m.set_shader_parameter(&"haze_amount", fog.w)
