@tool
class_name HealOrbs
extends BloodBurst
## 적에게서 날아 들어오는 빛나는 회복 알갱이 (2026-12-27). 홍연 흡혈 연출에서 제자리로 돌아온 뒤에 쓴다.
## 쓰는 법: 연출 씬 루트 바로 아래에 Scenes/performances/heal_orbs.tscn 을 받는 쪽 몸 가운데에 놓고,
## 나오는 자리(적 몸 가운데)에는 Marker2D 를 역시 루트 바로 아래에 두어 source 에 넣는다.
## 그러면 둘 다 실제 칸 자리에 맞춰져서 적이 멀리 있어도 그 적에게서 날아온다. 시각은 다른 이펙트처럼 puff 키로 정한다.
## 알갱이 모양·색은 씬의 Orb(꼬리 Trail·빛무리 Halo·알맹이 Core)에서 고친다.

## 알갱이가 나오는 자리의 노드 (보통 적 몸 가운데의 Marker2D)
@export var source: NodePath
## 알갱이 수
@export_range(1, 40) var count := 10
## 알갱이 하나가 날아오는 시간 (초)
@export var fly_time := 0.45
## 첫 알갱이와 마지막 알갱이의 출발 시각 차이 (초)
@export var stagger := 0.25
## 나오는 자리가 흩어지는 폭 (픽셀)
@export var scatter := 26.0
## 날아오는 길이 위아래로 휘는 최대 높이 (픽셀)
@export var arc := 90.0
## 꼬리 길이 (지난 위치를 몇 프레임까지 잇는지)
@export var trail_points := 9

## 나오는 자리 (이 노드 기준). puff 가 source 에서 구해 복제본에 넘긴다
@export_storage var from_offset := Vector2.ZERO

var _orbs: Array[Dictionary] = []  # 날고 있는 알갱이: node, from, bend, wait(출발까지 남은 초), age, past(지난 위치)


func _ready() -> void:
	# 틀은 복제용이라 보이지 않는다
	$Orb.visible = false
	set_process(not _orbs.is_empty())


## 타임라인 키: 지금 적 자리를 재어 알갱이를 날린다
func puff() -> void:
	var s := get_node_or_null(source) as Node2D
	if s == null:
		push_warning("HealOrbs: source 가 비어 있어 나올 자리를 몰라요")
		return
	from_offset = to_local(s.global_position)
	super()


## 틀(Orb)을 count 개 복제해 출발 시각·자리·휘는 정도를 정한다
func _burst() -> void:
	for i in count:
		var o := $Orb.duplicate() as Node2D
		add_child(o)
		var from := from_offset + Vector2.from_angle(randf() * TAU) * randf() * scatter
		# 위아래로 번갈아 휘어 한 줄로 겹치지 않게
		var bend := randf_range(0.3, 1.0) * arc * (-1.0 if i % 2 == 0 else 0.6)
		_orbs.append({"node": o, "from": from, "bend": bend, "wait": stagger * i / maxf(count - 1, 1), "age": 0.0, "past": PackedVector2Array()})
	set_process(true)


func _process(delta: float) -> void:
	for o in _orbs.duplicate():
		if o.wait > 0.0:
			o.wait -= delta
			continue
		o.age += delta
		var t: float = o.age / fly_time
		var node: Node2D = o.node
		if t >= 1.0:
			_orbs.erase(o)
			node.queue_free()
			continue
		node.visible = true
		node.position = path_point(o.from, o.bend, t)
		# 적 몸에서 부풀며 나오고, 닿을 때 몸으로 스며들듯 작아진다
		node.scale = Vector2.ONE * smoothstep(0.0, 0.2, t) * (1.0 - 0.6 * smoothstep(0.8, 1.0, t))
		_draw_trail(o)
	if _orbs.is_empty():
		queue_free()


## 날아오는 길 위의 자리. t 0 = 나온 자리, 1 = 받는 쪽(원점). 처음엔 느리게 떠오르다 갈수록 빨라진다
static func path_point(from: Vector2, bend: float, t: float) -> Vector2:
	var u := pow(clampf(t, 0.0, 1.0), 1.7)
	var side := Vector2(0, bend)
	return from.bezier_interpolate(from + side, from * 0.4 + side, Vector2.ZERO, u)


## 지난 위치를 이어 꼬리를 그린다 (Trail 은 알갱이의 자식이라 알갱이 기준 좌표로 바꾼다)
func _draw_trail(o: Dictionary) -> void:
	var past: PackedVector2Array = o.past
	past.append(o.node.position)
	if past.size() > trail_points:
		past = past.slice(past.size() - trail_points)
	o.past = past
	var line := o.node.get_node(^"Trail") as Line2D
	var size := maxf(o.node.scale.x, 0.01)
	var pts := PackedVector2Array()
	for p in past:
		pts.append((p - o.node.position) / size)
	line.points = pts
