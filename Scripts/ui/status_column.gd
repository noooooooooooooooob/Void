class_name StatusColumn
extends Control
## 전투 화면 한쪽의 유닛 줄 묶음 (`status_column.tscn`). 자식으로 넣은 UnitStatusRow 를 위에서부터 쌓는다.
## 줄마다 기호는 max_lines 줄까지만 보이고 나머지는 +N 으로 접힌다. 그래도 이 칸의 아래 끝(격자 첫 행 위)을 넘으면
## 기호가 가장 많은 줄부터 한 줄씩 더 접는다.

## 기호 줄을 뺀 한 사람의 높이 (px)
@export var base_height := 36
## 사람 사이 (px). 붓질이 한 덩어리로 붙지 않게 띄운다 (사용자 결정 2026-12-30)
@export var gap := 24
## 기호 한 줄의 높이 (px)
@export var line_height := 36
## 한 사람의 기호를 몇 줄까지 보일지. +N 에 마우스를 올리면 그 줄만 전부 펼친다
@export var max_lines := 1
@export_group("사람이 많을 때")  # i18n-ignore (인스펙터 묶음 이름)
## 이 수부터 촘촘하게 쌓는다
@export var many := 6
## 촘촘할 때 사람 사이 (px)
@export var many_gap := 6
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
			# 기호가 없어도 한 줄은 비워 둔다 (얼굴이 들어가고, 상태가 붙어도 줄들이 안 밀리게)
			needed.append(maxi(r.needed_lines(), 1))
	# 2. 넘치면 접는다. 펼친 줄은 전부 보인다
	var between := many_gap if shown.size() >= many else gap
	var short := PackedInt32Array()
	for n in needed:
		short.append(mini(n, max_lines))
	var lines := fold(short, line_height, base_height, between, int(size.y))
	# 3. 위에서부터 쌓는다
	var old := _goal
	_goal = {}
	var y := 0.0
	for i in shown.size():
		var r := shown[i]
		r.lay_out(base_height, line_height, needed[i] if r.opened else lines[i])
		_goal[r] = y
		if instant or not old.has(r):
			r.position = Vector2(0, y)
		y += r.size.y + between


func _on_layout_changed() -> void:
	_dirty = true
