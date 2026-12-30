class_name StatusColumn
extends Control
## 전투 화면 한쪽의 유닛 줄 묶음 (`status_column.tscn`). 자식으로 넣은 UnitStatusRow 를 위에서부터 쌓는다.
## 줄 끝이 이 칸의 아래 끝(격자 첫 행 위)을 넘으면 상태 기호가 가장 많은 줄부터 한 줄씩 접는다 (+N).

## 기호 줄을 뺀 한 사람의 높이 (px)
@export var base_height := 105
## 사람 사이 (px)
@export var gap := 9
## 기호 한 줄의 높이 (px)
@export var line_height := 36
@export_group("사람이 많을 때")  # i18n-ignore (인스펙터 묶음 이름)
## 이 수부터 촘촘하게 쌓는다
@export var many := 4
## 촘촘할 때 기호 줄을 뺀 한 사람의 높이 (px)
@export var many_base_height := 99
## 촘촘할 때 사람 사이 (px)
@export var many_gap := 3
@export_group("움직임")  # i18n-ignore (인스펙터 묶음 이름)
## 줄이 새 자리로 따라가는 시간 (초). 작을수록 빠르다
@export var follow_time := 0.045

# 줄 → 가야 할 y
var _goal := {}
var _dirty := true


## 줄마다 보일 기호 줄 수를 정한다. needed = 줄마다 필요한 수, limit = 전체 높이.
## 넘치면 가장 긴 줄부터 하나씩 줄이고, 1 아래로는 줄이지 않는다
static func fold(needed: PackedInt32Array, line: int, base: int, between: int, limit: int) -> PackedInt32Array:
	var out := needed.duplicate()
	var total := -between
	for n in out:
		total += base + n * line + between
	while total > limit:
		# 가장 긴 줄 (같으면 위쪽)
		var longest := 0
		for i in out.size():
			if out[i] > out[longest]:
				longest = i
		if out.is_empty() or out[longest] <= 1:
			break
		out[longest] -= 1
		total -= line
	return out


func _ready() -> void:
	resized.connect(func(): _dirty = true)
	child_order_changed.connect(func(): _dirty = true)


func _process(delta: float) -> void:
	if _dirty:
		arrange()
	# 새 자리로 부드럽게
	for r: UnitStatusRow in _goal:
		if is_instance_valid(r) and r.position.y != _goal[r]:
			var y := lerpf(r.position.y, _goal[r], 1.0 - exp(-delta / follow_time))
			r.position.y = _goal[r] if absf(y - _goal[r]) < 1.5 else y


## 넣은 줄 전부 (사라진 적 포함)
func rows() -> Array[UnitStatusRow]:
	var out: Array[UnitStatusRow] = []
	for c in get_children():
		if c is UnitStatusRow:
			out.append(c)
	return out


## 줄 높이와 자리를 다시 정한다. instant 면 움직임 없이 바로
func arrange(instant := false) -> void:
	_dirty = false
	# 1. 보이는 줄마다 필요한 기호 줄 수
	var shown: Array[UnitStatusRow] = []
	var needed := PackedInt32Array()
	for r in rows():
		if not r.layout_changed.is_connected(_on_layout_changed):
			r.layout_changed.connect(_on_layout_changed)
		if r.visible:
			shown.append(r)
			needed.append(r.needed_lines())
	# 2. 넘치면 접는다. 펼친 줄은 전부 보인다
	var tight := shown.size() >= many
	var base := many_base_height if tight else base_height
	var between := many_gap if tight else gap
	var lines := fold(needed, line_height, base, between, int(size.y))
	# 3. 위에서부터 쌓는다
	var old := _goal
	_goal = {}
	var y := 0.0
	for i in shown.size():
		var r := shown[i]
		r.lay_out(base, line_height, needed[i] if r.opened else lines[i])
		_goal[r] = y
		if instant or not old.has(r):
			r.position = Vector2(0, y)
		y += r.size.y + between


func _on_layout_changed() -> void:
	_dirty = true
