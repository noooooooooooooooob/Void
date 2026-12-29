class_name BattleSession
extends RefCounted
## 전투 화면과 Battle 사이의 진행 담당. 전투 화면(battle_screen.gd)이 하나 가지고 쓴다.
## BattleData 로 전투를 만들고, 차례를 진행하고, 아군 입력(카드·이동·차례 종료)을 받고, 적 차례를 한 번에 하나씩 진행한다.
## 시간과 무관한 순수 로직이라 GUT 로 테스트한다. 적 차례 사이 간격(0.7초)은 화면이 타이머로 step_enemy() 를 불러서 만든다.
##
## 규칙 판정은 직접 하지 않고 반드시 Battle 의 함수(can_play, melee_target, path_length …)를 쓴다.
## 진행 흐름 (CLAUDE.md "행동 하나 = 온전한 차례 하나"):
##   advance() → next_turn
##     아군: begin_turn → active 로 두고 입력을 기다림 (드로우 페이즈에 죽으면 다음 차례로)
##     적:   pending 으로 두고 멈춤 → 화면이 step_enemy() → run_enemy_turn → advance()
##   한쪽이 전멸하면 그 자리에서 finished 를 한 번 내고 더 진행하지 않는다.

## 상태가 바뀔 때마다 (카드·이동·차례 시작/끝·적 행동 후). 화면은 이것을 받아 전부 다시 그린다.
signal changed()
## 새 차례가 열렸을 때 (아군이면 입력 대기, 적이면 step_enemy 대기)
signal turn_started(unit: BattleUnit)
## 전투가 끝났을 때 한 번. winner = BattleTypes.Side (ALLY 면 승리)
signal finished(winner: int)

## 진행 중인 전투
var battle: Battle
## 입력을 기다리는 아군 (아군 차례가 아니면 null)
var active: BattleUnit = null
## 이 세션을 만든 전투 데이터
var data: BattleData
## 파티 공용 가방 (소비 아이템). 만든 뒤 밖에서 넣는다 — 의뢰면 StageRun.inventory. 기본은 빈 가방.
var inventory := Inventory.new()

var _seed: int
var _pending: BattleUnit = null  # 화면이 step_enemy() 를 부르기를 기다리는 적
var _finished := false


## data: 전투 데이터. allies: 밖에서 넣는 아군 유닛(의뢰 파티 — HP 유지). 비우면 data 의 아군 배치로 새로 만든다.
## battle_seed: 난수 시드 (같으면 같은 전투).
func _init(battle_data: BattleData, allies: Array[BattleUnit] = [], battle_seed: int = 0) -> void:
	data = battle_data
	_seed = battle_seed
	var units: Array[BattleUnit] = []
	if allies.is_empty():
		units = data.make_units()
	else:
		units.append_array(allies)
		units.append_array(data.make_enemy_units())
	battle = Battle.new(units, battle_seed, data.rows, data.ally_cols, data.enemy_cols)


## 전투를 시작하고 첫 차례(아군 입력 대기 또는 적 차례 대기)까지 진행한다.
func start() -> void:
	battle.start_battle()
	advance()


## 다음 차례를 연다. 아군 차례면 입력 대기, 적 차례면 step_enemy 대기에서 멈춘다.
## 전투가 끝났거나 이미 차례가 열려 있으면 아무것도 하지 않는다.
func advance() -> void:
	while not _finished and active == null and _pending == null:
		if _check_end():
			return
		var u := battle.next_turn()
		if u == null:
			_check_end()
			return
		if u.side == BattleTypes.Side.ALLY:
			# 드로우 페이즈(출혈 등)에 죽으면 그 차례는 건너뛴다 (end_turn 없이).
			if battle.begin_turn(u):
				active = u
				turn_started.emit(u)
				changed.emit()
				return
			changed.emit()
		else:
			_pending = u
			turn_started.emit(u)
			changed.emit()
			return


## 지금 적 차례를 기다리는 중인지 (화면이 타이머 뒤 step_enemy 를 부른다)
func is_enemy_turn() -> bool:
	return _pending != null


## 차례를 기다리는 적 (없으면 null)
func pending_enemy() -> BattleUnit:
	return _pending


## 기다리던 적의 차례를 처음부터 끝까지 진행하고 다음 차례를 연다.
func step_enemy() -> void:
	if _pending == null or _finished:
		return
	var u := _pending
	_pending = null
	battle.run_enemy_turn(u)
	changed.emit()
	if _check_end():
		return
	advance()


## 지금 아군이 card 를 쓴다 (원거리·아군 카드는 origin, 덮치기 카드는 도착 칸 dash_to 지정). 아군 차례가 아니면 false.
func play(card: CardData, origin: BattleUnit = null, dash_to := BattleTypes.NO_CELL) -> bool:
	if active == null or _finished or pick_pending():
		return false
	var ok := battle.play_card(active, card, origin, dash_to)
	if ok:
		changed.emit()
		if not _check_end():
			_pass_if_dead()
	return ok


## 지금 아군이 궁극기를 쓸 수 있는지. 카드와 같이 자기 차례에만, 본능 고르기가 남아 있으면 못 쓴다.
func can_use_ultimate() -> bool:
	return active != null and not _finished and not pick_pending() and battle.can_use_ultimate(active)


## 지금 아군이 궁극기를 쓴다. 못 쓰면 false.
func use_ultimate() -> bool:
	if not can_use_ultimate() or not battle.use_ultimate(active):
		return false
	changed.emit()
	if not _check_end():
		_pass_if_dead()
	return true


## 지금 아군을 cell 로 옮긴다 (이동력만큼). 아군 차례가 아니거나 못 가면 false.
func move(cell: Vector2i) -> bool:
	if active == null or _finished or pick_pending():
		return false
	var ok := battle.move_unit(active, cell)
	if ok:
		changed.emit()
		if not _check_end():
			_pass_if_dead()
	return ok


## 아군 차례를 끝낸다 (엔드 페이즈 → 손패 전부 버림) → 다음 차례.
func end_player_turn() -> void:
	if active == null or _finished or pick_pending():
		return
	var u := active
	active = null
	battle.end_turn(u)
	changed.emit()
	if _check_end():
		return
	advance()


## 지금 item 을 쓸 수 있는 대상들 (아이템의 사용 대상 편에 맞는 살아 있는 유닛). 아군 차례가 아니거나 전투가 끝났으면 비어 있다.
## 규칙: 아이템은 아군 차례의 카드 사용 페이즈에만 쓴다 (active 가 있는 동안이 그때다).
func item_targets(item: ConsumableData) -> Array[BattleUnit]:
	var out: Array[BattleUnit] = []
	if active == null or _finished:
		return out
	for u in battle.living_all():
		if battle.can_use_item(item, u):
			out.append(u)
	return out


## 가방의 index 칸 아이템을 target 에게 쓴다. 아군 차례가 아니거나 칸·대상이 맞지 않으면 false (가방 그대로).
## 성공하면 가방에서 그 칸을 뺀다. 비용 없음 (SP·행동을 쓰지 않음).
func use_item(index: int, target: BattleUnit) -> bool:
	if active == null or _finished or pick_pending():
		return false
	if index < 0 or index >= inventory.items.size():
		return false
	if not battle.use_item(inventory.items[index], target):
		return false
	inventory.remove_at(index)
	changed.emit()
	if not _check_end():
		_pass_if_dead()
	return true


# --- 본능 고르기 (홍연 3단계 2026-12-05) ---
# 레벨업이 남긴 고르기 대기가 있으면 카드·이동·아이템·차례 끝내기를 막는다 (화면만이 아니라 로직에서도).

## 지금 아군 차례 유닛에게 본능 고르기 대기가 있는지
func pick_pending() -> bool:
	return active != null and not _finished and active.pending_instinct_picks > 0


## 지금 고르기의 후보 (대기가 없으면 빈 배열). 고를 때까지 같은 후보.
func instinct_offers() -> Array[InstinctData]:
	if not pick_pending():
		return []
	return battle.instinct_offers(active)


## 후보 index 를 고른다. 성공하면 changed. 대기가 없거나 index 가 틀리면 false.
func pick_instinct(index: int) -> bool:
	if not pick_pending():
		return false
	if not battle.pick_instinct(active, index):
		return false
	changed.emit()
	return true


## card 의 기준 유닛으로 고를 수 있는 유닛들. 비어 있으면 지금 쓸 수 없는 카드다.
## 원거리·아군: 살아 있는 유닛 중 can_play 가 통과하는 것 / 근접: 자동 대상 하나 / 자신: 지금 아군.
func targets_for(card: CardData) -> Array[BattleUnit]:
	var out: Array[BattleUnit] = []
	if active == null or _finished:
		return out
	var eff := battle.effective_card(active, card)
	# 덮치기 카드는 대상이 아니라 칸을 고른다 (dash_cells) — 대상 목록은 비운다
	if eff.dash_range > 0:
		return out
	match eff.attack_type:
		"melee":
			if battle.can_play(active, card) == "":
				out.append(battle.melee_target(active))
		"self":
			if battle.can_play(active, card) == "":
				out.append(active)
		_:
			for u in battle.living_all():
				if battle.can_play(active, card, u) == "":
					out.append(u)
	return out


## 지금 아군이 card 를 쓸 수 없는 까닭. 쓸 수 있으면 "".
## "sp" SP 모자람 / "sealed" 봉인 / "melee_target" 같은 행에 적 없음 / "origin" 고를 대상 없음 / "condition" 조건 불만족 /
## 비용은 CardCost.lack() 의 값("hp"·"block"·"status"·"cost") / "turn" 아군 차례가 아님
func why_not(card: CardData) -> String:
	if active == null or _finished:
		return "turn"
	var eff := battle.effective_card(active, card)
	var reason := "origin"
	if eff.dash_range > 0 or eff.attack_type in ["melee", "self"]:
		reason = battle.can_play(active, card)
	else:
		# 대상을 고르는 카드: 한 유닛에게라도 쓸 수 있으면 된다. 아니면 대상 말고 다른 까닭을 먼저 알려 준다
		for u in battle.living_all():
			var r := battle.can_play(active, card, u)
			if r == "":
				return ""
			if r != "origin":
				reason = r
	if reason != "cost":
		return reason
	var ctx := battle.card_play.card_context(active, eff)
	for cost in eff.costs:
		if not cost.can_pay(ctx):
			return cost.lack()
	return reason


## 덮치기 카드로 지금 아군이 갈 수 있는 칸들 (지금 칸 포함). 덮치기 카드가 아니거나 지금 쓸 수 없으면 빈 목록.
func dash_cells(card: CardData) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if active == null or _finished:
		return out
	var eff := battle.effective_card(active, card)
	if eff.dash_range <= 0 or battle.can_play(active, card) != "":
		return out
	return battle.dash_cells(active, eff.dash_range)


## 덮치기 카드로 cell 에 섰을 때 맞을 적 (화면 강조용). 없으면 null.
func dash_target(_card: CardData, cell: Vector2i) -> BattleUnit:
	if active == null:
		return null
	return battle.melee_target_from(active, cell.y)


## 지금 아군이 이동할 수 있는 빈 칸들 (자기 칸 제외, 거리 ≤ 남은 이동력).
func reachable_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if active == null or _finished:
		return out
	for x in battle.cols_of(active.side):
		for y in battle.grid_rows:
			var cell := Vector2i(x, y)
			var d := battle.path_length(active, cell)
			if d >= 1 and d <= active.move_left:
				out.append(cell)
	return out


## 손패에 크게 보여 줄 결과값: 첫 피해/방어도/회복 효과가 실제로 줄 값 (치명·방어도 제외, 설계 2026-12-27-card-result-number).
## origin: 원거리·아군 카드를 올려 둔 유닛, dash_to: 덮치기 카드를 올려 둔 칸. 비우면 아직 대상을 모르는 것.
## 근접은 자동 대상, 자신 카드는 자신이라 비워도 대상까지 계산한다. 보여 줄 수치가 없으면 -1.
func card_preview(card: CardData, origin: BattleUnit = null, dash_to := BattleTypes.NO_CELL) -> int:
	var who := active if active else _pending
	if who == null:
		return -1
	var eff := battle.effective_card(who, card)
	var aim := _aim(who, eff, origin, dash_to)
	return _preview(who, eff, aim.targets, aim.origin, aim.dashed)


## who 가 card 로 target 하나를 칠 때의 결과값 (칸 공격의 칸마다 피해 등). target 이 null 이면 주는 쪽까지만.
func card_preview_for(who: BattleUnit, card: CardData, target: BattleUnit = null) -> int:
	if who == null:
		return -1
	var targets: Array[BattleUnit] = []
	if target:
		targets = [target]
	return _preview(who, battle.effective_card(who, card), targets, target)


## 적 u 의 예고 intent 가 지금 대상에게 줄 결과값. 대상이 없으면(빈 칸 등) 주는 쪽까지만.
func intent_preview(u: BattleUnit, intent: EnemyIntent) -> int:
	return _preview(u, intent.card, battle.intent_targets(u, intent), battle.intent_origin(u, intent))


## 손패 카드의 그림 아래에 적을 숫자들. origin·dash_to 는 card_preview 와 같고, 첫 숫자는 card_preview 와 같은 값이다
func card_numbers(card: CardData, origin: BattleUnit = null, dash_to := BattleTypes.NO_CELL) -> CardNumbers:
	var who := active if active else _pending
	if who == null:
		return CardNumbers.of_card(card)
	var eff := battle.effective_card(who, card)
	var aim := _aim(who, eff, origin, dash_to)
	return CardNumbers.of_card(eff, _context(who, eff, aim.targets, aim.origin, aim.dashed))


## 적 u 의 예고 intent 카드에 적을 숫자들 (지금 대상 기준)
func intent_numbers(u: BattleUnit, intent: EnemyIntent) -> CardNumbers:
	return CardNumbers.of_card(intent.card, _context(u, intent.card, battle.intent_targets(u, intent), battle.intent_origin(u, intent)))


## 지금 아군이 card 를 이대로 쓰면 유닛마다 어떻게 되는지 (조준 표시용). origin·dash_to 는 card_preview 와 같다.
## 맞을 유닛을 아직 모르면 비용과 자신에게 주는 효과만 센다.
func card_forecast(card: CardData, origin: BattleUnit = null, dash_to := BattleTypes.NO_CELL) -> BattleForecast:
	var out := BattleForecast.new(battle)
	if active == null:
		return out
	var eff := battle.effective_card(active, card)
	var aim := _aim(active, eff, origin, dash_to)
	var ctx := _context(active, eff, aim.targets, aim.origin, aim.dashed)
	for cost in eff.costs:
		cost.forecast(ctx, out)
	for e in eff.effects:
		if e:
			e.forecast(ctx, out)
	return out


## item 을 picked 에게 쓰면 유닛마다 어떻게 되는지. 규칙은 Battle.use_item 과 같다
func item_forecast(item: ConsumableData, picked: BattleUnit) -> BattleForecast:
	var out := BattleForecast.new(battle)
	for u in battle.item_affected(item, picked):
		for line in item.lines:
			if line and line.type == ConsumableLine.Type.HEAL_HP:
				var v := line.amount_for(u.get_stat(BattleTypes.Stat.HP))
				out.heal(u, v)
				out.lose_hp(u, -v)
		var ctx := EffectContext.new()
		ctx.battle = battle
		ctx.owner = u
		ctx.source = item
		ctx.targets.append(u)
		for e in item.effects:
			if e:
				e.forecast(ctx, out)
	return out


## 적 u 가 예고 intent 를 지금 쓰면 유닛마다 어떻게 되는지
func intent_forecast(u: BattleUnit, intent: EnemyIntent) -> BattleForecast:
	var out := BattleForecast.new(battle)
	var ctx := _context(u, intent.card, battle.intent_targets(u, intent), battle.intent_origin(u, intent))
	for e in intent.card.effects:
		if e:
			e.forecast(ctx, out)
	return out


# who 가 eff 를 쓸 때 실제로 겨누는 것 {origin, targets, dashed}. 근접은 자동 대상, 덮치기는 옮긴 칸의 행에서 고른다
func _aim(who: BattleUnit, eff: CardData, origin: BattleUnit, dash_to: Vector2i) -> Dictionary:
	var dashed := 0
	if eff.dash_range > 0:
		# 덮치기는 어느 칸으로 갈지 정해야 맞을 적과 옮긴 칸 수를 안다
		origin = null
		if dash_to != BattleTypes.NO_CELL:
			origin = battle.melee_target_from(who, dash_to.y)
			dashed = maxi(0, battle.path_length(who, dash_to))
	elif eff.attack_type == "melee":
		origin = battle.melee_target(who)
	elif eff.attack_type == "self":
		origin = who
	var targets: Array[BattleUnit] = []
	if origin:
		targets = battle.area_targets(origin, eff.area)
	return {"origin": origin, "targets": targets, "dashed": dashed}


# 미리 셀 때 쓰는 카드 실행 정보
func _context(who: BattleUnit, eff: CardData, targets: Array[BattleUnit], unit: BattleUnit, dashed := 0) -> EffectContext:
	var ctx := battle.card_play.card_context(who, eff)
	ctx.targets = targets
	ctx.preview_unit = unit
	ctx.values["dashed"] = dashed
	# 소모량에 비례하는 효과도 수치가 보이도록, 지불 없이 소모 예정량만 기록해 둔다.
	for cost in eff.costs:
		cost.preview(ctx)
	return ctx


# 카드 결과값 계산 공통: eff = 실제로 쓰는 카드, targets = 맞을 유닛들, unit = 그중 숫자의 기준, dashed = 덮치기로 옮길 칸 수
func _preview(who: BattleUnit, eff: CardData, targets: Array[BattleUnit], unit: BattleUnit, dashed := 0) -> int:
	var ctx := _context(who, eff, targets, unit, dashed)
	for e in eff.effects:
		var v := e.preview_amount(ctx)
		if v >= 0:
			return v
	return -1


## 행동 순서 표시용 목록 [{unit, speed}]: 지금 차례 유닛이 맨 앞, 그 뒤로 이번 라운드 남은 행동 순서.
func turn_queue() -> Array:
	var out: Array = []
	var now := active if active else _pending
	if now:
		out.append({"unit": now, "speed": battle.current_speed})
	for e in battle.turn_order.remaining():
		out.append({"unit": e.unit, "speed": e.speed})
	return out


## 전투가 끝났는지
func is_finished() -> bool:
	return _finished


## 같은 전투 데이터로 새 세션을 만든다 (시험판 "다시 하기"). 시드는 1 늘려서 다른 판이 나오게 한다.
## 부르는 쪽이 start() 를 부른다.
func restart() -> BattleSession:
	return BattleSession.new(data, [], _seed + 1)


## 지금 아군이 자기 차례에 죽었으면(반사 피해 등) 그 차례를 바로 끝내고 다음 차례를 연다
## (사용자 결정 2026-11-16). 드로우 페이즈에 죽었을 때와 같이 end_turn 없이 건너뛴다.
func _pass_if_dead() -> void:
	if active == null or active.alive:
		return
	active = null
	advance()


## 한쪽이 전멸했으면 finished 를 (한 번만) 내고 true.
func _check_end() -> bool:
	if _finished:
		return true
	var w := battle.winner()
	if w == -1:
		return false
	_finished = true
	active = null
	_pending = null
	finished.emit(w)
	changed.emit()
	return true
