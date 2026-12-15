class_name AutoPlayer
extends RefCounted
# 자동 플레이 봇 (스모크 테스트용, 설계 docs/superpowers/specs/2026-12-10-auto-play-smoke-design.md).
# 화면 없이 로직 층(StageRun·StageProgress·BattleSession·BattleReward·Shop)만으로 의뢰를 끝까지 무작위로 돈다.
# 이기는 게 목적이 아니라 멈춤·판정 불일치를 찾는 게 목적. 문제는 problems 에 쌓는다 (비어 있으면 정상).

const MAX_BATTLE_ACTIONS := 2000
const MAX_TURN_ACTIONS := 30
const MAX_NODES := 60
const ITEM_DROP_CHANCE := 0.4
const CARD_REWARD_COUNT := 3
const SHOP_DATA := "res://shop/shop_data.tres"

var rng := RandomNumberGenerator.new()
var problems: PackedStringArray = []
var label := ""  # 실패 메시지 앞에 붙는 재현 정보 (의뢰·시드·노드)

var _card_pool: Array[CardData] = []


func _init(seed_value: int) -> void:
	rng.seed = seed_value


func _problem(msg: String) -> void:
	problems.append("%s: %s" % [label, msg])


# --- 의뢰 한 판 ---

# request 로 의뢰를 시작해 보스를 깨거나 전멸할 때까지 돈다. 결과: "clear" / "fail" / "stuck"
func play_request(request: RequestData, seed_value: int) -> String:
	var run: Node = load("res://Scripts/stage/stage_run.gd").new()
	var result := _play_request(run, request, seed_value)
	run.free()
	return result


func _play_request(run: Node, request: RequestData, seed_value: int) -> String:
	run.start_request(request, seed_value)
	_card_pool = CardPool.load_all()
	for step in MAX_NODES:
		if run.progress.is_finished():
			return "clear"
		var progress: StageProgress = run.progress
		if progress.can_purify():
			run.purify()
			continue
		# 아직 안 끝낸 칸 중 하나로 걸어간다
		var choices := progress.reachable().filter(func(i: int): return not progress.nodes[i].cleared)
		if choices.is_empty():
			_problem("갈 칸이 없는데 보스를 안 깸")
			return "stuck"
		for i in progress.route_to(choices[rng.randi_range(0, choices.size() - 1)]):
			progress.step(i)
		if progress.current().kind == StageNode.Kind.LOOT:
			run.pick_loot()
			continue
		run.enter_current()
		var node: StageNode = progress.entering
		label = "%s seed %d 노드 %d(%s)" % [request.loc_title(), seed_value, step, StageNode.Kind.keys()[node.kind]]
		if node.is_battle():
			var data: BattleData = run.battle_data()
			var session := BattleSession.new(data, run.living_party(), rng.randi())
			session.inventory = run.inventory
			session.battle.field_statuses = run.field_statuses()
			var winner := play_battle(session)
			if winner == -1:
				return "stuck"
			if winner != BattleTypes.Side.ALLY:
				return "fail"
			if not run.is_boss_battle():
				_take_rewards(run, data)
			else:
				run.wallet.add(data.shard_reward)
		elif node.kind == StageNode.Kind.SHOP:
			_shop(run)
		elif node.kind == StageNode.Kind.REST:
			run.rest_party()
		elif rng.randf() < 0.5:
			run.event_take_shards()
		else:
			run.event_take_lamp()
		run.complete_node()
	_problem("칸 %d번 안에 의뢰가 안 끝남" % MAX_NODES)
	return "stuck"


# 전투 화면의 _roll_reward + 결과 창 클릭을 흉내: 조각·아이템은 챙기고 카드는 무작위 1장
func _take_rewards(run: Node, data: BattleData) -> void:
	var drop: ConsumableData = run.roll_item_drop(ITEM_DROP_CHANCE, run.item_pool(), rng)
	var picked := CardPool.pick_party_cards(run.living_party(), _card_pool, CARD_REWARD_COUNT, rng)
	var cards: Array[CardData] = []
	var owners: Array[BattleUnit] = []
	cards.assign(picked.cards)
	owners.assign(picked.owners)
	var reward := BattleReward.new(data.shard_reward, drop, cards, owners)
	reward.claim_shards(run.wallet)
	reward.claim_item(run.inventory)
	if not reward.cards.is_empty():
		reward.claim_card(rng.randi_range(0, reward.cards.size() - 1))


# 상점: 진열 칸을 무작위 순서로 돌며 살 수 있으면 산다
func _shop(run: Node) -> void:
	var data: ShopData = load(SHOP_DATA)
	var shop := Shop.new(data, run.living_party(), run.wallet, run.inventory, _card_pool, run.item_pool(), rng)
	for i in shop.cards.size():
		if rng.randf() < 0.5:
			shop.buy_card(i)
	for i in shop.items.size():
		if rng.randf() < 0.5:
			shop.buy_item(i)


# --- 전투 한 판 ---

# 시작부터 끝까지 무작위로 둔다. 이긴 편(BattleTypes.Side), 멈추면 -1
func play_battle(session: BattleSession) -> int:
	var winner := [-1]
	session.finished.connect(func(w: int): winner[0] = w)
	session.start()
	var turn_actions := 0
	var last_active: BattleUnit = null
	for i in MAX_BATTLE_ACTIONS:
		if session.is_finished():
			return winner[0]
		if session.is_enemy_turn():
			session.step_enemy()
			continue
		if session.active == null:
			_problem("전투가 안 끝났는데 열린 차례가 없음 (빈 라운드 한도?)")
			return -1
		if session.active != last_active:
			last_active = session.active
			turn_actions = 0
		turn_actions += 1
		if turn_actions > MAX_TURN_ACTIONS:
			session.end_player_turn()
			last_active = null
			continue
		_act(session)
	_problem("행동 %d번 안에 전투가 안 끝남" % MAX_BATTLE_ACTIONS)
	return -1


# 아군 차례에 한 가지를 한다: 본능 고르기 대기면 고르고, 아니면 할 수 있는 행동 중 무작위, 없으면 차례 끝
func _act(session: BattleSession) -> void:
	if session.pick_pending():
		var offers := session.instinct_offers()
		if offers.is_empty() or not session.pick_instinct(rng.randi_range(0, offers.size() - 1)):
			_problem("본능 고르기 대기인데 고를 수 없음")
			session.active.pending_instinct_picks = 0
		return
	var options := _options(session)
	if options.is_empty():
		session.end_player_turn()
		return
	var o: Dictionary = options[rng.randi_range(0, options.size() - 1)]
	var who := session.active.data.loc_name()
	match o.kind:
		"card":
			if not session.play(o.card, o.target, o.cell):
				_problem("%s 의 카드 '%s' 가 된다고 했는데 거절됨" % [who, o.card.loc_name()])
				session.end_player_turn()
		"item":
			if not session.use_item(o.index, o.target):
				_problem("아이템 %d번이 된다고 했는데 거절됨" % o.index)
				session.end_player_turn()
		"move":
			if not session.move(o.cell):
				_problem("%s 이동 %s 가 된다고 했는데 거절됨" % [who, o.cell])
				session.end_player_turn()


# 지금 할 수 있는 행동 목록. 이동은 한 차례 후보 하나만 넣어 카드 쓰기가 주가 되게 한다
func _options(session: BattleSession) -> Array:
	var out: Array = []
	for card in session.active.hand:
		var cells := session.dash_cells(card)
		if not cells.is_empty():
			out.append({"kind": "card", "card": card, "target": null, "cell": cells[rng.randi_range(0, cells.size() - 1)]})
			continue
		var targets := session.targets_for(card)
		if not targets.is_empty():
			var eff := session.battle.effective_card(session.active, card)
			# 근접·자신 카드는 대상을 넘기지 않는다 (화면도 넘기지 않음)
			var t: BattleUnit = null if eff.attack_type in ["melee", "self"] else targets[rng.randi_range(0, targets.size() - 1)]
			out.append({"kind": "card", "card": card, "target": t, "cell": BattleTypes.NO_CELL})
	for i in session.inventory.items.size():
		var targets := session.item_targets(session.inventory.items[i])
		if not targets.is_empty():
			out.append({"kind": "item", "index": i, "target": targets[rng.randi_range(0, targets.size() - 1)]})
	var cells := session.reachable_cells()
	if not cells.is_empty():
		out.append({"kind": "move", "cell": cells[rng.randi_range(0, cells.size() - 1)]})
	return out
