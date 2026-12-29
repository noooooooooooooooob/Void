class_name StageNodeView
extends Node2D
## 공허 지도의 육각 칸 하나를 그리는 화면 부품. stage_node_view.tscn 의 스크립트.
## StageMap 이 칸 수만큼 instantiate 해서 set_node() 로 데이터를 넣고, 진행에 따라 show_state() 로 상태를 바꾼다.
## 그림은 전부 씬의 노드이고(%Icons 아래 = 종류 이름과 같은 노드), 이 스크립트는 켜고 끄고 색만 바꾼다.

## 종류별 화면 이름. 순서 = StageNode.Kind
const KIND_KEYS := ["UI_STAGE_KIND_START", "UI_STAGE_KIND_BATTLE", "UI_STAGE_KIND_EVENT", "UI_STAGE_KIND_SHOP", "UI_STAGE_KIND_BOSS", "UI_STAGE_KIND_REST", "UI_STAGE_KIND_ELITE", "UI_STAGE_KIND_CRYSTAL", "UI_STAGE_KIND_LOOT"]
## 씬에 그린 육각형의 한 변 (px). 화면의 칸 크기에 맞춰 이 비율로 키운다
const DRAWN_SIZE := 66.0

## 공허에 잠긴 땅 / 정화한 땅 / 무엇인지 모르는 땅 색
@export var void_color := Color("4a3f78")
@export var pure_color := Color("74a352")
@export var fog_color := Color("2a2447")
## 갈 수 있는 칸 테두리 / 평소 테두리 / 고른 길 테두리 색
@export var reach_color := Color("d9c48f")
@export var edge_color := Color("15132a")
@export var path_color := Color("ffffff")
## 색이 바뀌는 시간 (초)
@export var fade_time := 0.45

## 이 화면이 보여주는 칸 데이터
var node: StageNode
## 갈 수 있는 칸으로 표시 중인지 (테스트에서도 읽는다)
var reachable := false

var _base_scale := Vector2.ONE
var _fade: Tween


## 칸 데이터를 넣고 모양을 정한다. size = 육각형 한 변 (px), label = 칸 아래 이름표 (비우면 없음).
## ※ add_child 한 뒤에 불러야 한다
func set_node(p_node: StageNode, size: float, label: String) -> void:
	node = p_node
	_base_scale = Vector2.ONE * size / DRAWN_SIZE
	scale = _base_scale
	%NameLabel.text = label
	# 종류 이름과 같은 그림 하나만 켠다
	var kind_name: String = StageNode.Kind.keys()[node.kind]
	for icon: CanvasItem in %Icons.get_children():
		icon.visible = icon.name.to_upper() == kind_name
	for sprite: AnimatedSprite2D in [%Battle, %Elite]:
		sprite.play(&"idle")


## 지금 상태로 보이게 한다. known = 무엇인지 앎, pure = 정화한 땅, can_reach = 갈 수 있음.
## delay 는 정화 물결이 이 칸에 닿기까지의 시간 (초)
func show_state(known: bool, pure: bool, can_reach: bool, delay := 0.0) -> void:
	reachable = can_reach
	%Edge.default_color = reach_color if can_reach else edge_color
	%Edge.z_index = 1 if can_reach else 0
	if _fade:
		_fade.kill()
	_fade = create_tween().set_parallel()
	_fade.tween_property(%Tile, "color", pure_color if pure else (void_color if known else fog_color), fade_time).set_delay(delay)
	# 끝낸 칸은 그림이 사라진다 (입구는 남는다)
	var gone := node.cleared and node.kind != StageNode.Kind.START
	_fade.tween_property(%Icons, "modulate:a", 0.0 if gone else 1.0, fade_time).set_delay(delay)
	# 날씨: 무엇인지 아는, 아직 싸울 전투 칸에만. 효과가 없는 맑음은 표시하지 않는다
	var show_weather := known and not node.is_open() and node.weather != null and node.weather.has_effect()
	var shown_weather: WeatherData = node.weather if show_weather else null
	# 물결이 있으면 칸 그림과 같이 바뀌고, 없으면 바로 바꾼다
	if delay <= 0.0:
		%Weather.set_weather(shown_weather)
	_fade.tween_callback(func() -> void:
		%Weather.set_weather(shown_weather)
		%Fog.visible = not known
		%Icons.visible = known).set_delay(delay)


## 마우스를 올린 길에 든 칸을 밝힌다
func show_path(on: bool) -> void:
	%Edge.modulate = path_color if on else Color.WHITE
	%Edge.width = 7.0 if on else 4.0


## 정화 물결이 지나갈 때 한 번 튀어 오른다
func pop(delay: float) -> void:
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_property(self, "scale", _base_scale * 1.12, 0.12).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", _base_scale, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
