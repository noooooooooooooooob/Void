extends GutTest
# 자동 플레이 스모크: 봇이 실제 데이터로 끝까지 돌아도 멈추거나 판정이 어긋나지 않는지.
# 설계 docs/superpowers/specs/2026-12-10-auto-play-smoke-design.md

const SEEDS := [1, 2, 3]
const REQUEST_DIR := "res://requests"


func _requests() -> Array[RequestData]:
	var out: Array[RequestData] = []
	for path in ResDir.tres_paths(REQUEST_DIR):
		var r := load(path) as RequestData
		if r:
			out.append(r)
	return out


func test_there_are_requests_to_play():
	assert_gt(_requests().size(), 0)


func test_every_request_runs_to_an_end():
	var tally := {"clear": 0, "fail": 0, "stuck": 0}
	for request in _requests():
		for s in SEEDS:
			var bot := AutoPlayer.new(s)
			var result := bot.play_request(request, s)
			tally[result] += 1
			assert_ne(result, "stuck", "%s seed %d 멈춤" % [request.loc_title(), s])
			assert_eq(bot.problems, PackedStringArray(), "%s seed %d" % [request.loc_title(), s])
	gut.p("자동 플레이 결과: %s" % tally)


# 봇이 멈춤을 정말 잡는지: 아무도 행동하지 않는 전투 (빈 라운드 한도)
func test_bot_reports_a_stalled_battle():
	var slot := func(cell: Vector2i) -> BattleSlot:
		var d := UnitData.new()
		d.actions_per_round = 0
		var s := BattleSlot.new()
		s.unit = d
		s.cell = cell
		return s
	var data := BattleData.new()
	data.allies.assign([slot.call(Vector2i(3, 1))])
	data.enemies.assign([slot.call(Vector2i(3, 1))])
	var bot := AutoPlayer.new(1)
	assert_eq(bot.play_battle(BattleSession.new(data, [], 1)), -1)
	assert_eq(bot.problems.size(), 1)


func test_test_battle_runs_to_an_end():
	for s in SEEDS:
		var bot := AutoPlayer.new(s)
		var winner := bot.play_battle(BattleSession.new(load("res://battles/test_battle.tres"), [], s))
		assert_ne(winner, -1, "시험 전투 seed %d 멈춤" % s)
		assert_eq(bot.problems, PackedStringArray())
