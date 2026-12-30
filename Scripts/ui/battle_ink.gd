class_name BattleInk
extends ColorRect
## 전투 화면의 가장자리를 덮는 먹 (`battle_screen.tscn` 의 InkFrame). 평소에는 위와 아래 구석에만 얇게 있고,
## 잠식이 오르면 옆에서도 밀려든다 (사용자 결정 2026-12-30).
## 두께·거칠기·모양은 재질(ink.gdshader)의 인스펙터에서 고친다. 이 스크립트는 두 가지만 한다:
##   1. 잠식이 오를수록 안쪽으로 번지게 하기
##   2. 격자 칸을 가리지 않게 얇게 하기 (배경마다 칸 자리가 달라서) — keep_clear

## 잠식 1 마다 먹이 안쪽으로 더 들어오는 정도 (px)
@export var spread_per_erosion := 9.0
## 잠식 1 마다 가장자리가 더 거칠어지는 정도 (px)
@export var rough_per_erosion := 3.0
## 잠식이 있을 때 양옆에 생기는 먹의 두께 (px). 잠식이 없으면 옆에는 먹이 없다
@export var side_margin := 6.0
## 이보다 큰 잠식은 이것과 같은 모양
@export var max_erosion := 3

## 지금 잠식 (0 = 없음)
var erosion := 0:
	set(v):
		if erosion != v:
			erosion = v
			_fit()

# 씬에 저장된 재질 값. 여기서부터 더하고 뺀다
var _margin: Vector4
var _spread: float
var _big: float
# 가리면 안 되는 점들 (화면 px)
var _keep := PackedVector2Array()


func _ready() -> void:
	_margin = _param("margin")
	_spread = _param("spread")
	_big = _param("big")
	resized.connect(_fit)
	_fit()


## 이 점들(격자 칸의 꼭짓점, 화면 px)을 가리지 않는다. 가려질 것 같으면 그 변의 먹을 얇게 한다
func keep_clear(points: PackedVector2Array) -> void:
	_keep = points
	_fit()


func _fit() -> void:
	if not is_node_ready():
		return
	# 1. 잠식만큼 번진다
	var level := clampi(erosion, 0, max_erosion)
	var spread := _spread + level * spread_per_erosion
	var big := _big + level * rough_per_erosion
	# 2. 가장자리에서 안쪽으로 가장 멀리 닿는 거리 (물결·거칠기·옅은 테두리까지)
	var reach: float = spread + big + _param("small") + _param("grain") + _param("soft")
	# 3. 옆: 먹의 두께를 줄이고, 그래도 닿으면 그 변에는 먹을 두지 않는다
	var margin := _margin
	if level > 0:
		margin.x = side_margin
		margin.z = side_margin
	var lift := 0.0
	var bottom: CurveTexture = _param("bottom_shape")
	for p in _keep:
		margin.x = minf(margin.x, p.x - reach)
		margin.z = minf(margin.z, size.x - p.x - reach)
		# 4. 아래: 모양은 그대로 두고 통째로 내린다
		lift = maxf(lift, reach - (size.y - margin.w - p.y - bottom.curve.sample(p.x / size.x)))
	_put("margin", Vector4(maxf(margin.x, -1.0), margin.y, maxf(margin.z, -1.0), margin.w))
	_put("bottom_lift", lift)
	_put("spread", spread)
	_put("big", big)


func _param(key: String) -> Variant:
	return (material as ShaderMaterial).get_shader_parameter(key)


func _put(key: String, value: Variant) -> void:
	(material as ShaderMaterial).set_shader_parameter(key, value)
