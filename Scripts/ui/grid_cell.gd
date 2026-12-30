@tool
class_name GridCell
extends Control
## 전투 격자의 칸 하나. 전투 화면(battle_screen)이 격자 크기만큼 grid_cell.tscn 을 복제해서 깔거나,
## 격자판(battle_board.tscn)의 칸으로 쓴다.
## 칸 색으로 "이동 가능 / 대상 가능 / 범위 강조"를 표시하고, 클릭하면 어느 편의 어느 칸인지 알린다.
##
## 격자판의 칸은 네 꼭짓점을 가진 사각형(quad)으로 그려지고 클릭도 그 모양만 받는다.
## 기본 격자의 칸은 quad 가 비어 있어 네모 그대로다.
## 에디터에서도 모양이 보이도록 @tool.

## 표시 종류
enum Mark {
	NONE,    ## 표시 없음
	MOVE,    ## 이동할 수 있는 칸
	TARGET,  ## 적 행동 예고에 마우스를 올렸을 때 그 적의 대상이 있는 칸
	AREA,    ## 조준 화살표가 닿았을 때 맞는 유닛이 있는 칸
	PICK,    ## 이동·덮치기에서 지금 마우스를 올린 칸 (여기로 간다)
}

## 칸이 눌렸을 때. side = BattleTypes.Side, cell = 격자 좌표 (x 열, y 행)
signal pressed(side: int, cell: Vector2i)
## custom_corners 가 바뀌었을 때. 격자판이 받아서 칸을 다시 배치한다
signal custom_corners_changed

## 모서리 표시 색. cell_texture 가 있으면 그림 색(곱하기)으로 쓴다 — 흰색이면 그림 그대로
@export var fill_color: Color = Color(0.16470589, 0.15294118, 0.2, 1):
	set(value):
		fill_color = value
		queue_redraw()

## 칸 그림. 칸 모양(사각형)대로 펴서 그린다. 비우면 모서리 표시를 그린다 (2026-12-24 사용자 결정, 기본)
@export var cell_texture: Texture2D:
	set(value):
		cell_texture = value
		queue_redraw()

## 표시 종류별 덧칠 색 (씬 인스펙터에서 바꿀 수 있다)
@export var mark_colors: Dictionary = {
	Mark.NONE: Color(0, 0, 0, 0),
	Mark.MOVE: Color(0.35, 0.8, 0.95, 0.35),
	Mark.TARGET: Color("ff33286b"),
	Mark.AREA: Color(1.0, 0.55, 0.2, 0.55),
	Mark.PICK: Color("ffb93c8c"),
}
## 지금 차례인 유닛이 선 칸의 색. 다른 표시가 있으면 그 표시가 이긴다
@export var active_color := Color("ffb93c3d")

## 모서리 표시의 진하기 (0 = 안 보임). 격자판의 칸은 판(BattleBoard.corner_strength)이 정하므로 인스펙터에는 내놓지 않는다
var corner_strength := 0.5:
	set(value):
		corner_strength = value
		queue_redraw()

## 아무 표시도 그리지 않는다 (전투가 끝나 칸이 자리로만 쓰일 때)
var bare := false:
	set(value):
		bare = value
		queue_redraw()

## 직접 잡은 네 꼭짓점 (판 기준 좌표, 왼쪽 위부터 시계 방향).
## 비어 있거나 4개가 아니면 판의 네 모서리로 자동 계산한다. 격자판 칸에서만 쓴다
@export var custom_corners: PackedVector2Array:
	set(value):
		custom_corners = value
		custom_corners_changed.emit()

## 배경 그림의 픽셀 한 칸 크기 (1920×1080 기준 640×360 그림)
const PIXEL := 3.0
## 모서리 표시가 변을 따라 뻗는 길이 (변 길이 대비). 원근으로 납작한 세로 변은 더 길게 잡는다
const CORNER_ACROSS := 0.16
const CORNER_DOWN := 0.34
## 표시 아래에 까는 어두운 픽셀. 밝은 바닥과 빗줄기 속에서도 읽히게 한다
const CORNER_SHADOW := Color(0.02, 0.02, 0.05, 0.65)

## 표시한 칸 테두리: 표시 색보다 밝은 정도와 진하기
const EDGE_LIGHTEN := 0.35
const EDGE_ALPHA := 0.9
## 지금 차례인 유닛의 칸: 바닥은 옅게, 테두리는 등불색 그대로 또렷하게
const ACTIVE_LIGHTEN := 0.12

## 이 칸이 속한 편 (BattleTypes.Side)
var side: int = BattleTypes.Side.ALLY
## 이 칸의 격자 좌표
var cell: Vector2i
## 지금 모양의 네 꼭짓점 (칸 기준 좌표). 비어 있으면 칸 네모 전체
var quad: PackedVector2Array
## 지금 차례인 유닛이 서 있는지
var active := false:
	set(on):
		if active != on:
			active = on
			queue_redraw()

var _mark_color := Color(0, 0, 0, 0)  # 지금 덧칠 색
var _lifted := false  # 표시를 조준 판(AimVeil)이 대신 그리는지


## 어느 편의 어느 칸인지 정한다 (복제한 직후 화면이 부른다).
func setup(cell_side: int, at: Vector2i) -> void:
	side = cell_side
	cell = at


## 칸 표시를 바꾼다 (Mark 값). lifted 면 표시를 칸이 그리지 않는다 — 배경을 덮은 조준 판이 그 위에 그린다 (AimVeil).
func set_mark(kind: int, lifted := false) -> void:
	_mark_color = mark_colors.get(kind, Color(0, 0, 0, 0))
	_lifted = lifted
	queue_redraw()


## 지금 덧칠 색 (테스트용)
func mark_color() -> Color:
	return _mark_color


## 판 기준 네 꼭짓점으로 칸 모양을 정한다. 칸의 위치·크기는 그 경계 상자가 된다.
func apply_quad(board_quad: PackedVector2Array) -> void:
	# 1. 네 점을 모두 담는 경계 상자를 구한다
	var box := Rect2(board_quad[0], Vector2.ZERO)
	for p in board_quad:
		box = box.expand(p)
	position = box.position
	size = box.size
	# 2. 꼭짓점을 칸 기준 좌표로 옮긴다
	var local := PackedVector2Array()
	for p in board_quad:
		local.append(p - box.position)
	quad = local
	queue_redraw()


## 칸 기준 중심. 유닛 박스를 놓을 자리. 사각형이면 경계 상자 중심이 아니라 네 꼭짓점 평균이다.
func center() -> Vector2:
	if quad.is_empty():
		# 기본 격자는 배치 전이라 size 가 0 일 수 있어 최소 크기도 본다
		return size.max(custom_minimum_size) * 0.5
	var sum := Vector2.ZERO
	for p in quad:
		sum += p
	return sum / quad.size()


## 칸 그림의 네 꼭짓점 uv (왼쪽 위부터 시계 방향 = quad 꼭짓점 순서). 그림을 사각형 모양대로 펴서 그린다
static func quad_uvs() -> PackedVector2Array:
	return PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])


## 지금 모양을 색으로 채울 수 있는지. 꼭짓점이 꼬이거나 일직선이면 false.
func can_fill() -> bool:
	return quad.is_empty() or not Geometry2D.triangulate_polygon(quad).is_empty()


## 이동 표시와 별개로 공격이 닿을 칸에 경고 테두리를 유지한다.
var danger := 0
@onready var _danger_mark: DangerMark = $DangerMark  # 캐릭터 위에 그리는 귀퉁이 표시


## 이 칸을 칠 공격이 몇 번 오는지 (0 = 붉은 표시 없음)
func set_danger(count: int) -> void:
	if danger != count:
		danger = count
		_show_danger()
		queue_redraw()


func _show_danger() -> void:
	_danger_mark.show_danger(corner_pixels(corners(), _pixel_origin()), danger > 0)


func _draw() -> void:
	if bare:
		return
	_draw_base()
	if danger <= 0:
		return
	# 붉은 바닥만 여기서(캐릭터 아래) 그린다. 귀퉁이 표시는 캐릭터 위의 DangerMark 가 그린다.
	# 칸 크기가 나중에 정해지는 기본 격자도 맞도록 그릴 때마다 모양을 넘긴다
	var points := corners()
	draw_colored_polygon(points, Color("ff332866"))
	_show_danger()


## 칸의 네 꼭짓점 (칸 기준 좌표). 기본 격자는 칸 네모
func corners() -> PackedVector2Array:
	if quad.is_empty():
		return PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)])
	return quad.duplicate()


func _draw_base() -> void:
	var points := corners()
	# 1. 꼬인 모양은 채울 수 없으니 외곽선만 그린다 (드래그 도중에 생길 수 있음)
	if not can_fill():
		points.append(points[0])
		draw_polyline(points, fill_color, 2.0)
		return
	# 2. 칸 그림이 있으면 그림을 펴서 그리고 표시 색을 덧칠한다
	if cell_texture:
		draw_colored_polygon(points, fill_color, quad_uvs(), cell_texture)
		if not _lifted:
			paint_mark(self)
		return
	# 3. 없으면 표시 색을 픽셀에 맞춰 채우고, 네 귀퉁이에 그림자와 밝은 표시를 차례로 그린다
	if not _lifted:
		paint_mark(self)
	if corner_strength <= 0.0:
		return
	var dots := corner_pixels(points, _pixel_origin())
	for d in dots:
		draw_rect(Rect2(d + Vector2(0, PIXEL), Vector2.ONE * PIXEL), Color(CORNER_SHADOW, CORNER_SHADOW.a * corner_strength))
	for d in dots:
		draw_rect(Rect2(d, Vector2.ONE * PIXEL), Color(fill_color, fill_color.a * corner_strength))


## 표시 색을 on 에 그린다 (on 의 그리기 좌표 = 이 칸의 좌표). on 은 이 칸 자신이거나 조준 판(AimVeil)이다.
## strength: 진하기 (1 = mark_colors 그대로)
func paint_mark(on: CanvasItem, strength := 1.0) -> void:
	var color := _mark_color if _mark_color.a > 0.0 or not active else active_color
	if color.a <= 0.0 or not can_fill():
		return
	var points := corners()
	# 칸 그림이 있으면 모양대로 덧칠만 한다
	if cell_texture:
		on.draw_colored_polygon(points, Color(color, color.a * strength))
		return
	for r in fill_rects(points, _pixel_origin()):
		on.draw_rect(r, Color(color, color.a * strength))
	# 칸마다 안쪽에 밝은 테두리: 옆 칸과 색이 이어져도 몇 칸인지 바로 세어진다 (2026-12-25 사용자 결정)
	for d in edge_pixels(points, _pixel_origin()):
		on.draw_rect(Rect2(d, Vector2.ONE * PIXEL), Color(color.lightened(EDGE_LIGHTEN if _mark_color.a > 0.0 else ACTIVE_LIGHTEN), EDGE_ALPHA * strength))


## 배경 씬에서 이 칸이 놓인 자리. 화면이 흔들리는 동안 다시 그려도 표시가 떨리지 않게 전역 좌표 대신 쓴다
func _pixel_origin() -> Vector2:
	var board := get_parent() as Control
	return position + (board.position if board else Vector2.ZERO)


## 네 귀퉁이 표시의 픽셀 자리들 (칸 기준 좌표, 한 칸 = PIXEL, 겹치는 자리는 한 번만).
## points = 왼쪽 위부터 시계 방향 네 꼭짓점, origin = 픽셀 격자 원점에서 본 칸의 자리
static func corner_pixels(points: PackedVector2Array, origin: Vector2) -> PackedVector2Array:
	var seen := {}
	for i in 4:
		# 짝수 번 변(위·아래)은 가로, 홀수 번 변(양옆)은 세로
		var next := CORNER_ACROSS if i % 2 == 0 else CORNER_DOWN
		var prev := CORNER_DOWN if i % 2 == 0 else CORNER_ACROSS
		_line_pixels(points[i], points[i].lerp(points[(i + 1) % 4], next), origin, seen)
		_line_pixels(points[i], points[i].lerp(points[(i + 3) % 4], prev), origin, seen)
	var out := PackedVector2Array()
	for p: Vector2i in seen:
		out.append(Vector2(p) * PIXEL - origin)
	return out


## 표시한 칸의 테두리 픽셀 자리들 (칸 기준 좌표). 이웃 칸 테두리와 겹치지 않게 한 픽셀쯤 안쪽에 그린다
static func edge_pixels(points: PackedVector2Array, origin: Vector2) -> PackedVector2Array:
	var mid := (points[0] + points[1] + points[2] + points[3]) * 0.25
	var inner := PackedVector2Array()
	for p in points:
		# 옆 변은 기울어 있어서 가로로는 두 픽셀 들인다
		inner.append(p + Vector2(signf(mid.x - p.x) * PIXEL * 2.0, signf(mid.y - p.y) * PIXEL))
	var seen := {}
	for i in 4:
		_line_pixels(inner[i], inner[(i + 1) % 4], origin, seen)
	var out := PackedVector2Array()
	for p: Vector2i in seen:
		out.append(Vector2(p) * PIXEL - origin)
	return out


## a 에서 b 앞까지의 선이 지나는 픽셀을 seen 에 담는다
static func _line_pixels(a: Vector2, b: Vector2, origin: Vector2, seen: Dictionary) -> void:
	var from := ((a + origin) / PIXEL).round()
	var to := ((b + origin) / PIXEL).round()
	var steps := int(maxf(absf(to.x - from.x), absf(to.y - from.y)))
	for i in steps:
		seen[Vector2i(from.lerp(to, float(i) / steps).round())] = true


## 볼록한 모양의 안쪽을 채우는 가로줄들 (칸 기준 좌표, 높이 = PIXEL). 칸마다 직접 잡은 모양도 되게 줄마다 양 끝을 구한다.
## 화살표(TargetArrow)도 이것으로 그린다
static func fill_rects(points: PackedVector2Array, origin: Vector2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var top := INF
	var bottom := -INF
	for p in points:
		top = minf(top, p.y + origin.y)
		bottom = maxf(bottom, p.y + origin.y)
	for row in range(roundi(top / PIXEL), roundi(bottom / PIXEL)):
		# 줄 가운데 높이에서 네 변과 만나는 왼쪽 끝·오른쪽 끝
		var y := (row + 0.5) * PIXEL - origin.y
		var left := INF
		var right := -INF
		for i in points.size():
			var a := points[i]
			var b := points[(i + 1) % points.size()]
			if (a.y <= y) != (b.y <= y):
				var x := lerpf(a.x, b.x, (y - a.y) / (b.y - a.y))
				left = minf(left, x)
				right = maxf(right, x)
		if right <= left:
			continue
		var from := roundf((left + origin.x) / PIXEL) * PIXEL - origin.x
		var to := roundf((right + origin.x) / PIXEL) * PIXEL - origin.x
		out.append(Rect2(from, row * PIXEL - origin.y, to - from, PIXEL))
	return out


## 클릭 판정: 사각형 안쪽만 받는다 (이웃 칸과 경계 상자가 겹쳐도 정확한 칸이 눌린다).
func _has_point(point: Vector2) -> bool:
	if quad.is_empty():
		return Rect2(Vector2.ZERO, size).has_point(point)
	return Geometry2D.is_point_in_polygon(point, quad)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit(side, cell)
		accept_event()
