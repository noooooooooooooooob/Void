extends GutTest
# 격자 칸 (2026-12-24): 테두리 그림 대신 네 귀퉁이에만 배경과 같은 3px 픽셀 표시를 그린다.

const CELL := "res://Scenes/ui/battle_screen/grid_cell.tscn"
const BOARD := "res://Scenes/ui/battle_screen/battle_board.tscn"
const SLANTED := [Vector2(40, 0), Vector2(150, 0), Vector2(125, 60), Vector2(0, 60)]

func test_cell_scene_draws_corner_marks_not_art():
	var c = load(CELL).instantiate()
	autofree(c)
	assert_null(c.cell_texture)
	assert_eq(c.fill_color, Color.WHITE)

# 그림을 넣은 칸(garden_style)은 사각형 네 꼭짓점에 펴서 그린다: 왼쪽 위부터 시계 방향
func test_quad_uvs_follow_corner_order():
	assert_eq(GridCell.quad_uvs(), PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]))

func test_marks_sit_on_the_background_pixels():
	var origin := Vector2(396.4, 591.2)
	var dots := GridCell.corner_pixels(PackedVector2Array(SLANTED), origin)
	assert_gt(dots.size(), 20)
	for d in dots:
		var at := (d + origin) / GridCell.PIXEL
		assert_almost_eq(at, at.round(), Vector2.ONE * 0.01)

func test_marks_leave_the_middle_of_each_edge_empty():
	var dots := GridCell.corner_pixels(PackedVector2Array(SLANTED), Vector2.ZERO)
	for i in 4:
		var middle: Vector2 = (SLANTED[i] + SLANTED[(i + 1) % 4]) * 0.5
		var nearest := INF
		var at_corner := INF
		for d in dots:
			nearest = minf(nearest, d.distance_to(middle))
			at_corner = minf(at_corner, d.distance_to(SLANTED[i]))
		assert_gt(nearest, 6.0, "변 %d 가운데" % i)
		assert_lt(at_corner, 3.0, "귀퉁이 %d" % i)

func test_fill_stays_inside_the_cell():
	var rows := GridCell.fill_rects(PackedVector2Array(SLANTED), Vector2.ZERO)
	assert_eq(rows.size(), 20)
	assert_almost_eq(rows[0].position.x, 39.0, 3.0)
	assert_almost_eq(rows[-1].position.x, 0.0, 3.0)
	for i in rows.size() - 1:
		assert_almost_eq(rows[i].end.y, rows[i + 1].position.y, 0.01, "줄 사이 틈 없음")

func test_neighbours_share_an_edge():
	var b: BattleBoard = load(BOARD).instantiate()
	add_child_autofree(b)
	assert_almost_eq(b.cell_corners(1, 2)[1], b.cell_corners(2, 2)[0], Vector2.ONE * 0.01)

func test_board_strength_reaches_every_cell():
	var b: BattleBoard = load(BOARD).instantiate()
	add_child_autofree(b)
	assert_eq(b.get_node("Cell_2_2").corner_strength, 0.5)
	b.corner_strength = 0.8
	for c in b.get_children():
		if c is GridCell:
			assert_eq(c.corner_strength, 0.8)

# 산 신사는 시간대와 비로 화면이 어두워져서 표시를 더 진하게 한다
func test_shrine_marks_are_stronger():
	var bg = load("res://Scenes/backgrounds/mountain_shrine.tscn").instantiate()
	add_child_autofree(bg)
	for n in ["Ally Board", "Enemy Board"]:
		assert_almost_eq(bg.get_node(n).corner_strength, 0.85, 0.001, n)

# 표시한 칸의 테두리는 칸 안쪽에 있어 옆 칸 테두리와 겹치지 않는다
func test_mark_edges_of_neighbours_do_not_touch():
	var b: BattleBoard = load(BOARD).instantiate()
	add_child_autofree(b)
	b.corners = PackedVector2Array([Vector2(246, 467), Vector2(737, 467), Vector2(716, 790), Vector2(-55, 790)])
	var seen := {}
	for col in [1, 2]:
		for row in [1, 2]:
			var c: GridCell = b.get_node(BattleBoard.cell_name(col, row))
			var dots := GridCell.edge_pixels(c.quad, c.position)
			assert_gt(dots.size(), 40)
			for d in dots:
				var at := Vector2i(((d + c.position) / GridCell.PIXEL).round())
				assert_false(seen.has(at), "겹침 %s" % at)
			for d in dots:
				seen[Vector2i(((d + c.position) / GridCell.PIXEL).round())] = true
