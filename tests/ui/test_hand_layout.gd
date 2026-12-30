extends GutTest
# HandLayout: 손패 카드 자리 계산과 새 손패 ↔ 기존 카드 노드 짝짓기 (드로우 연출 2026-12-10)

func test_xs_centered_with_gap():
	assert_eq(HandLayout.xs(3, 100, 1160, 8), [422.0, 530.0, 638.0] as Array[float])

func test_xs_overlap_when_too_wide():
	var xs := HandLayout.xs(12, 200, 1160, 8)
	assert_eq(xs.size(), 12)
	assert_almost_eq(xs[0], 0.0, 0.001)
	assert_almost_eq(xs[11], 960.0, 0.001)
	for i in range(1, 12):
		assert_almost_eq(xs[i] - xs[i - 1], 960.0 / 11.0, 0.001)

func test_xs_single_and_empty():
	assert_eq(HandLayout.xs(1, 200, 1160, 8), [480.0] as Array[float])
	assert_eq(HandLayout.xs(0, 200, 1160, 8), [] as Array[float])

func test_pair_up_keeps_order_and_duplicates():
	assert_eq(HandLayout.pair_up(["a", "b", "a"], ["a", "a", "c"]), [0, 2, -1] as Array[int])

func test_pair_up_removed_card():
	assert_eq(HandLayout.pair_up(["a", "b", "c"], ["a", "c"]), [0, 2] as Array[int])

func test_pair_up_all_new():
	assert_eq(HandLayout.pair_up([], ["a", "b"]), [-1, -1] as Array[int])


func test_can_land_on_the_dot_grid():
	# 네 장이면 가운데 정렬 자리가 112.5 → 한 점(3px)의 배수로 맞춘다
	assert_eq(HandLayout.xs(4, 210, 1092, 9, 3.0), [114.0, 333.0, 552.0, 771.0] as Array[float])
	for n in range(1, 9):
		for x in HandLayout.xs(n, 210, 1092, 9, 3.0):
			assert_almost_eq(fposmod(x, 3.0), 0.0, 0.001, "%d장" % n)
