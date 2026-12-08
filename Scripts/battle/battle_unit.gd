class_name BattleUnit
extends RefCounted
## 전투 중인 유닛 한 명 (아군 캐릭터 또는 적).
## 기본 스탯은 UnitData 에서 읽고, HP·SP·방어도·스태미너·상태·덱 같은 "지금 상태"는 여기서 들고 있다.
##
## 상태 붙이기·떼기는 보통 Battle.apply_status / change_stacks / remove_status 를 통해 한다.
## (그쪽이 이벤트 발행·트리거 구독·행동 순서 갱신까지 처리한다.)
## 여기 있는 add_status / change_stacks / remove_status 는 데이터만 바꾸는 하위 단계다.

## 기본 데이터 (스탯, 덱, 패시브, 장비)
var data: UnitData
## 편 (BattleTypes.Side)
var side: int
## 자기 편 격자 안의 칸 (열, 행). 열은 클수록 앞(상대 쪽).
var cell: Vector2i
## 현재 HP. 넣는 값은 항상 0 ~ 최대 HP 사이로 맞춰진다 (사용자 결정 2026-11-16:
## HP 가 최대보다 높거나 0 보다 낮은 순간은 없어야 한다 — 피해 이벤트 도중에도).
var hp: int:
	set(value):
		hp = clampi(value, 0, maxi(0, get_stat(BattleTypes.Stat.HP)))
## 현재 SP / 방어도 / 스태미너
var sp: int = 0
var block: int = 0
var stamina: int
## 살아 있는지. HP 가 0 이 되면 false.
var alive: bool = true
## 붙어 있는 상태들
var statuses: Array[StatusInstance] = []
## 의뢰 덱: 이 유닛이 전투마다 들고 들어가는 카드 목록. 만들 때 UnitData.deck 을 복사한다.
## 의뢰 동안 같은 유닛을 다시 쓰므로 상점의 구매·제거·강화가 의뢰 끝까지 유지되고,
## 새 의뢰는 새 유닛이라 기본 덱으로 돌아간다 (상점 설계 2026-11-17: 덱 변경은 의뢰 안에서만).
## UnitData.deck(리소스 원본)은 절대 바꾸지 않는다.
## 처음 읽을 때 복사한다 — 유닛을 만든 뒤 data.deck 을 채우는 경우(테스트·시험 전투)에도 그 덱으로 시작하게.
var run_deck: Array[CardData]:
	get:
		if not _run_deck_ready:
			_run_deck = data.deck.duplicate()
			_run_deck_ready = true
		return _run_deck
	set(value):
		_run_deck = value
		_run_deck_ready = true
var _run_deck: Array[CardData] = []
var _run_deck_ready := false
## 덱 / 손패 / 버린 카드 더미 (캐릭터마다 따로, 전투 안에서만)
var deck: Array[CardData] = []
var hand: Array[CardData] = []
var discard: Array[CardData] = []
## 제외 더미: 이번 전투에서 다시 돌아오지 않는 카드 (소멸 키워드 등). 덱을 다시 섞을 때도 쓰지 않는다.
var exiled: Array[CardData] = []
## 이번 차례에 남은 이동력 (칸)
var move_left: int = 0
## 이번 라운드에 행동마다 굴린 속도 (보정 전 값). roll_speeds 가 채운다. 크기 = 행동 횟수.
var speed_rolls: Array[int] = []
## 이번 라운드에 이 유닛에게 카드 피해를 준 유닛들 (행위자가 있고 출처가 카드인 피해). 라운드 시작·전투 시작에 비운다.
## 예) 무리 사냥 "이번 라운드에 아군이 공격한 적이면 피해 +60%" (HitThisRoundCondition, 홍연 4단계 2026-12-08)
var round_attackers: Array[BattleUnit] = []
## 이번 전투에서 쓴 카드의 빌드별 장수 { 빌드: 장수 }. 빌드 "none" 은 세지 않는다. start_battle 이 비운다.
## 본능 고르기 후보 1장을 가장 많이 쓴 빌드에서 뽑는 데 쓴다 (홍연 3단계 2026-12-05).
var build_counts: Dictionary = {}
## 본능 고르기 대기 수: 레벨업마다 +1, 고르면 −1. 화면은 0 보다 크면 고르기 창을 띄운다 (홍연 3단계)
var pending_instinct_picks: int = 0
## 지금 고르기의 후보 (한 번 굴리면 고를 때까지 그대로). 고르면 비운다.
var instinct_offers: Array[InstinctData] = []
## 이번 전투에서 고른 본능들 (다시 후보로 나오지 않음)
var picked_instincts: Array[InstinctData] = []
## 보스가 다음에 쓸 카드의 순번 (보스는 덱 순서대로 쓴다)
var boss_index: int = 0
## 적의 이번 라운드 행동 예고 (맨 앞 = 다음 차례에 쓸 것). 라운드 시작에 EnemyAI.make_intents 가 채우고,
## 차례마다 Battle.begin_turn 이 맨 앞을 꺼낸다. 아군은 늘 비어 있다. (2026-12-08 적 행동 예고)
var intents: Array[EnemyIntent] = []
## 전투에 들어온 순서. 속도가 같을 때 순서를 정하는 기준.
var initial_index: int = 0
## 이 유닛이 속한 전투 (Battle). Battle 이 넣어 준다. 의뢰 파티는 다음 전투에 다시 들어가며 바뀐다.
## 약한 참조(WeakRef)로 둔다: Battle.units 가 유닛을 들고 있어서 서로 강하게 잡으면 전투가 끝나도 풀리지 않는다.
var battle:
	get:
		return _battle.get_ref() if _battle else null
	set(value):
		_battle = weakref(value) if value else null
var _battle: WeakRef

## 스탯 종류 → UnitData 의 기본값 필드 이름
const _BASE_FIELDS := {
	BattleTypes.Stat.HP: "max_hp",
	BattleTypes.Stat.SP: "max_sp",
	BattleTypes.Stat.ATTACK: "attack",
	BattleTypes.Stat.DEFENSE: "defense",
	BattleTypes.Stat.MOVE: "move",
	BattleTypes.Stat.CRIT_RATE: "crit_rate",
	BattleTypes.Stat.CRIT_DAMAGE: "crit_damage",
	BattleTypes.Stat.AGGRO: "aggro",
	BattleTypes.Stat.STAMINA: "max_stamina",
	BattleTypes.Stat.ACTIONS: "actions_per_round",
}


## 유닛을 만든다. HP 와 스태미너는 최대치로 시작한다.
## 장비는 착용하고 있으면 항상 적용되므로(사용자 결정), 만드는 순간 장비의 상태를 붙인다.
## (전투 밖 — 예: 파티 화면 — 에서 스탯을 봐도 장비가 반영된다. 장비 트리거는 전투가 구독을 연결한다)
func _init(unit_data: UnitData, unit_side: int, unit_cell: Vector2i) -> void:
	data = unit_data
	side = unit_side
	cell = unit_cell
	hp = data.max_hp
	stamina = data.max_stamina
	for equip in data.equipment:
		if equip == null:
			continue
		for status in equip.statuses:
			if status:
				add_status(status, 0, self)
	# 장비 HP 보너스까지 더한 최대치로 시작한다.
	hp = get_stat(BattleTypes.Stat.HP)


## 지금 스탯 값. 기본값에 붙어 있는 모든 상태의 보정을 적용한다.
## 공식 (기획 결정): floor(기본 × (1 + %보정 합 / 100)) + 고정보정 합
## 값을 저장해 두지 않고 매번 계산한다 (HP 에 따라 변하는 보정이 있으므로).
func get_stat(stat: int) -> int:
	if stat == BattleTypes.Stat.SPEED:
		# 속도는 범위라 기본값이 하나가 아니다. 굴린 값에 보정을 적용하는 action_speed 를 쓴다.
		push_error("BattleUnit.get_stat(SPEED) 는 쓰지 않는다. action_speed(i) / modified_speed(v) 를 쓸 것")
		return 0
	return _modified(stat, data.get(_BASE_FIELDS[stat]))


## 이번 라운드의 속도를 굴린다: 행동 횟수만큼, 속도 범위(최소~최대) 안에서 하나씩. (기획 결정)
## rng 는 전투의 난수 생성기 (같은 시드면 같은 결과).
func roll_speeds(rng: RandomNumberGenerator) -> void:
	speed_rolls.clear()
	var lo := mini(data.speed_min, data.speed_max)
	var hi := maxi(data.speed_min, data.speed_max)
	for i in maxi(0, get_stat(BattleTypes.Stat.ACTIONS)):
		speed_rolls.append(rng.randi_range(lo, hi))


## i 번째 행동의 지금 속도 = 굴린 값에 속도 보정(감속·가속)을 적용한 값.
func action_speed(i: int) -> int:
	return modified_speed(speed_rolls[i])


## 속도 값 하나에 지금 붙어 있는 속도 보정을 적용한다. 최종 속도는 최소 1 (둔화 "최소 1", 항상 적용).
func modified_speed(rolled: int) -> int:
	return maxi(1, _modified(BattleTypes.Stat.SPEED, rolled))


## 기본값 base 에 붙어 있는 모든 상태의 stat 보정을 적용한다.
## 공식 (기획 결정): floor(기본 × (1 + %보정 합 / 100)) + 고정보정 합
## SET 보정이 하나라도 있으면 그 결과 대신 SET 값 중 가장 작은 값 (예: 속박 — 이동 0).
func _modified(stat: int, base: float) -> int:
	var percent := 0.0
	var flat := 0.0
	var fixed: Array[float] = []
	# 보정의 배율(scale)은 이 유닛 기준으로 계산한다.
	var ctx := EffectContext.new()
	ctx.actor = self
	ctx.owner = self
	ctx.battle = battle
	for inst in statuses:
		for mod in inst.data.modifiers:
			if mod.stat != stat:
				continue
			_add_mod(mod, ctx, fixed)
			if mod.kind == BattleTypes.ModKind.PERCENT:
				percent += mod.contribution(ctx)
			elif mod.kind == BattleTypes.ModKind.FLAT:
				flat += mod.contribution(ctx)
	# 장비 스탯: 착용 중이면 항상 적용 (기획 결정). 매번 장비에서 읽으므로 장비를 빼면 바로 빠진다.
	for equip in data.equipment:
		if equip == null:
			continue
		for mod in equip.stats:
			if mod == null or mod.stat != stat:
				continue
			_add_mod(mod, ctx, fixed)
			if mod.kind == BattleTypes.ModKind.PERCENT:
				percent += mod.contribution(ctx)
			elif mod.kind == BattleTypes.ModKind.FLAT:
				flat += mod.contribution(ctx)
	if not fixed.is_empty():
		return floori(fixed.min())
	return floori(base * (1.0 + percent / 100.0)) + floori(flat)


## SET 보정이면 그 값을 fixed 에 모은다 (_modified 도우미).
func _add_mod(mod: StatModifier, ctx: EffectContext, fixed: Array[float]) -> void:
	if mod.kind == BattleTypes.ModKind.SET:
		fixed.append(mod.contribution(ctx))


## 붙어 있는 상태들의 숫자 칸(StatusData 의 field) 합. 예) status_sum(&"damage_taken_percent") → 취약+보호 = 0
func status_sum(field: StringName) -> float:
	var total := 0.0
	for inst in statuses:
		if not rules_active(inst):
			continue
		total += float(inst.data.get(field))
	return total


## 상태의 "전투 규칙" 칸이 지금 적용되는지: 조건 상태(requires_status_id)가 없거나, 주인이 그 상태를 가지고 있으면 true.
## 예) 버티는 짐승은 광폭일 때만 받는 피해 −20% (홍연 3단계 2026-12-05)
func rules_active(inst: StatusInstance) -> bool:
	var need: String = inst.data.requires_status_id
	return need == "" or get_status(need) != null


## 카드 피해 고정 보너스 합: 상태마다 수치 × card_damage_bonus_per_stack (수치를 안 쓰는 상태는 1 로 침).
## DamageEffect 가 카드 피해의 기준값에 더한다. 예) 들끓는 피 3 → +3
func card_damage_bonus() -> float:
	var total := 0.0
	for inst in statuses:
		var per: float = inst.data.card_damage_bonus_per_stack
		if per != 0.0:
			total += per * (inst.stacks if inst.data.uses_stacks else 1)
	return total


## bool 칸(StatusData 의 field)이 true 인 첫 상태. 없으면 null. 예) first_status_with(&"prevents_death") → 불굴
func first_status_with(field: StringName) -> StatusInstance:
	for inst in statuses:
		if inst.data.get(field) and rules_active(inst):
			return inst
	return null


## 이 분류(attack / skill / special)의 카드가 봉인돼 있는지
func has_seal(category: String) -> bool:
	for inst in statuses:
		if inst.data.sealed_category != "" and inst.data.sealed_category == category:
			return true
	return false


## 은신 상태인지 (원거리 대상으로 고를 수 없음 — 규칙은 Battle.ranged_candidates)
func is_stealthed() -> bool:
	return first_status_with(&"stealth") != null


## 상태를 붙인다. 이미 같은 id 의 상태가 있으면 수치를 더하고 부여자를 갱신한다 (기획 결정: 수치 합침).
## 반환: 붙어 있는 상태 인스턴스 (새로 만들었든 합쳤든).
func add_status(status: StatusData, stacks: int, applier: BattleUnit) -> StatusInstance:
	var inst := get_status(status.id)
	if inst:
		# 큰 쪽 유지 (표식: 출혈) 아니면 더하기
		inst.stacks = maxi(inst.stacks, stacks) if status.keep_higher_stacks else inst.stacks + stacks
		# 최대 수치 (상처가 힘 등)
		if status.max_stacks > 0:
			inst.stacks = mini(inst.stacks, status.max_stacks)
		inst.applier = applier
		_fit_hp()
		return inst
	inst = StatusInstance.new()
	inst.data = status
	inst.owner = self
	inst.applier = applier
	inst.stacks = mini(stacks, status.max_stacks) if status.max_stacks > 0 else stacks
	statuses.append(inst)
	_fit_hp()
	return inst


## id 로 붙어 있는 상태를 찾는다. 없으면 null.
func get_status(id: String) -> StatusInstance:
	for inst in statuses:
		if inst.data.id == id:
			return inst
	return null


## 상태의 현재 수치. 없으면 0.
func stacks_of(id: String) -> int:
	var inst := get_status(id)
	return inst.stacks if inst else 0


## 상태 수치를 delta 만큼 바꾼다. 수치를 쓰는 상태가 0 이하가 되면 제거한다.
## 단, 패시브(태그 PASSIVE)는 0 이 되어도 남는다 — 핏방울처럼 쌓았다가 비용으로 전부 쓰는 카운터가
## 사라지면 그 전투 동안 다시 쌓이지 않기 때문 (수치는 0 아래로 내려가지 않는다).
## 반환: 이번에 제거됐으면 true.
func change_stacks(id: String, delta: int) -> bool:
	var inst := get_status(id)
	if inst == null:
		return false
	inst.stacks += delta
	if inst.stacks <= 0 and inst.data.tag == BattleTypes.StatusTag.PASSIVE:
		inst.stacks = 0
		_fit_hp()
		return false
	if inst.data.uses_stacks and inst.stacks <= 0:
		remove_status(id)
		return true
	_fit_hp()
	return false


## 상태를 뗀다. 반환: 뗀 인스턴스 (active = false). 없으면 null.
func remove_status(id: String) -> StatusInstance:
	var inst := get_status(id)
	if inst == null:
		return null
	statuses.erase(inst)
	inst.active = false
	_fit_hp()
	return inst


## 상태가 붙거나 떨어지거나 수치가 바뀐 뒤 부른다: 최대 HP 가 줄었으면 현재 HP 도 거기까지 내린다.
## (hp 의 setter 가 0 ~ 최대 HP 로 맞추므로 같은 값을 다시 넣기만 하면 된다)
func _fit_hp() -> void:
	hp = hp
