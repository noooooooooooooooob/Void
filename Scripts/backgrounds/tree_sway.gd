@tool
class_name TreeSway
extends Node
## 배경 그림에 그려진 나무를 바람에 흔든다. 부품 tree_sway.tscn 의 루트 (Scenes/backgrounds/parts/).
## 나무가 그려진 바닥 그림(예: Terrace, 재질 depth_fog)의 **자식**으로 둔다.
## 바람이 불 때마다 가지가 통째로 살짝 밀렸다가 돌아와 멈추고, 잎은 작은 다발이 저마다 1픽셀씩 까딱인다.
## 설계 docs/superpowers/specs/2026-12-23-tree-sway-design.md

## 셰이더에 넘기는 최근 바람의 수 (배열 크기). 그보다 오래된 바람은 이미 멎었다
const PUFFS := 4
## 가지가 잎보다 늦게 움직이는 시간 (초). 무거워서
const BRANCH_DELAY := 0.15

## 바람 한 번에 가지 끝이 밀리는 폭 (그림 픽셀, 0 = 가지는 안 움직임)
@export_range(0.0, 4.0, 0.1) var branch := 1.5
## 바람이 한창일 때 까딱이는 잎 다발의 비율 (0 = 잎은 안 움직임, 1 = 거의 다)
@export_range(0.0, 1.0, 0.05) var leaves := 1.0
## 바람이 부는 간격 (초). 실제 간격과 세기는 매번 조금씩 다르다
@export_range(1.5, 20.0, 0.1) var interval := 3.8
## 잎 다발 지도 (Art_src/backgrounds/mountain_shrine/make_tree_sway.py 가 만듦)
@export var leaf_map: Texture2D
## 가지를 따라 움직일 것들: 나무에 걸린 줄(ClothSway), 바닥 그림자(PropShadow)
@export var followers: Array[NodePath] = []

@export_group("가지 자리 (그림 픽셀)")
## 가지가 줄기에 붙은 자리. 여기를 축으로 돈다
@export var pivot := Vector2(150, 60)
## 거기서 가지 끝까지의 거리
@export var reach := 195.0

var _time := 0.0  # 바람 시계 (초)


func _process(delta: float) -> void:
	_time += delta
	update()


## 지금 부는 바람으로 바닥 그림과 따라 움직일 것들의 셰이더를 맞춘다
func update() -> void:
	var list := puffs(_time, interval)
	var turn := branch * swing(list)
	var p := get_parent() as CanvasItem
	var ground := p.material as ShaderMaterial if p else null
	if ground:
		_send_branch(ground, turn)
		ground.set_shader_parameter(&"leaf_map", leaf_map)
		ground.set_shader_parameter(&"leaf_amount", leaves if leaf_map else 0.0)
		ground.set_shader_parameter(&"puffs", list)
	for path in followers:
		var f := get_node_or_null(path) as CanvasItem
		if f and f.material is ShaderMaterial:
			_send_branch(f.material, turn)


func _send_branch(m: ShaderMaterial, turn: float) -> void:
	m.set_shader_parameter(&"tree_turn", turn)
	m.set_shader_parameter(&"tree_pivot", pivot)
	m.set_shader_parameter(&"tree_reach", reach)


## 최근 바람들: x = 불기 시작한 뒤 지난 초, y = 세기 (0.55~1). 아직 안 분 것은 x 가 음수
static func puffs(time: float, every: float) -> PackedVector2Array:
	var list := PackedVector2Array()
	var latest := floori(time / every)
	for k in PUFFS:
		var i := latest - k
		var start := (i + 0.5 * _luck(i)) * every
		list.append(Vector2(time - start, 0.55 + 0.45 * _luck(i + 40)))
	return list


## 바람들에 가지가 밀린 정도: 0.5초쯤에 밀렸다가 작게 되돌며 멎는다 (1 = 센 바람에 밀린 끝쯤)
static func swing(list: PackedVector2Array) -> float:
	var sum := 0.0
	for puff in list:
		var t := puff.x - BRANCH_DELAY
		if t > 0.0:
			sum += puff.y * smoothstep(0.0, 0.5, t) * exp(-0.95 * t) * sin(2.7 * t) * 1.75
	return sum


## 바람 번호마다 정해진 무작위 값 (0~1)
static func _luck(i: int) -> float:
	return fposmod(sin(i * 91.7 + 3.1) * 4375.85, 1.0)
