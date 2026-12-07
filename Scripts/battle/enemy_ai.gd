class_name EnemyAI
extends RefCounted
## 적의 차례 진행. Battle 이 하나 가지고 있고, Battle.run_enemy_turn 이 이것을 부른다.
## (battle.gd 가 길어져서 적 행동만 따로 떼어 낸 파일 — 2026-11-05)
##
## 규칙 (설계 문서 4.9, 노션 아이디어 박스):
## - 적도 아군과 같은 차례 순서를 거친다 (차례 시작 → SP 회복 → 드로우 → 행동 → 엔드 → 종료).
##   그래서 적에게 걸린 출혈·혈갑도 똑같이 발동한다.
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
	if not battle.begin_turn(u):
		return
	# 1. 드로우 페이즈에 뽑은 카드를 써 본다.
	if not _try_play(u, u.hand[0] if not u.hand.is_empty() else null):
		# 2. 못 쓰면 한 장 더 꺼내서 그 카드를 써 본다 (일반 적: 덱에서, 보스: 순서상 다음 카드).
		var before := u.hand.size()
		if u.data.is_boss:
			battle.draw_boss_card(u)
		else:
			battle.draw(u, 1, false)
		if u.hand.size() > before:
			_try_play(u, u.hand[u.hand.size() - 1])
	# 3. 차례 종료 (남은 손패는 전부 버린다)
	battle.end_turn(u)


## 라운드 시작: 적 u 의 이번 라운드 행동 수(speed_rolls 크기)만큼 예고를 새로 만든다.
## 남아 있던 예고(지난 라운드에 못 쓴 것)는 먼저 버린 더미로 보낸다.
## 원거리 카드는 지금 어그로 가중 랜덤으로 대상을 골라 기억한다 (대상이 없으면 null).
func make_intents(u: BattleUnit) -> void:
	battle.discard_intents(u)
	for i in u.speed_rolls.size():
		var c: CardData = battle.deck_rules.take_card(u)
		if c == null:
			break
		var t: BattleUnit = pick_ranged_target(u) if c.attack_type == "ranged" else null
		u.intents.append(EnemyIntent.new(c, t))


## card 를 쓸 수 있으면 대상을 골라 쓰고 true. 못 쓰거나 카드가 없으면 false.
func _try_play(u: BattleUnit, card: CardData) -> bool:
	if card == null or not u.alive:
		return false
	var origin := _pick_origin(u, battle.effective_card(u, card))
	if battle.can_play(u, card, origin) != "":
		return false
	return battle.play_card(u, card, origin)


## 카드의 공격 종류에 따라 기준 유닛을 고른다.
## 근접은 Battle 이 자동으로 정하므로 null. 원거리는 어그로 가중 랜덤. 아군·자신은 자기 자신.
func _pick_origin(u: BattleUnit, card: CardData) -> BattleUnit:
	match card.attack_type:
		"ranged":
			return pick_ranged_target(u)
		"ally", "self":
			return u
	return null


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
