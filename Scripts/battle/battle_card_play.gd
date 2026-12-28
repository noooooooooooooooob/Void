class_name BattleCardPlay
extends RefCounted
## 전투 중 카드 사용 규칙. Battle 이 하나 가지고 있고, Battle.can_play / play_card / effective_card /
## exile_card 가 이것을 부른다. (battle.gd 가 길어져서 카드 사용 부분만 따로 떼어 낸 파일 — 2026-11-05)
##
## 규칙 (설계 문서 3.3, 4.1~4.3, 노션 구현 확정, CLAUDE.md):
## - 쓸 수 있는 조건: 살아 있음 → 손패에 있음 → SP → 대상 → 추가 비용 → 사용 조건
## - 대상: 근접 = 같은 행 맨 앞 적 자동 / 원거리 = 상대 편 지정 / 아군 = 아군(자신 포함) 지정 / 자신 = 사용자
## - 처리: SP 지불 → 추가 비용 지불(소모량 기록) → 범위 안 대상 → 효과 차례로 → 원래 카드를 버린 더미(또는 제외)로
## - 카드 대체: 손패에 있는 동안만. 사용 후 묘지·제외로 갈 때는 원래 카드.
## - 키워드 규칙(예: 소멸 → 사용 후 제외)이 사용 직후 카드를 옮길 수 있다.

## 이 카드 규칙이 속한 전투. Battle 이 이 객체를 들고 있으므로 거꾸로는 약한 참조(WeakRef)로 둔다 —
## 서로 강하게 붙잡으면 RefCounted 가 메모리에서 풀리지 않는다 (코드 리뷰 2026-11-17).
var battle:
	get:
		return _battle.get_ref() if _battle else null
var _battle: WeakRef


func _init(owner_battle) -> void:
	_battle = weakref(owner_battle)



## u 가 손패의 card 를 볼 때·쓸 때 실제로 적용되는 카드.
## u 의 상태 중 replacements 에 card 가 있으면 대체 카드, 없으면 그대로.
## 대체는 손패에 있는 동안만이며, 사용 후 묘지·제외로 갈 때는 원래 카드로 간다. (사용자 확정)
## 그때그때 상태로 판단하므로, 상태가 사라지면 손패 안에서도 원래 카드로 돌아온다.
func effective_card(u: BattleUnit, card: CardData) -> CardData:
	# 적은 예고한 카드를 그대로 쓴다 — 대체 없음 (적 행동 예고 설계 2026-12-08)
	if u.side == BattleTypes.Side.ENEMY:
		return card
	for inst in u.statuses:
		if inst.data.replacements.has(card):
			return inst.data.replacements[card]
	return card


## u 가 card 를 쓸 수 있는지. "" 면 가능, 아니면 이유(UI 툴팁용):
## "dead" 죽음 / "not_in_hand" 손패에 없음 / "sealed" 봉인된 분류 / "sp" SP 부족 / "melee_target" 같은 행에 적 없음 /
## "origin" 대상 지정이 잘못됨 / "cost" 추가 비용 부족 / "condition" 사용 조건 불만족
## origin: 원거리·아군 카드의 기준 유닛 (근접·자신 카드는 무시)
## dash_to: 덮치기 카드(dash_range > 0)의 도착 칸. 덮치기 카드는 근접 대상 검사 대신 이 칸을 본다 —
##   NO_CELL 이면 통과(손패 밝기·고르기용), 아니면 갈 수 있는 칸이어야 함 ("dash_cell"). 그 행에 적이 없어도 된다.
## plan: 적의 예고. 칸 공격이면 유닛이 아니라 칸을 치므로 도발·은신 대상 검사를 하지 않는다 (2026-12-24)
func can_play(u: BattleUnit, card: CardData, origin: BattleUnit = null, dash_to := BattleTypes.NO_CELL,
		plan: EnemyIntent = null) -> String:
	if not u.alive:
		return "dead"
	if not u.hand.has(card):
		return "not_in_hand"
	var eff := effective_card(u, card)
	# 봉인: 그 분류(실제로 쓰는 카드 기준)의 카드는 못 쓴다
	if u.has_seal(eff.category):
		return "sealed"
	if u.sp < eff.sp:
		return "sp"
	var target_reason := ""
	if eff.dash_range > 0:
		target_reason = _dash_error(u, eff, dash_to)
	elif plan == null or not plan.is_tile_strike():
		target_reason = _origin_error(u, eff, origin)
	if target_reason != "":
		return target_reason
	var ctx := card_context(u, eff)
	for cost in eff.costs:
		if not cost.can_pay(ctx):
			return "cost"
	for cond in eff.conditions:
		if not cond.check(ctx):
			return "condition"
	return ""


## u 가 card 를 쓴다. 쓸 수 없으면 아무것도 바꾸지 않고 false.
## 순서: BEFORE_CARD_PLAYED → SP 지불 → 추가 비용 지불(소모량 기록) → 범위 안 대상 정하기 →
##       효과를 위에서부터 차례로 → 원래 카드를 버린 더미(또는 제외 더미)로 → AFTER_CARD_PLAYED
## 덮치기 카드: BEFORE_CARD_PLAYED 앞에서 dash_to 로 이동(옮긴 칸 수 = ctx.values["dashed"]), 기준 유닛은 이동한 뒤의 근접 대상.
##   이동이 카드 단계 밖이라 화면은 이동을 먼저 보여 주고, 공격 연출은 새 칸에서 그 대상을 향해 재생된다 (2026-12-08 사용자 요청).
##   그 행에 적이 없으면 대상 없이 효과를 돌린다 (피해 없음, 카드는 쓴 것으로). dash_to 가 없으면 쓰지 않는다.
func play_card(u: BattleUnit, card: CardData, origin: BattleUnit = null, dash_to := BattleTypes.NO_CELL,
		plan: EnemyIntent = null) -> bool:
	var eff := effective_card(u, card)
	if eff.dash_range > 0 and dash_to == BattleTypes.NO_CELL:
		return false
	if can_play(u, card, origin, dash_to, plan) != "":
		return false
	var ctx := card_context(u, eff)
	# 0. 덮치기: 고른 칸으로 먼저 이동한 뒤 그 행의 근접 대상이 기준 (홍연 4단계 2026-12-08)
	var base: BattleUnit
	if eff.dash_range > 0:
		ctx.values["dashed"] = battle.dash(u, dash_to, eff.dash_range)
		base = battle.melee_target(u)
	else:
		base = _resolve_origin(u, eff, origin)
	battle.events.emit(BattleEvent.make(BattleTypes.Event.BEFORE_CARD_PLAYED, u, base, 0, eff, eff))

	# 1. 비용: SP 는 카드의 sp 값, 추가 비용은 costs 순서대로
	u.sp -= eff.sp
	for cost in eff.costs:
		cost.pay(ctx)

	# 2. 대상: 기준 유닛 주변의 범위 (범위가 비면 기준 유닛 하나). 기준이 없으면(덮치기로 간 행에 적 없음) 대상 없음
	if base:
		ctx.targets = battle.intent_targets(u,plan) if plan else battle.area_targets(base, eff.area)

	# 3. 효과
	for effect in eff.effects:
		effect.apply(ctx)

	# 3-1. 전투 기록: 실제로 쓴 카드(대체·강화 반영). 빌드 세기(본능 고르기 후보용, 홍연 3단계)도 여기서 센다
	battle.history.record_card(u, eff)

	# 4. 카드 이동: 원래 카드가 간다 (대체 카드가 아니라).
	#    키워드 규칙(예: 소멸 → 사용 후 제외)이 먼저 카드를 옮길 기회를 갖고, 아무도 안 옮기면 버린 더미로.
	u.hand.erase(card)
	if not _run_after_use_rules(ctx, eff, card):
		u.discard.append(card)
	battle.events.emit(BattleEvent.make(BattleTypes.Event.AFTER_CARD_PLAYED, u, base, 0, eff, eff))
	return true


## u 가 궁극기(UnitData.ultimate)를 쓸 수 있는지: 살아 있음 → 궁극기가 있음 → 이번 전투에 안 씀 → 사용 조건
func can_use_ultimate(u: BattleUnit) -> bool:
	if not u.alive or u.data.ultimate == null or u.ultimate_used:
		return false
	var ctx := card_context(u, u.data.ultimate)
	return u.data.ultimate.conditions.all(func(c: CardCondition): return c.check(ctx))


## u 가 궁극기를 쓴다. 못 쓰면 false. 비용이 없고 손패·더미·카드 기록과 상관없다 (카드 사용이 아님).
## 순서: ULTIMATE_STARTED → 효과를 위에서부터 차례로 (대상 = 자신) → ULTIMATE_ENDED
func use_ultimate(u: BattleUnit) -> bool:
	if not can_use_ultimate(u):
		return false
	u.ultimate_used = true
	var ult := u.data.ultimate
	battle.events.emit(BattleEvent.make(BattleTypes.Event.ULTIMATE_STARTED, u, u, 0, ult, ult))
	var ctx := card_context(u, ult)
	ctx.targets = [u] as Array[BattleUnit]
	for effect in ult.effects:
		effect.apply(ctx)
	battle.events.emit(BattleEvent.make(BattleTypes.Event.ULTIMATE_ENDED, u, u, 0, ult, ult))
	return true


## 카드 사용용 실행 정보: 행위자 = 주인 = 사용자, 출처 = 실제로 쓰는 카드
func card_context(u: BattleUnit, eff: CardData) -> EffectContext:
	var ctx := EffectContext.new()
	ctx.battle = battle
	ctx.actor = u
	ctx.owner = u
	ctx.card = eff
	ctx.source = eff
	return ctx


## 대상 지정이 잘못됐으면 이유, 맞으면 "".
func _origin_error(u: BattleUnit, eff: CardData, origin: BattleUnit) -> String:
	match eff.attack_type:
		"melee":
			return "" if battle.melee_target(u) else "melee_target"
		"ranged":
			if not (origin and origin.alive and origin.side != u.side):
				return "origin"
			# 도발한 유닛이 있으면 그 유닛만, 은신한 유닛은 못 고름 (규칙은 Battle.ranged_candidates)
			return "" if battle.ranged_candidates(origin.side).has(origin) else "origin"
		"ally":
			return "" if origin and origin.alive and origin.side == u.side else "origin"
		"self":
			return ""
	return "origin"


## 덮치기 카드의 도착 칸이 잘못됐으면 "dash_cell", 맞거나 아직 안 골랐으면(NO_CELL) "".
func _dash_error(u: BattleUnit, eff: CardData, dash_to: Vector2i) -> String:
	if dash_to == BattleTypes.NO_CELL:
		return ""
	return "" if battle.dash_cells(u, eff.dash_range).has(dash_to) else "dash_cell"


## 공격 종류에 따른 기준 유닛: 근접 = 같은 행 맨 앞 적(자동), 원거리·아군 = 지정한 유닛, 자신 = 사용자
func _resolve_origin(u: BattleUnit, eff: CardData, origin: BattleUnit) -> BattleUnit:
	match eff.attack_type:
		"melee":
			return battle.melee_target(u)
		"self":
			return u
	return origin


## u 의 card 를 제외 더미로 보낸다 (이번 전투에서 다시 돌아오지 않음). CARD_EXILED 발행.
## 키워드 규칙(ExileAfterUseRule 등)이 부른다.
func exile_card(u: BattleUnit, card: CardData) -> void:
	u.exiled.append(card)
	battle.events.emit(BattleEvent.make(BattleTypes.Event.CARD_EXILED, u, null, 0, null, card))


## 실제로 쓴 카드(eff)에 붙은 키워드들의 규칙에 "사용 직후" 시점을 알린다.
## 규칙 중 하나라도 카드(원래 카드 card)를 옮겼으면 true. 한 번 옮겨지면 나머지 규칙은 묻지 않는다.
func _run_after_use_rules(ctx: EffectContext, eff: CardData, card: CardData) -> bool:
	for id in eff.keywords:
		var kw: KeywordData = battle.keyword(id)
		if kw == null:
			continue
		for rule in kw.rules:
			if rule and rule.after_use(ctx, card):
				return true
	return false
