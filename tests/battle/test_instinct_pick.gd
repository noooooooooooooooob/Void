extends GutTest
# 본능 고르기 대기·후보·고르기 (홍연 3단계, 2026-12-05)
# 설계: docs/superpowers/specs/2026-12-05-hongyeon-instincts-design.md

const A := BattleTypes.Side.ALLY
const E := BattleTypes.Side.ENEMY

var a: BattleUnit
var foe: BattleUnit
var battle: Battle
var eye: StatusData

func _instinct(id: String, build: String) -> InstinctData:
	var d := InstinctData.new()
	d.id = id
	d.name_loc = {"ko": id}
	d.build = build
	d.status = Fixture.status("instinct_" + id, false)
	return d

func _step(coins: int, apply: Array = []) -> LevelStep:
	var s := LevelStep.new()
	s.coins_needed = coins
	s.apply.assign(apply)
	return s

func _level_up(free := false) -> LevelUpEffect:
	var e := LevelUpEffect.new()
	e.status_id = "eye"
	e.free = free
	return e

func _pool(builds: Array) -> Array[InstinctData]:
	var out: Array[InstinctData] = []
	for i in builds.size():
		out.append(_instinct("i%d" % i, builds[i]))
	return out

func _make(pool: Array[InstinctData], seed := 1) -> void:
	a = Fixture.unit(A, Vector2i(3, 0))
	a.data.instincts = pool
	foe = Fixture.unit(E, Vector2i(3, 0))
	var units: Array[BattleUnit] = [a, foe]
	battle = Battle.new(units, seed)
	battle.start_battle()
	eye = Fixture.status("eye")
	eye.tag = BattleTypes.StatusTag.PASSIVE
	# 상태의 트리거에 레벨업 효과 (무료 레벨업이 steps 를 여기서 찾는다)
	var up := _level_up()
	up.steps.assign([_step(0), _step(3, [Fixture.status("s1", false)]), _step(4, [Fixture.status("s2", false)])])
	var t := StatusTrigger.new()
	t.event = BattleTypes.Event.DRAW_PHASE
	t.filter = BattleTypes.Filter.OWNER_IS_ACTOR
	t.effects.assign([up])
	eye.triggers.assign([t])
	battle.apply_status(a, eye, 0, a)

func _ctx(u: BattleUnit) -> EffectContext:
	var c := EffectContext.new()
	c.battle = battle
	c.owner = u
	c.actor = u
	return c

func _coin_level_up(u: BattleUnit) -> void:
	battle.change_stacks(u, "eye", 3)
	(eye.triggers[0].effects[0] as LevelUpEffect).apply(_ctx(u))


func test_level_up_queues_pick():
	_make(_pool(["bleed", "frenzy", "survival", "link"]))
	_coin_level_up(a)
	assert_eq(a.pending_instinct_picks, 1)

func test_start_mode_does_not_queue():
	_make(_pool(["bleed"]))
	var e := _level_up()
	e.start = true
	e.steps.assign([_step(0)])
	e.apply(_ctx(a))
	assert_eq(a.pending_instinct_picks, 0)

func test_free_level_up_ignores_coins():
	_make(_pool(["bleed", "frenzy"]))
	_level_up(true).apply(_ctx(a))
	assert_eq([a.get_status("eye").level, a.stacks_of("eye"), a.pending_instinct_picks], [1, 0, 1])

func test_free_level_up_uses_status_steps():
	_make(_pool(["bleed"]))
	_level_up(true).apply(_ctx(a))
	assert_not_null(a.get_status("s1"))

func test_free_level_up_at_last_level_does_nothing():
	_make(_pool(["bleed", "frenzy", "link"]))
	_level_up(true).apply(_ctx(a))
	_level_up(true).apply(_ctx(a))
	_level_up(true).apply(_ctx(a))
	assert_eq([a.get_status("eye").level, a.pending_instinct_picks], [2, 2])

func test_offers_include_most_used_build():
	for s in range(1, 11):
		_make(_pool(["frenzy", "bleed", "bleed", "survival", "link", "common"]), s)
		for b in ["frenzy", "frenzy", "frenzy", "bleed"]:
			var c := CardData.new()
			c.build = b
			battle.history.record_card(a, c)
		_coin_level_up(a)
		var offers := battle.instinct_offers(a)
		assert_eq(offers.size(), 3)
		assert_true(offers.any(func(o): return o.build == "frenzy"), "시드 %d" % s)

func test_offers_have_no_duplicates_and_are_stable():
	_make(_pool(["bleed", "bleed", "frenzy", "survival", "link"]))
	_coin_level_up(a)
	var offers := battle.instinct_offers(a)
	var ids := offers.map(func(o): return o.id)
	assert_eq(ids.size(), 3)
	for id in ids:
		assert_eq(ids.count(id), 1)
	assert_eq(battle.instinct_offers(a), offers, "다시 불러도 같은 후보")

func test_pick_applies_status_and_clears():
	_make(_pool(["bleed", "frenzy", "survival"]))
	_coin_level_up(a)
	var applied := []
	battle.events.subscribe(BattleTypes.Event.STATUS_APPLIED, func(e): applied.append(e.source.id))
	var chosen: InstinctData = battle.instinct_offers(a)[0]
	assert_true(battle.pick_instinct(a, 0))
	assert_not_null(a.get_status(chosen.status.id))
	assert_eq(applied, [chosen.status.id])
	assert_eq([a.pending_instinct_picks, a.instinct_offers.size()], [0, 0])
	assert_eq(a.picked_instincts, [chosen])
	_level_up(true).apply(_ctx(a))
	assert_false(battle.instinct_offers(a).has(chosen), "고른 본능은 다시 안 나옴")

func test_pick_without_pending_fails():
	_make(_pool(["bleed"]))
	assert_false(battle.pick_instinct(a, 0))

func test_offers_shrink_when_pool_runs_out():
	_make(_pool(["bleed", "frenzy"]))
	_coin_level_up(a)
	assert_eq(battle.instinct_offers(a).size(), 2)
	battle.pick_instinct(a, 0)
	_level_up(true).apply(_ctx(a))
	assert_eq(battle.instinct_offers(a).size(), 1)
	battle.pick_instinct(a, 0)
	battle.queue_instinct_pick(a)
	assert_eq(a.pending_instinct_picks, 0, "남은 본능 없음 → 대기 안 늘림")

func test_no_pool_no_pick():
	_make(_pool([]))
	_coin_level_up(a)
	assert_eq(a.pending_instinct_picks, 0)

func test_offers_same_for_same_seed():
	var runs := []
	for i in 2:
		_make(_pool(["bleed", "frenzy", "survival", "link", "common", "bleed"]), 42)
		_coin_level_up(a)
		runs.append(battle.instinct_offers(a).map(func(o): return o.id))
	assert_eq(runs[0], runs[1])

func test_enemy_picks_automatically():
	_make(_pool([]))
	foe.data.instincts = _pool(["bleed", "frenzy"])
	battle.queue_instinct_pick(foe)
	assert_eq(foe.pending_instinct_picks, 0)
	assert_eq(foe.picked_instincts.size(), 1)
	assert_not_null(foe.get_status(foe.picked_instincts[0].status.id))

func test_start_battle_resets_instinct_state():
	_make(_pool(["bleed", "frenzy", "survival"]))
	_coin_level_up(a)
	var chosen: InstinctData = battle.instinct_offers(a)[0]
	battle.pick_instinct(a, 0)
	_level_up(true).apply(_ctx(a))
	battle.instinct_offers(a)
	battle.start_battle()
	assert_eq([a.pending_instinct_picks, a.instinct_offers.size(), a.picked_instincts.size()], [0, 0, 0])
	assert_null(a.get_status(chosen.status.id))
