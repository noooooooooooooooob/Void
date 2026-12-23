class_name EnemyAI
extends RefCounted
## 적의 차례 진행. Battle 이 하나 가지고 있고, Battle.run_enemy_turn 이 이것을 부른다.
## (battle.gd 가 길어져서 적 행동만 따로 떼어 낸 파일 — 2026-11-05)
##
## 규칙 (설계 문서 4.9, 노션 아이디어 박스):
## - 적도 아군과 같은 차례 순서를 거친다 (차례 시작 → SP 회복 → 드로우 → 행동 → 엔드 → 종료).
##   그래서 적에게 걸린 출혈 같은 상태도 똑같이 발동한다.
## - 행동 예고 (2026-12-08, 설계 docs/superpowers/specs/2026-12-08-enemy-intent-design.md):
##   라운드 시작에 행동 수만큼 카드를 미리 꺼내 예고(BattleUnit.intents)로 둔다 (make_intents).
##   일반 적은 덱에서 1장씩(덱이 비면 버린 더미를 섞음), 보스는 덱을 섞지 않고 정해진 순서대로.
##   차례에는 드로우 대신 맨 앞 예고 카드를 손패로 옮겨 그 카드를 쓴다 — 예고와 다른 카드는 쓰지 않는다.
## - 대상은 실시간 (Battle.intent_origin): 차례 때 그 순간의 대상에게 쓴다.
##   근접 = 규칙대로 자동 (같은 행 맨 앞)
##   원거리 = 예고 때 어그로 비율 가중 랜덤으로 고른 대상 (사용자 결정 2026-11-05). 모두 0 이면 균등.
##            그 대상을 고를 수 없게 되면 그 자리에서 다시 고른다.
##   아군·자신 = 자기 자신
## - 대상이 없거나 카드를 쓸 수 없으면 그 행동은 취소된다 (예전 "한 장 더 뽑기" 규칙은 없앰).

## 이 적 행동이 속한 전투. Battle 이 이 객체를 들고 있으므로 거꾸로는 약한 참조(WeakRef)로 둔다 —
## 서로 강하게 붙잡으면 RefCounted 가 메모리에서 풀리지 않는다 (코드 리뷰 2026-11-17).
var battle:
	get:
		return _battle.get_ref() if _battle else null
var _battle: WeakRef


func _init(owner_battle) -> void:
	_battle = weakref(owner_battle)


## 적 u 의 차례를 처음부터 끝까지 진행한다.
## 드로우 페이즈에 죽으면(출혈 등) 아무것도 하지 않고 끝난다.
func run_turn(u: BattleUnit) -> void:
	# 1. 이번 차례의 예고를 잡아 둔다 (begin_turn 이 그 카드를 손패로 옮긴다)
	var intent: EnemyIntent = u.intents[0] if not u.intents.is_empty() else null
	if not battle.begin_turn(u):
		return
	# 2. 예고 카드를 지금 대상에게 쓴다. 대상이 없거나 못 쓰면 취소 (카드는 차례 끝에 버려짐)
	if intent and u.hand.has(intent.card):
		battle.refresh_intent_target(u, intent)
		var origin: BattleUnit = battle.intent_origin(u, intent)
		if intent.is_tile_strike():
			# 칸 공격: 붉은 칸에 아무도 없으면 빗나감, 있으면 그 칸들의 아군 모두 (도발·은신과 상관없이)
			if origin == null:
				battle.strike_evaded.emit(u, intent.locked_cell)
			else:
				battle.card_play.play_card(u, intent.card, origin, BattleTypes.NO_CELL, intent)
		elif battle.can_play(u, intent.card, origin) == "":
			battle.play_card(u, intent.card, origin)
	# 3. 차례 종료 (남은 손패는 전부 버린다)
	battle.end_turn(u)


## 라운드 시작: 적 u 의 이번 라운드 행동 수(speed_rolls 크기)만큼 예고를 새로 만든다.
## 남아 있던 예고(지난 라운드에 못 쓴 것)는 먼저 버린 더미로 보낸다.
## 원거리 카드는 지금 어그로 가중 랜덤으로 대상을 골라 기억한다 (대상이 없으면 null).
func make_intents(u: BattleUnit) -> void:
	battle.discard_intents(u)
	if u.data.get_meta("sweep","") == "watcher":
		u.set_meta("fury_round",u.hp * 2 <= u.get_stat(BattleTypes.Stat.HP))
	for i in u.speed_rolls.size():
		var c: CardData = battle.deck_rules.take_card(u)
		if c == null:
			break
		var t: BattleUnit = pick_ranged_target(u) if c.attack_type == "ranged" else null
		# 첫 연습에서 가장 먼저 움직이는 주인공의 칸에 반드시 경고를 띄운다.
		if t and battle.teach_dodge and battle.history.round == 0 and u == battle.living(u.side)[0]:
			t = battle.enemies_of(u)[0]
		var plan := EnemyIntent.new(c, t)
		if c.tile_strike and t:
			# 감시자의 연속 사격은 가능한 한 다른 칸에 예고한다. 도발·은신 후보는 지킨다.
			if u.data.is_boss and _aimed(u,t.cell):
				for candidate in battle.ranged_candidates(t.side):
					if not _aimed(u,candidate.cell):
						t = candidate
						break
			plan.locked_cell = t.cell
			# 첫 원정의 감시자·파수꾼은 전용 모양, 나머지는 카드의 광역 범위
			var shape := BelfryRules.pattern(u,i,battle.history.round)
			if shape != "":
				BelfryRules.telegraph(battle,plan,shape)
			else:
				plan.locked_tiles = _strike_tiles(t, c.area)
			plan.target = null
		u.intents.append(plan)


## 칸 공격이 칠 칸들: 노린 유닛 t 의 칸 + 범위 오프셋. 범위가 비면 그 칸 하나, 격자 밖은 버린다.
func _strike_tiles(t: BattleUnit, area: Array[Vector2i]) -> Array[Vector2i]:
	if area.is_empty():
		return [t.cell]
	var out: Array[Vector2i] = []
	for offset in area:
		var cell := t.cell + offset
		if battle.in_grid(t.side, cell) and not out.has(cell):
			out.append(cell)
	return out


## 적 u 가 이번 라운드에 이미 cell 을 노렸는지
func _aimed(u: BattleUnit, cell: Vector2i) -> bool:
	for plan in u.intents:
		if plan.locked_cell == cell:
			return true
	return false


## 적 u 의 원거리 공격 대상: 상대 편(플레이어 쪽) 살아 있는 유닛 중 어그로 비율로 가중 랜덤.
## 예) 어그로 100 / 300 → 25% / 75%. 어그로가 0 인 유닛은 다른 유닛에 어그로가 있으면 뽑히지 않는다.
## 모두 0 이면 균등하게 고른다. 대상이 없으면 null. (사용자 결정 2026-11-05)
## 도발한 유닛이 있으면 그 유닛들 중에서만 고르고, 은신한 유닛은 고르지 않는다 (모두 은신이면 평소처럼).
func pick_ranged_target(u: BattleUnit) -> BattleUnit:
	var enemies: Array[BattleUnit] = battle.enemies_of(u)
	if enemies.is_empty():
		return null
	# 도발이 있으면 도발한 유닛만, 은신한 유닛은 빼고 (Battle.ranged_candidates)
	var foes: Array[BattleUnit] = battle.ranged_candidates(enemies[0].side)
	var weights: Array[int] = []
	var total := 0
	for f in foes:
		var w := maxi(0, f.get_stat(BattleTypes.Stat.AGGRO))
		weights.append(w)
		total += w
	if total <= 0:
		return foes[battle.rng.randi_range(0, foes.size() - 1)]
	# 0 이상 total 미만의 값을 뽑아, 누적 어그로가 그 값을 넘는 첫 유닛을 고른다.
	var roll: int = battle.rng.randi_range(0, total - 1)
	for i in foes.size():
		roll -= weights[i]
		if roll < 0:
			return foes[i]
	return foes[foes.size() - 1]
