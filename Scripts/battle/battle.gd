class_name Battle
extends RefCounted
## 전투 하나. 유닛·격자·이벤트·난수를 갖고, 피해·회복·방어도·상태 처리 규칙을 실행한다.
## 화면(씬) 없이 동작하는 순수 로직이라 테스트에서 바로 만들어 쓸 수 있다.
##
## 섹션: 전투·라운드·차례 진행 / 덱 / 격자 / 적 / 이동 / 카드 / 피해·회복·방어도 / 아이템 / 상태 / 사망
## 덱 규칙(준비·드로우·섞기)은 battle_deck.gd, 카드 사용 규칙은 battle_card_play.gd 로 분리 (2026-11-05)
## 규칙 출처: docs/superpowers/specs/2026-11-03-card-effect-system-design.md (3장, 4장)
##
## 격자 좌표: 편마다 따로인 격자의 Vector2i(열, 행). 열 0 = 뒤, 열 (그 편의 열 수 - 1) = 맨 앞(상대 쪽).
## 격자 크기는 전투마다 정한다. 행 수는 양쪽 공통, 열 수는 편마다 다를 수 있다. (기획 결정)
## (화면에서 아군은 왼쪽·적은 오른쪽에 그리는 것은 UI 의 몫 — 적 격자는 화면에서 좌우가 뒤집혀 보인다)
## 광역 오프셋은 격자 좌표가 아니라 **화면 기준**(+x = 화면 오른쪽)이다. 웹 에디터의 5×5 칸을
## 보이는 대로 그리면 되게 하려는 것 (2026-12-04 사용자 결정). 적 격자에 쓸 때만 x 를 뒤집는다 → area_targets

## 전투에 참여한 모든 유닛 (죽은 유닛도 남아 있고 alive 로 구분한다)
var units: Array[BattleUnit] = []
## 이 전투의 이벤트 관리자. 상태·패시브·장비·화면이 여기에 구독한다.
var events := BattleEvents.new()
## 이 전투의 카드 사용·피해 기록 (라운드 번호 포함). "이번 라운드에 ~했나" 는 여기에 물어본다
var history := BattleHistory.new()
## 이 전투의 모든 난수(치명타, 섞기, 적 선택)는 여기서 뽑는다. 시드를 주면 결과가 재현된다.
var rng := RandomNumberGenerator.new()
## 스태미너가 0이 됐을 때 붙일 상태 (기절·탈진 등, 기획 미정이라 비워 둘 수 있음)
var stamina_break_status: StatusData = null
## 전투 밖에서 온 상태들 (공허 지도의 결정·잠식). start_battle 전에 넣으면 전투 시작 때 그 편 전원에게 걸린다
var field_statuses: Array[FieldStatus] = []
## 이 전투가 시작할 때의 날씨 (null = 날씨 없음). start_battle 전에 넣는다. 전투 중 날씨가 바뀌어도 그대로 남는다
var base_weather: WeatherData = null
## 지금 날씨 (null = 없음). 바꿀 때는 set_weather() 로
var weather: WeatherData = null
## 격자 행 수 (양쪽 편 공통)
var grid_rows: int = BattleTypes.DEFAULT_GRID_ROWS
## 이번 라운드의 행동 순서 (속도 순, 행동 단위)
var turn_order := TurnOrder.new()
## 격자 이동 규칙 (battle_movement.gd)
var movement: BattleMovement
## 적 행동 (enemy_ai.gd)
var enemy_ai: EnemyAI
## 붉은 칸에서 벗어나면 카드를 뽑는 보상과 장신구 규칙(BelfryRules)을 쓰는지. 첫 원정에서만 켠다.
## 칸 공격 자체는 카드가 정한다 (CardData.tile_strike)
var dodge_rewards := false
## 이번 라운드에 회피 보상을 아직 받을 수 있는 아군들 {유닛: true}
var escape_ready := {}
## 회피 보상을 받았다
signal clean_escape(unit: BattleUnit)
## 첫 연습 전투: 첫 라운드에 주인공의 칸을 반드시 노린다
var teach_dodge := false
## 칸 공격이 빗나갔다 (at = 노린 칸)
signal strike_evaded(unit: BattleUnit, at: Vector2i)
## 덱 규칙 (battle_deck.gd)
var deck_rules: BattleDeck
## 카드 사용 규칙 (battle_card_play.gd)
var card_play: BattleCardPlay
## 지금 차례인 유닛 (next_turn 이 정한다)
var current: BattleUnit = null
## 지금 차례(행동)의 속도 — 행동 순서 표시용. 라운드 중 재정렬돼도 이미 시작한 차례의 값은 그대로.
var current_speed: int = 0
## 전투 종료 이벤트를 이미 냈는지 (한 번만 내기 위해)
var _ended := false
# 날씨를 바꾸는 중인지, 그동안 들어온 다음 날씨들 (set_weather)
var _changing_weather := false
var _weather_queue: Array[WeatherData] = []
## 키워드 데이터 폴더. 카드의 키워드 id 로 키워드의 규칙 부품(예: 소멸 → 사용 후 제외)을 찾는다.
var keyword_dir := "res://cards/keywords"
## 키워드 id → KeywordData. 한 번 읽은 키워드를 담아 둔다 (테스트에서는 직접 채워 넣는다).
var keyword_cache: Dictionary = {}
## 편 → 그 편 격자의 열 수
var grid_cols := {
	BattleTypes.Side.ALLY: BattleTypes.DEFAULT_GRID_COLS,
	BattleTypes.Side.ENEMY: BattleTypes.DEFAULT_GRID_COLS,
}


## units: 참여 유닛들. 배열 순서가 initial_index 가 된다 (속도가 같을 때 순서 기준).
## battle_seed: 난수 시드. 0 이어도 고정 시드로 동작한다(테스트 재현용).
## rows / ally_cols / enemy_cols: 이 전투의 격자 크기. 생략하면 기본 3행 × 4열.
## (BattleSession 이 BattleData 의 격자 크기를 넘겨 준다)
func _init(battle_units: Array[BattleUnit], battle_seed: int = 0,
		rows: int = BattleTypes.DEFAULT_GRID_ROWS,
		ally_cols: int = BattleTypes.DEFAULT_GRID_COLS,
		enemy_cols: int = BattleTypes.DEFAULT_GRID_COLS) -> void:
	units = battle_units
	rng.seed = battle_seed
	grid_rows = rows
	grid_cols[BattleTypes.Side.ALLY] = ally_cols
	grid_cols[BattleTypes.Side.ENEMY] = enemy_cols
	movement = BattleMovement.new(self)
	enemy_ai = EnemyAI.new(self)
	deck_rules = BattleDeck.new(self)
	card_play = BattleCardPlay.new(self)
	for i in units.size():
		units[i].battle = self
		units[i].initial_index = i


# --- 전투·라운드·차례 진행 ---
# 규칙 (설계 문서 3.1, 사용자 결정 2026-11-04):
#   라운드 시작 → 방어도 초기화 → 행동마다 속도 굴려 줄 세우기
#   차례(행동 하나): TURN_START → SP 가득 → 이동력 = 이동속도 → 드로우 → DRAW_PHASE → STANDBY_PHASE
#                    → (행동: 카드 사용·이동) → END_PHASE → 손패 전부 버림 → TURN_END
#   한쪽이 전멸하면 전투 종료

## 전투를 시작한다. 같은 BattleUnit 을 다음 전투에 다시 써도 되도록 전투 상태를 새로 맞춘다.
## (의뢰 안에서는 HP 가 이어진다 — HP 는 건드리지 않는다)
## 1. 덱을 데이터에서 복사해 섞고, 손패·버린 더미·제외 더미를 비운다.
## 2. 스태미너는 최대치, 방어도는 0 (스태미너는 전투마다 리셋 — 설계 문서 3.6).
## 3. 장비가 아닌 상태(지난 전투의 출혈·패시브 등)를 뗀다. 장비 상태는 항상 붙어 있으므로 남긴다.
## 4. 남은 장비 상태의 트리거를 이 전투의 이벤트에 새로 연결한다 (지난 전투의 구독 id 는 버린다).
## 5. 패시브 상태를 새로 붙인다 (건 유닛 = 자신, 수치 0 — 쌓는 패시브가 0 부터 세도록).
## 6. 공허 지도에서 온 상태(field_statuses: 결정·잠식)를 그 편 전원에게 건다.
## 7. 이 전투의 날씨(base_weather)를 건다. 지난 전투에서 바뀐 날씨는 3번에서 이미 떨어졌다.
## 8. BATTLE_START → 첫 라운드
func start_battle() -> void:
	history.clear()
	for u in units:
		deck_rules.prepare(u)
	for u in units:
		u.stamina = u.get_stat(BattleTypes.Stat.STAMINA)
		u.block = 0
		u.ultimate_used = false
		u.pending_instinct_picks = 0
		u.instinct_offers.clear()
		u.picked_instincts.clear()
		var gear := _equipment_statuses(u)
		for inst in u.statuses.duplicate():
			if not gear.has(inst.data):
				u.remove_status(inst.data.id)
		for inst in u.statuses:
			inst.subscription_ids.clear()
			_subscribe_triggers(inst)
		for status in u.data.passives:
			if status:
				apply_status(u, status, 0, u)
		for field in field_statuses:
			if field.side == u.side:
				apply_status(u, field.status, field.stacks, u)
	_weather_queue.clear()
	_changing_weather = true
	weather = base_weather
	_apply_weather()
	_run_weather_queue()
	events.emit(BattleEvent.make(BattleTypes.Event.BATTLE_START))
	start_round()


## 전투 중에 날씨를 바꾼다 (null = 날씨 없음). 이 전투에서만 유지된다. 지금과 같은 날씨면 아무 일 없음.
## 바꾸는 도중의 반응(상태가 붙고 떨어질 때 등)이 또 부르면, 앞의 변경이 끝난 뒤 차례로 바꾼다 (상태가 섞이지 않게)
func set_weather(next: WeatherData) -> void:
	_weather_queue.append(next)
	if not _changing_weather:
		_run_weather_queue()


# 줄 선 날씨 변경을 차례로 처리한다
func _run_weather_queue() -> void:
	_changing_weather = true
	while not _weather_queue.is_empty():
		_change_weather(_weather_queue.pop_front())
	_changing_weather = false


# 날씨 한 번 바꾸기
# 1. 지금 날씨의 상태를 모두에게서 뗀다.
# 2. 새 날씨의 상태를 살아 있는 유닛에게 건다.
# 3. WEATHER_CHANGED 발행 (화면의 아이콘·비 갱신용)
func _change_weather(next: WeatherData) -> void:
	if next == weather:
		return
	if weather:
		for u in units:
			for status in weather.statuses_for(u.side):
				remove_status(u, status.id)
	weather = next
	_apply_weather()
	events.emit(BattleEvent.make(BattleTypes.Event.WEATHER_CHANGED, null, null, 0, next))


# 지금 날씨의 상태를 살아 있는 유닛 전원에게 건다. 건 유닛 = 자신 (공허 지도의 상태와 같음)
func _apply_weather() -> void:
	if weather == null:
		return
	for u in living_all():
		for status in weather.statuses_for(u.side):
			apply_status(u, status, 0, u)


## 새 라운드를 연다.
## 1. 방어도 초기화: "방어도 유지" 상태(keeps_block)가 없는 유닛만. 방어도가 있었으면 BLOCK_RESET 발행.
## 2. 살아 있는 유닛들이 행동마다 속도를 굴려 행동 순서를 정한다.
## 3. ROUND_START 발행 — 순서가 정해진 뒤라서 받는 쪽(화면 등)이 이번 라운드 순서표를 바로 읽을 수 있다.
##    ROUND_START 반응으로 속도가 바뀌면 상태 변경 시 재정렬(_refresh_speeds)이 처리한다.
func start_round() -> void:
	for u in units:
		if u.alive and u.block > 0 and not _keeps_block(u):
			u.block = 0
			events.emit(BattleEvent.make(BattleTypes.Event.BLOCK_RESET, null, u))
	turn_order.start_round(living_all(), rng)
	# 행동 수가 정해졌으니 적마다 이번 라운드 행동을 미리 정한다 (화면이 ROUND_START 에 바로 읽을 수 있게 그 전에)
	for u in living(BattleTypes.Side.ENEMY):
		enemy_ai.make_intents(u)
	# 새 라운드 번호 (이번 라운드 기록은 이 번호로 묶인다 — 무리 사냥 등)
	history.next_round()
	if dodge_rewards:
		BelfryRules.begin_round(self)
	# 라운드당 발동 횟수를 새로 센다 (표식: 출혈 "라운드당 3회", 홍연 4단계 2026-12-08)
	for u in units:
		for inst in u.statuses:
			inst.triggers_this_round = 0
	events.emit(BattleEvent.make(BattleTypes.Event.ROUND_START))


## 다음 차례(행동 하나)의 유닛을 정해서 돌려준다. 차례 진행(begin_turn)은 부르는 쪽이 한다.
## 라운드의 행동을 다 썼으면 ROUND_END → 새 라운드. 전투가 끝났거나 행동할 유닛이 없으면 null.
## 행동 횟수가 2 인 유닛은 한 라운드에 두 번 반환된다 (행동 하나 = 온전한 차례 하나).
## 아무도 행동하지 않는 라운드(살아 있는 유닛 전원의 행동 횟수가 0)는 그대로 끝내고 다음 라운드로 넘긴다
## (사용자 결정 2026-11-16). 그런 라운드가 EMPTY_ROUND_LIMIT 번 이어지면 더 진행하지 않고 null.
func next_turn() -> BattleUnit:
	if winner() != -1:
		return null
	var rounds := 0
	while turn_order.is_round_over():
		if rounds >= BattleTypes.EMPTY_ROUND_LIMIT:
			push_warning("Battle: 아무도 행동하지 않는 라운드가 %d 번 이어져 진행을 멈춤" % rounds)
			current = null
			return null
		rounds += 1
		events.emit(BattleEvent.make(BattleTypes.Event.ROUND_END))
		start_round()
		# 라운드 끝·시작 반응으로 한쪽이 전멸했으면 차례를 열지 않는다
		if winner() != -1:
			current = null
			return null
	var entry := turn_order.pop_next()
	current = entry.get("unit") if not entry.is_empty() else null
	current_speed = entry.get("speed", 0)
	return current


## 차례를 시작한다: TURN_START → SP 가득 회복 → 이동력 = 이동속도 → 드로우 → DRAW_PHASE → STANDBY_PHASE.
## 드로우: 아군은 draw_count 장. 적은 뽑지 않고 맨 앞 행동 예고 카드를 손패로 옮긴다 (이벤트 없음 —
## CARD_DRAWN 은 라운드 시작에 예고를 만들 때 이미 났다, 2026-12-08).
## (출혈 같은 DRAW_PHASE 효과로 죽을 수 있다)
## 반환: 차례를 이어갈 수 있으면 true (유닛이 살아 있음). false 면 부르는 쪽이 이 차례를 건너뛴다.
func begin_turn(u: BattleUnit) -> bool:
	events.emit(BattleEvent.make(BattleTypes.Event.TURN_START, u))
	u.sp = maxi(0, u.get_stat(BattleTypes.Stat.SP))  # 쇠약 등으로 최대 SP 가 0 아래여도 SP 는 0
	u.move_left = u.get_stat(BattleTypes.Stat.MOVE)
	if u.side == BattleTypes.Side.ENEMY:
		if not u.intents.is_empty():
			u.hand.append(u.intents.pop_front().card)
	else:
		draw(u, _draw_count(u))
	events.emit(BattleEvent.make(BattleTypes.Event.DRAW_PHASE, u))
	if u.alive:
		events.emit(BattleEvent.make(BattleTypes.Event.STANDBY_PHASE, u))
	return u.alive


## 차례 시작에 뽑을 장수: 아군 = draw_count + 상태의 드로우 증감(방해 등) 합, 최소 0 / 일반 적 = 1.
## 드로우 증감은 아군에게만 (사용자 결정 2026-12-02: 적은 1장 뽑기·못 쓰면 한 장 더 규칙이라 의미 없음).
func _draw_count(u: BattleUnit) -> int:
	if u.side != BattleTypes.Side.ALLY:
		return 1
	return maxi(0, u.data.draw_count + int(u.status_sum(&"draw_change")))


## 차례를 끝낸다: END_PHASE → 손패를 전부 버린다(장마다 CARD_DISCARDED) → TURN_END.
func end_turn(u: BattleUnit) -> void:
	events.emit(BattleEvent.make(BattleTypes.Event.END_PHASE, u))
	var hand := u.hand.duplicate()
	u.hand.clear()
	for c in hand:
		u.discard.append(c)
		events.emit(BattleEvent.make(BattleTypes.Event.CARD_DISCARDED, u, null, 0, null, c))
	events.emit(BattleEvent.make(BattleTypes.Event.TURN_END, u))


## 이긴 편 (BattleTypes.Side). 아직 양쪽 다 살아 있으면 −1.
## 양쪽이 동시에 전멸하면 패배 (적의 승리, 사용자 결정 2026-11-10).
func winner() -> int:
	if living(BattleTypes.Side.ALLY).is_empty():
		return BattleTypes.Side.ENEMY
	if living(BattleTypes.Side.ENEMY).is_empty():
		return BattleTypes.Side.ALLY
	return -1


## 살아 있는 모든 유닛 (전투 참여 순서)
func living_all() -> Array[BattleUnit]:
	var out: Array[BattleUnit] = []
	for u in units:
		if u.alive:
			out.append(u)
	return out


# --- 덱 ---
# 덱 규칙은 battle_deck.gd 에 있다. 여기는 다른 코드(효과, 적 행동)가 Battle 하나만 보고 쓸 수 있게 이어 주는 창구.

## 키워드 id → 키워드 데이터 (keyword_dir 안에서 id 로 찾음). 없으면 null. 한 번 읽으면 keyword_cache 에 둔다.
## 카드 사용(소멸 등)과 덱 섞기(개전)가 같이 쓴다.
func keyword(id: String) -> KeywordData:
	if not keyword_cache.has(id):
		keyword_cache[id] = KeywordData.find(keyword_dir, id)
	return keyword_cache[id]


## u 가 카드를 n 장 뽑는다. reshuffle = 덱이 비면 버린 더미를 섞어 채울지
## (드로우 페이즈 true, 행동 중 드로우 false). 자세한 규칙은 BattleDeck.draw.
func draw(u: BattleUnit, n: int, reshuffle: bool = true) -> void:
	deck_rules.draw(u, n, reshuffle)


## u 의 장비들이 붙여 주는 상태 데이터 목록
func _equipment_statuses(u: BattleUnit) -> Array[StatusData]:
	var out: Array[StatusData] = []
	for equip in u.data.equipment:
		if equip:
			for status in equip.statuses:
				if status:
					out.append(status)
	return out


## u 에게 "방어도 유지" 상태가 있는지
func _keeps_block(u: BattleUnit) -> bool:
	for inst in u.statuses:
		if inst.data.keeps_block:
			return true
	return false


# --- 격자 ---

## 그 편 격자의 열 수
func cols_of(side: int) -> int:
	return grid_cols[side]


## 칸이 그 편 격자 안인지 (열 0 ~ 열 수-1, 행 0 ~ 행 수-1)
func in_grid(side: int, cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < cols_of(side) and cell.y >= 0 and cell.y < grid_rows


## 그 편의 그 칸에 있는 살아 있는 유닛. 없으면 null.
func unit_at(side: int, cell: Vector2i) -> BattleUnit:
	for u in units:
		if u.alive and u.side == side and u.cell == cell:
			return u
	return null


## 그 편의 살아 있는 유닛들 (전투 참여 순서대로)
func living(side: int) -> Array[BattleUnit]:
	var out: Array[BattleUnit] = []
	for u in units:
		if u.alive and u.side == side:
			out.append(u)
	return out


## u 와 같은 편의 살아 있는 유닛들 (u 자신 포함)
func allies_of(u: BattleUnit) -> Array[BattleUnit]:
	return living(u.side)


## u 의 상대 편 살아 있는 유닛들
func enemies_of(u: BattleUnit) -> Array[BattleUnit]:
	return living(_other_side(u.side))


## 근접 공격 대상: u 와 같은 행에서 상대 격자의 맨 앞 열부터 찾아 처음 만나는 적.
## 그 행에 적이 없으면 null (= 근접 카드를 쓸 수 없음). (노션 구현 확정)
## 도발: 상대 편에 도발한 유닛이 있으면 행과 상관없이 그 유닛을 친다.
func melee_target(u: BattleUnit) -> BattleUnit:
	return melee_target_from(u, u.cell.y)


## u 가 row 행에 서 있다고 칠 때의 근접 대상 (도발 우선, 없으면 그 행 맨 앞 적, 없으면 null).
## 덮치기 카드의 "이 칸에 서면 누구를 치나" 미리보기에 쓴다 (홍연 4단계 2026-12-08).
func melee_target_from(u: BattleUnit, row: int) -> BattleUnit:
	var enemy_side := _other_side(u.side)
	var forced := taunters(enemy_side)
	if not forced.is_empty():
		return forced[0]
	for col in range(cols_of(enemy_side) - 1, -1, -1):
		var hit := unit_at(enemy_side, Vector2i(col, row))
		if hit:
			return hit
	return null


## 그 편에서 도발 중인 살아 있는 유닛들 (전투 참여 순서). 상대 편의 공격은 이 유닛들만 노릴 수 있다.
func taunters(side: int) -> Array[BattleUnit]:
	var out: Array[BattleUnit] = []
	for u in living(side):
		for inst in u.statuses:
			if inst.data.taunts:
				out.append(u)
				break
	return out


## 그 편에서 원거리 공격의 대상으로 고를 수 있는 유닛들 (플레이어 지정·적 AI 공통).
## 1. 도발한 유닛이 있으면 그 유닛들 (은신 무시 — 도발이 먼저)
## 2. 아니면 은신하지 않은 살아 있는 유닛들
## 3. 그 편이 모두 은신이면 살아 있는 전원 (노션: 모두 은신이면 평소처럼 대상이 됨)
func ranged_candidates(side: int) -> Array[BattleUnit]:
	var forced := taunters(side)
	if not forced.is_empty():
		return forced
	var out: Array[BattleUnit] = []
	for u in living(side):
		if not u.is_stealthed():
			out.append(u)
	return out if not out.is_empty() else living(side)


## 광역 대상: 기준 유닛(origin)의 칸에 오프셋들을 더한 칸의 유닛들.
## 기준 유닛이 있는 편의 격자 안에서만 찾고, 격자 밖·빈 칸은 무시한다. 범위가 비어 있으면 단일 대상.
## 오프셋은 화면 기준이라, 화면에서 좌우가 뒤집혀 그려지는 적 격자에서는 x 를 뒤집어 더한다.
func area_targets(origin: BattleUnit, area: Array[Vector2i]) -> Array[BattleUnit]:
	if area.is_empty():
		return [origin]
	var flip := origin.side == BattleTypes.Side.ENEMY
	var out: Array[BattleUnit] = []
	for offset in area:
		var cell := origin.cell + (Vector2i(-offset.x, offset.y) if flip else offset)
		if not in_grid(origin.side, cell):
			continue
		var u := unit_at(origin.side, cell)
		if u and not out.has(u):
			out.append(u)
	return out


# --- 적 ---
# 적 행동 규칙은 enemy_ai.gd 에 있다.

## 적 u 의 차례를 처음부터 끝까지 진행한다 (드로우한 카드를 쓸 수 있으면 쓰고, 아니면 넘김).
func run_enemy_turn(u: BattleUnit) -> void:
	enemy_ai.run_turn(u)


## 적 u 의 예고 intent 가 지금 이 순간 노리는 기준 유닛 (대상은 실시간 — 사용자 결정 2026-12-08).
## 근접: 지금 근접 규칙상 대상 (같은 행 맨 앞, 도발 우선). 원거리: 기억한 대상 (고를 수 없으면 null).
## 아군·자신: u. 대상이 없으면 null. 화면(호버)과 적 차례가 같이 쓴다.
## 아무것도 바꾸지 않는다 — 원거리 대상 다시 고르기는 상태·사망 뒤 _refresh_intent_targets 가 한다
## (화면이 볼 때 고르면 마우스를 올렸는지에 따라 전투 난수가 달라지므로, 최종 리뷰 2026-12-08).
func intent_origin(u: BattleUnit, intent: EnemyIntent) -> BattleUnit:
	if intent and intent.is_tile_strike():
		for tile in intent.locked_tiles:
			var occupant := unit_at(BattleTypes.Side.ALLY, tile)
			if occupant:
				return occupant
		return null
	if intent == null or intent.card == null:
		return null
	match intent.card.attack_type:
		"melee":
			return melee_target(u)
		"ranged":
			return intent.target if _ranged_target_valid(intent.target) else null
	return u


## 원거리 예고 하나의 대상이 지금 고를 수 없으면(죽음·은신·도발 등) 다시 고른다 (어그로 가중 랜덤, 전투 난수).
## 유효하면 그대로 둬서, 같은 대상이 유지된다. 적 차례 시작에도 부른다 (EnemyAI.run_turn).
func refresh_intent_target(u: BattleUnit, intent: EnemyIntent) -> void:
	if intent and intent.is_tile_strike():
		return
	if intent and intent.card and intent.card.attack_type == "ranged" and not _ranged_target_valid(intent.target):
		intent.target = enemy_ai.pick_ranged_target(u)


## 살아 있는 적들의 모든 원거리 예고 대상을 확인한다 (상태가 바뀐 뒤·유닛이 죽은 뒤).
func _refresh_intent_targets() -> void:
	for u in living(BattleTypes.Side.ENEMY):
		for intent in u.intents:
			refresh_intent_target(u, intent)


## 원거리 대상 t 를 지금 고를 수 있는지 (살아 있고, 도발·은신 규칙상 후보)
func _ranged_target_valid(t: BattleUnit) -> bool:
	return t != null and t.alive and ranged_candidates(t.side).has(t)


## 적 u 의 예고 intent 가 지금 맞힐 유닛들 (기준 유닛 + 광역 범위). 기준 유닛이 없으면 빈 배열.
func intent_targets(u: BattleUnit, intent: EnemyIntent) -> Array[BattleUnit]:
	if intent and intent.is_tile_strike():
		var targets: Array[BattleUnit] = []
		for tile in intent.locked_tiles:
			var occupant := unit_at(BattleTypes.Side.ALLY, tile)
			if occupant and not targets.has(occupant):
				targets.append(occupant)
		return targets
	var origin := intent_origin(u, intent)
	if origin == null:
		return []
	return area_targets(origin, intent.card.area)


## u 의 남은 행동 예고를 모두 버린다: 예고 카드는 버린 더미로, intents 는 비운다 (죽음·새 라운드).
func discard_intents(u: BattleUnit) -> void:
	for intent in u.intents:
		u.discard.append(intent.card)
	u.intents.clear()


# --- 이동 ---
# 이동 규칙은 battle_movement.gd 에 있다. 여기는 다른 코드가 Battle 하나만 보고 쓸 수 있게 이어 주는 창구.

## u 를 to 칸으로 옮긴다 (이동속도 안에서, 상하좌우, 다른 유닛 칸 통과 불가). 옮겼으면 true.
func move_unit(u: BattleUnit, to: Vector2i) -> bool:
	var origin := u.cell
	if not movement.move(u, to):
		return false
	if dodge_rewards and u.side == BattleTypes.Side.ALLY:
		BelfryRules.on_move(self,u,origin)
	return true


## u 가 to 까지 가는 가장 짧은 길의 칸 수. 갈 수 없으면 −1.
func path_length(u: BattleUnit, to: Vector2i) -> int:
	return movement.path_length(u, to)


## 덮치기로 u 가 갈 수 있는 칸들 (지금 칸 포함, max_steps 이내, 이동력 안 봄).
func dash_cells(u: BattleUnit, max_steps: int) -> Array[Vector2i]:
	return movement.dash_cells(u, max_steps)


## 덮치기 이동. 옮긴 칸 수(제자리 0), 갈 수 없으면 −1.
func dash(u: BattleUnit, to: Vector2i, max_steps: int) -> int:
	return movement.dash(u, to, max_steps)


## 카드 효과로 u 를 to 칸으로 옮긴다 (이동력 안 씀, 도착 칸이 비어 있어야 함). 옮겼으면 true.
func force_move(u: BattleUnit, to: Vector2i) -> bool:
	return movement.force_move(u, to)


## 카드 효과로 u 를 to 칸으로 옮길 수 있는지 (바꾸지 않고 확인만)
func can_force_move(u: BattleUnit, to: Vector2i) -> bool:
	return movement.can_force_move(u, to)


# --- 카드 ---
# 카드 사용 규칙은 battle_card_play.gd 에 있다. 여기는 다른 코드(화면, 적 행동, 키워드 규칙)가
# Battle 하나만 보고 쓸 수 있게 이어 주는 창구.

## u 가 손패의 card 를 볼 때·쓸 때 실제로 적용되는 카드 (카드 대체 반영, 손패에서만).
func effective_card(u: BattleUnit, card: CardData) -> CardData:
	return card_play.effective_card(u, card)


## u 가 card 를 쓸 수 있는지. "" 면 가능, 아니면 이유 ("dead" / "not_in_hand" / "sp" /
## "melee_target" / "origin" / "cost" / "condition" / "dash_cell"). origin: 원거리·아군 카드의 기준 유닛.
## dash_to: 덮치기 카드의 도착 칸 (BattleTypes.NO_CELL 이면 칸 검사 없이 "쓸 수 있는 카드인지"만).
func can_play(u: BattleUnit, card: CardData, origin: BattleUnit = null, dash_to := BattleTypes.NO_CELL) -> String:
	return card_play.can_play(u, card, origin, dash_to)


## u 가 card 를 쓴다. 쓸 수 없으면 아무것도 바꾸지 않고 false. 덮치기 카드는 dash_to 가 있어야 한다.
func play_card(u: BattleUnit, card: CardData, origin: BattleUnit = null, dash_to := BattleTypes.NO_CELL) -> bool:
	return card_play.play_card(u, card, origin, dash_to)


## u 가 지금 궁극기를 쓸 수 있는지 (전투에 한 번, 사용 조건). 누구 차례인지는 BattleSession 이 본다.
func can_use_ultimate(u: BattleUnit) -> bool:
	return card_play.can_use_ultimate(u)


## u 가 궁극기를 쓴다. 쓸 수 없으면 아무것도 바꾸지 않고 false.
func use_ultimate(u: BattleUnit) -> bool:
	return card_play.use_ultimate(u)


## u 의 card 를 제외 더미로 보낸다 (이번 전투에서 다시 돌아오지 않음). 키워드 규칙이 부른다.
func exile_card(u: BattleUnit, card: CardData) -> void:
	card_play.exile_card(u, card)


# --- 피해·회복·방어도 ---

## actor 가 target 에게 amount 만큼 피해를 준다. (설계 문서 3.5~3.6, 기획 결정)
## actor 는 null 일 수 있다: 상태로 생긴 피해(출혈 등)는 아무도 "준" 것이 아니다 → 스태미너 회복 없음.
## source 는 이벤트에 담길 출처, applier 는 상태로 생긴 피해일 때 그 상태를 건 유닛(이벤트에 기록만).
## crit 은 치명타였는지 — 이벤트에 표시만 한다 (화면 강조용, 수치는 부르는 쪽이 이미 반영).
## bonus 는 피해 배율 뒤·방어도 앞에 더하는 최종 피해 추가량 (피 터뜨리기, 홍연 1단계 2026-12-04).
## 순서: 대신 맞기 → 피해 배율 → +bonus → 방어도 → HP / 대상 스태미너 감소 / 준 쪽 스태미너 회복 / 이벤트 / 사망 / 흡혈
## 반환: 방어도 계산 전 최종 피해량 (이벤트·흡혈에 쓰는 값). 피해가 들어가지 않았으면 0.
func apply_damage(actor: BattleUnit, target: BattleUnit, amount: int, source = null, applier: BattleUnit = null, crit := false, bonus := 0) -> int:
	if amount <= 0 or target == null or not target.alive:
		return 0

	# 피해 계산 단계 ⑥~⑨ (①~⑤ 는 DamageEffect, 이름·순서는 DamageCalc)
	# ⑥ 대신 맞기: 상대의 공격이면 상태를 건 유닛이 대신 받는다. 이후 처리는 전부 대신 맞는 유닛 기준.
	# ⑦ 피해 % · ⑧ 최종 피해 추가까지 damage_result 가 계산한다 (카드에 보이는 숫자와 같은 함수).
	var guard := _guard_of(actor, target)
	amount = damage_result(actor, target, amount, bonus)
	if guard:
		target = guard.applier

	# ⑨ 방어도가 먼저 막고, 남은 만큼 HP 가 깎인다.
	var blocked := DamageCalc.blocked(amount, target.block)
	target.block -= blocked
	var undying := _undying_for(target, amount - blocked)
	var hp_before := target.hp
	target.hp -= amount - blocked if undying == null else target.hp - 1
	var hp_damage := hp_before - target.hp
	if undying:
		_death_prevented(target, undying)

	# 2. 대상 스태미너는 막힌 양까지 포함한 전체 피해만큼 깎인다.
	#    0 보다 컸다가 0 이 되는 순간에만 "스태미너 0" 처리를 한다 (이미 0 이면 다시 안 함).
	var stamina_before := target.stamina
	target.stamina = maxi(0, target.stamina - amount)
	if stamina_before > 0 and target.stamina == 0:
		events.emit(BattleEvent.make(BattleTypes.Event.STAMINA_BROKEN, actor, target, 0, source))
		if stamina_break_status:
			apply_status(target, stamina_break_status, 1, actor)

	# 3. 피해를 준 쪽은 준 피해의 절반(내림)만큼 스태미너를 회복한다. 최대치를 넘지 않는다.
	if actor != null and actor.alive:
		var max_stamina := actor.get_stat(BattleTypes.Stat.STAMINA)
		actor.stamina = mini(max_stamina, actor.stamina + amount / 2)

	# 3-1. 전투 기록 (이벤트 앞 — 이벤트를 받는 쪽도 이 피해를 본다. 무리 사냥 등)
	history.record_damage(actor, target, source, amount)

	# 4. 이벤트: 준 쪽 기준(DEALT) → 받은 쪽 기준(TAKEN) 순서.
	#    crit 은 화면 강조용 표시만 싣는다 (수치는 이미 amount 에 반영됨)
	var dealt := BattleEvent.make(BattleTypes.Event.DAMAGE_DEALT, actor, target, amount, source, null, applier)
	dealt.crit = crit
	dealt.hp_damage = hp_damage
	dealt.blocked = blocked
	events.emit(dealt)
	var taken := BattleEvent.make(BattleTypes.Event.DAMAGE_TAKEN, actor, target, amount, source, null, applier)
	taken.crit = crit
	taken.hp_damage = hp_damage
	taken.blocked = blocked
	events.emit(taken)

	# 5. 사망 (죽인 유닛 = 행위자. 상태 피해면 없음)
	if target.alive and target.hp <= 0:
		target.hp = 0
		_on_unit_died(target, actor)

	# 6. 흡혈 (광폭 등): 행위자가 살아 있으면 준 피해의 lifesteal % 만큼 회복 (내림, 0 이면 없음).
	#    상태로 생긴 피해는 행위자가 없으므로 흡혈 없음.
	if actor != null and actor.alive:
		var steal := floori(amount * actor.status_sum(&"lifesteal_percent") / 100.0)
		if steal > 0:
			var lifesteal_inst := _first_with_value(actor, &"lifesteal_percent")
			heal(actor, steal, lifesteal_inst.data if lifesteal_inst else null)
	return amount


## HP 가 loss 만큼 줄면 0 이 될 때 버티게 해 줄 불굴 상태 (prevents_death). 0 이 안 되거나 불굴이 없으면 null.
## 쓰는 쪽이 HP 를 1 로 두고 수치를 1 줄인다.
func _undying_for(target: BattleUnit, loss: int) -> StatusInstance:
	if loss <= 0 or target.hp - loss > 0:
		return null
	return target.first_status_with(&"prevents_death")


## 불굴이 버텨 줬을 때: DEATH_PREVENTED 를 먼저 내고(그 상태가 아직 붙어 있을 때 — 죽지 않는 심장이 반응하도록) 수치 −1.
func _death_prevented(target: BattleUnit, undying: StatusInstance) -> void:
	events.emit(BattleEvent.make(BattleTypes.Event.DEATH_PREVENTED, null, target, 0, undying.data))
	change_stacks(target, undying.data.id, -1)


## 피해 계산 단계 ⑥~⑧: 방어도에 막히기 전 최종 피해량. 실제 피해(apply_damage)와 카드에 보이는 숫자가 같이 쓴다.
## ⑥ 대신 맞기: 상태를 건 유닛이 줄여서 대신 받는다 (이후 받는 % 는 그 유닛 기준)
## ⑦ 피해 % (버프 상태 설계 2026-12-02): 주는 쪽(약화·광폭) 합과 받는 쪽(보호·취약) 합을 각각 곱한다
## ⑧ 최종 피해 추가 bonus (피 터뜨리기)
## target 이 null 이면(카드 대상이 아직 안 정해짐) 주는 쪽 % 만 적용한다. 아무것도 바꾸지 않는다.
func damage_result(actor: BattleUnit, target: BattleUnit, amount: int, bonus := 0) -> int:
	var guard := _guard_of(actor, target) if target else null
	if guard:
		amount = DamageCalc.guard(amount, guard.data.guard_reduction)
		target = guard.applier
	return DamageCalc.final_bonus(damage_after_modifiers(actor, target, amount), bonus)


## actor 가 target 을 치면 실제로 맞는 유닛 (대신 맞아 주는 유닛이 있으면 그 유닛)
func damage_receiver(actor: BattleUnit, target: BattleUnit) -> BattleUnit:
	var guard := _guard_of(actor, target)
	return guard.applier if guard else target


## target 이 방어도 amount 를 얻을 때 실제로 얻는 양 (얻는 방어도 %). 카드 숫자도 같이 쓴다. null 이면 그대로
func block_result(target: BattleUnit, amount: int) -> int:
	return _scaled(amount, target.status_sum(&"block_gained_percent")) if target and amount > 0 else amount


## target 이 amount 를 회복할 때의 양 (받는 회복 %, 최대 HP 에서 멈추기 전). 카드 숫자도 같이 쓴다. null 이면 그대로
func heal_result(target: BattleUnit, amount: int) -> int:
	return _scaled(amount, target.status_sum(&"heal_received_percent")) if target and amount > 0 else amount


## 피해 계산 단계 ⑦ (DamageCalc.PERCENT): 주는·받는 피해 % 를 모아 적용한 피해량.
## amount × (1 + 행위자 주는 피해 % 합/100) × (1 + 대상 받는 피해 % 합/100), 내림, 최소 1.
## 행위자가 없으면 주는 쪽 배율은 1 (상태로 생긴 피해는 아무도 준 것이 아님). 대상이 없으면 받는 쪽 배율은 1.
func damage_after_modifiers(actor: BattleUnit, target: BattleUnit, amount: int) -> int:
	var dealt := actor.status_sum(&"damage_dealt_percent") if actor != null else 0.0
	# 대상 상태별 주는 피해 % (충혈 — 출혈 걸린 적에게 +20%)
	# 수치당 주는 피해 % (상처가 힘 — 수치 × 값, 홍연 3단계 2026-12-05)
	if actor != null:
		for inst in actor.statuses:
			if not actor.rules_active(inst):
				continue
			var id: String = inst.data.bonus_vs_status_id
			if id != "" and target != null and target.get_status(id) != null:
				dealt += inst.data.bonus_vs_status_percent
			dealt += inst.stacks * inst.data.damage_dealt_percent_per_stack
	var taken := target.status_sum(&"damage_taken_percent") if target != null else 0.0
	# 공격받는 피해 % (사냥감) — 행위자가 있는 피해에만
	if actor != null and target != null:
		taken += target.status_sum(&"damage_taken_percent_attacks")
	return DamageCalc.percent(amount, dealt, taken)


## 숫자 칸 field 가 0 이 아닌 u 의 첫 상태 (이벤트 출처용). 없으면 null.
func _first_with_value(u: BattleUnit, field: StringName) -> StatusInstance:
	for inst in u.statuses:
		if float(inst.data.get(field)) != 0.0:
			return inst
	return null


## target 의 HP 를 amount 만큼 회복한다. 최대 HP 를 넘지 않는다.
## HEALED 이벤트의 amount 는 실제로 회복한 양이다.
## 받는 회복 % (치유 감소 등)를 적용한다: 양 × (1 + 합/100), 내림, 최소 1.
func heal(target: BattleUnit, amount: int, source = null) -> void:
	# HP 0 인 유닛은 회복하지 않는다 (사망 처리 직전의 유닛이 되살아나지 않게, 코드 리뷰 2026-12-02)
	if amount <= 0 or target == null or not target.alive or target.hp <= 0:
		return
	amount = heal_result(target, amount)
	var max_hp := target.get_stat(BattleTypes.Stat.HP)
	var gained := mini(amount, max_hp - target.hp)
	target.hp += gained
	events.emit(BattleEvent.make(BattleTypes.Event.HEALED, null, target, gained, source))


## target 의 HP 를 amount 만큼 깎는다. **피해가 아니다** (2026-11-17 사용자 결정, 음수 아이템용):
## 방어도를 무시하고, DAMAGE_DEALT/DAMAGE_TAKEN 을 내지 않으며(피격 트리거 없음), 스태미너·치명도 없다. 아무도 준 것이 아님.
## HP 는 0 밑으로 내려가지 않고, HP_LOST 의 amount 는 실제로 줄어든 양이다. 0 이 되면 쓰러진다.
func lose_hp(target: BattleUnit, amount: int, source = null) -> void:
	if amount <= 0 or target == null or not target.alive:
		return
	var lost := mini(amount, target.hp)
	# 불굴: 피해가 아닌 HP 감소로 0 이 되어도 1 로 버틴다 (사용자 결정 2026-12-02)
	var undying := _undying_for(target, lost)
	if undying:
		lost = target.hp - 1
	target.hp -= lost
	if undying:
		_death_prevented(target, undying)
	events.emit(BattleEvent.make(BattleTypes.Event.HP_LOST, null, target, lost, source))
	if target.alive and target.hp <= 0:
		_on_unit_died(target)


## target 이 방어도(쉴드)를 amount 만큼 얻는다. 방어도는 라운드 시작 시 초기화된다.
## 얻는 방어도 % (균열 등)를 적용한다: 양 × (1 + 합/100), 내림, 최소 1.
func add_block(target: BattleUnit, amount: int, source = null) -> void:
	if amount <= 0 or target == null or not target.alive:
		return
	amount = block_result(target, amount)
	target.block += amount
	events.emit(BattleEvent.make(BattleTypes.Event.BLOCK_GAINED, null, target, amount, source))


## target 의 방어도(쉴드)를 모두 없애고, 없앤 양을 돌려준다. 있었으면 BLOCK_RESET 발행.
func clear_block(target: BattleUnit, source = null) -> int:
	var removed := target.block
	if removed > 0:
		target.block = 0
		events.emit(BattleEvent.make(BattleTypes.Event.BLOCK_RESET, null, target, removed, source))
	return removed


## target 이 받을 공격을 대신 맞아 줄 상태. 없으면 null.
## 상대가 준 피해만 해당한다 (상태로 생긴 피해는 actor 가 없다 — 사용자 결정 2026-11-09).
## 건 유닛이 죽었거나 자기 자신이면 효과가 없다. 대신 맞는 유닛에게 다시 넘기지는 않는다.
func _guard_of(actor: BattleUnit, target: BattleUnit) -> StatusInstance:
	if actor == null or actor.side == target.side:
		return null
	for inst in target.statuses:
		if inst.data.guarded_by_applier and inst.applier and inst.applier.alive and inst.applier != target:
			return inst
	return null


## amount × (1 + percent/100), 내림, 최소 1. percent 가 0 이면 그대로. (회복·방어도 배율)
func _scaled(amount: int, percent: float) -> int:
	if percent == 0.0:
		return amount
	return maxi(1, floori(amount * (1.0 + percent / 100.0)))


# --- 아이템 ---

## item 을 target 에게 쓸 수 있는지: 대상이 살아 있고 아이템의 사용 대상 편(아군/적/둘 다)에 맞으며,
## 범위 안에 효과를 받을 유닛이 하나라도 있을 때 (없으면 아이템만 사라지므로 막는다).
## (언제 쓸 수 있는지 — 아군 차례의 카드 사용 페이즈 — 는 BattleSession 이 본다)
func can_use_item(item: ConsumableData, target: BattleUnit) -> bool:
	if item == null or target == null or not target.alive or not item.allows_side(target.side):
		return false
	return not item_affected(item, target).is_empty()


## item 을 picked 에게 쓰면 효과를 받는 유닛들: 범위(area) 안의 살아 있는 유닛.
## 카드 광역과 같은 규칙 — 고른 유닛과 같은 편 격자에서만, 범위가 비면 고른 유닛 한 명.
func item_affected(item: ConsumableData, picked: BattleUnit) -> Array[BattleUnit]:
	var out: Array[BattleUnit] = []
	for u in area_targets(picked, item.area):
		if u.alive:
			out.append(u)
	return out


## 소비 아이템 item 을 target(고른 유닛)에게 쓴다. 못 쓰면 아무것도 바꾸지 않고 false.
## (가방에서 빼는 것은 BattleSession.use_item 이 한다. 비용 없음 — SP·행동을 쓰지 않는다)
## 아이템으로 생긴 효과는 아무도 "준" 것이 아니다 (상태로 생긴 효과와 같은 취급: 행위자 없음).
## 순서: 범위 안 유닛마다 [효과 줄을 위에서부터 → Godot 담당 특수 효과(effects)] → ITEM_USED 한 번
func use_item(item: ConsumableData, target: BattleUnit) -> bool:
	if not can_use_item(item, target):
		return false
	for u in item_affected(item, target):
		# 1. 효과 줄: 고정값 또는 대상 최대치의 % (내림). 양수 = 회복, 음수 = 깎음, 0 = 아무 일 없음
		for line in item.lines:
			if line == null or not u.alive:
				continue
			match line.type:
				ConsumableLine.Type.HEAL_HP:
					var v := line.amount_for(u.get_stat(BattleTypes.Stat.HP))
					if v > 0:
						heal(u, v, item)
					elif v < 0:
						# 피해가 아니라 HP 만 깎는다 (2026-11-17 사용자 결정)
						lose_hp(u, -v, item)
				ConsumableLine.Type.HEAL_SP:
					# SP 는 최대 SP 를 넘어도 된다 (2026-11-17 사용자 결정).
					# 넘친 SP 는 그 유닛의 다음 차례 시작(begin_turn)에 최대 SP 로 돌아간다. 깎을 때는 0 에서 멈춘다.
					u.sp = maxi(0, u.sp + line.amount_for(u.get_stat(BattleTypes.Stat.SP)))
		# 2. 특수 효과: 주인·대상 = 효과를 받은 그 유닛
		if not item.effects.is_empty() and u.alive:
			var ctx := EffectContext.new()
			ctx.battle = self
			ctx.actor = null
			ctx.owner = u
			ctx.source = item
			ctx.targets.append(u)
			for effect in item.effects:
				if effect:
					effect.apply(ctx)
	# 3. 전투 기록·화면 갱신용 이벤트 (target = 고른 유닛)
	events.emit(BattleEvent.make(BattleTypes.Event.ITEM_USED, null, target, 0, item))
	return true


# --- 상태 ---
# 상태를 붙이고 떼는 것은 항상 이 함수들을 통한다.
# (이벤트 발행, 트리거 구독·해제, 행동 순서 갱신을 한곳에서 처리하기 위해)

## target 에 상태를 붙인다. 이미 있으면 수치를 합치고 건 유닛을 갱신한다. STATUS_APPLIED 발행.
## 새로 붙은 상태면 그 상태의 트리거들을 이벤트에 구독한다 (합칠 때는 다시 구독하지 않는다).
## 면역(blocks_debuffs): 디버프면 걸지 않고 면역 수치 −1, null 반환, STATUS_APPLIED 없음 (이미 걸린 디버프의 수치 추가도 막음).
func apply_status(target: BattleUnit, status: StatusData, stacks: int, applier: BattleUnit) -> StatusInstance:
	if debuff_blocked(target, status):
		return null
	var is_new := target.get_status(status.id) == null
	var inst := target.add_status(status, stacks, applier)
	if is_new:
		_subscribe_triggers(inst)
	events.emit(BattleEvent.make(BattleTypes.Event.STATUS_APPLIED, applier, target, stacks, status))
	_refresh_speeds()
	_refresh_intent_targets()
	return inst


## 디버프를 면역이 막는지 확인하고, 막으면 면역 수치를 1 쓴다 (CLAUDE.md: 면역은 디버프 수치 추가도 막음).
## 디버프가 아니거나 면역이 없으면 false. 예) apply_status, 수치 2배(ModifyStacksEffect.double)
func debuff_blocked(target: BattleUnit, status: StatusData) -> bool:
	if status.tag != BattleTypes.StatusTag.DEBUFF:
		return false
	var immune := target.first_status_with(&"blocks_debuffs")
	if immune == null:
		return false
	change_stacks(target, immune.data.id, -1)
	return true


## target 의 상태 수치를 delta 만큼 바꾼다. 그 결과 사라지면 STATUS_REMOVED 발행.
func change_stacks(target: BattleUnit, id: String, delta: int) -> void:
	var inst := target.get_status(id)
	if inst == null:
		return
	if target.change_stacks(id, delta):
		_on_status_removed(target, inst)
	_refresh_speeds()
	_refresh_intent_targets()


## target 의 상태를 뗀다. 있었으면 STATUS_REMOVED 발행.
func remove_status(target: BattleUnit, id: String) -> void:
	var inst := target.remove_status(id)
	if inst:
		_on_status_removed(target, inst)


## 상태가 사라진 뒤 공통 처리: 트리거 구독을 전부 해제하고 STATUS_REMOVED 발행.
func _on_status_removed(target: BattleUnit, inst: StatusInstance) -> void:
	for id in inst.subscription_ids:
		events.unsubscribe(id)
	inst.subscription_ids.clear()
	events.emit(BattleEvent.make(BattleTypes.Event.STATUS_REMOVED, null, target, 0, inst.data))
	_refresh_speeds()
	_refresh_intent_targets()


## 상태의 트리거마다 그 이벤트에 구독한다. 구독 id 는 상태 인스턴스에 기록해 두고, 제거될 때 해제한다.
## 같은 이벤트의 구독자는 구독한 순서(= 대체로 상태를 얻은 순서)대로 실행된다. (기획 결정)
func _subscribe_triggers(inst: StatusInstance) -> void:
	for trigger in inst.data.triggers:
		if trigger == null:
			continue
		var id := events.subscribe(trigger.event, _on_trigger.bind(inst, trigger))
		inst.subscription_ids.append(id)


## 트리거가 구독한 이벤트가 왔을 때. (설계 문서 4.5)
## 1. 이미 사라진 상태이거나 주인이 죽었으면 무시 (죽은 캐릭터의 패시브·장비는 멈춘다)
## 2. 필터: ANY / OWNER_IS_ACTOR(주인이 이벤트를 일으킴) / OWNER_IS_TARGET(주인이 이벤트를 받음)
##          / OWNER_IS_APPLIER(이벤트를 일으킨 상태를 주인이 걸었음)
##          / TARGET_IS_ENEMY_OF_OWNER(이벤트 대상이 주인의 적 — 예: 핏방울은 적이 받은 출혈 피해 전부)
##          / APPLIER_IS_ACTOR(상태를 건 유닛이 이벤트를 일으킴 — 예: 대신 맞기는 건 유닛의 다음 차례에 끝남)
## 3. 출처 필터: source_status_id 가 있으면 이벤트 출처가 그 상태일 때만 (예: 핏방울은 출혈 피해에만)
##    source_attack_type 이 있으면 출처가 그 공격 종류의 카드일 때만 (예: 반격은 근접 카드에만)
## 4. 실행 정보: 행위자 = 없음, 주인 = 상태를 가진 유닛, 건 유닛 = 기억만, 출처 = 상태 데이터
##    상태로 생긴 효과는 아무도 "준" 것이 아니다 (사용자 결정): 출혈 피해로는 누구도 스태미너를 회복하지
##    않고 치명도 없다. 수치 계산은 주인의 스탯으로 한다.
func _on_trigger(e: BattleEvent, inst: StatusInstance, trigger: StatusTrigger) -> void:
	# HP 0 은 사망 처리 직전(피해 이벤트 도중)이라도 죽은 것으로 본다 — 치명타를 맞은 유닛이 반격·흡혈로
	# 되살아나지 않게 (코드 리뷰 2026-12-02)
	if not inst.active or inst.owner == null or not inst.owner.alive or inst.owner.hp <= 0:
		return
	match trigger.filter:
		BattleTypes.Filter.OWNER_IS_ACTOR:
			if e.actor != inst.owner:
				return
		BattleTypes.Filter.OWNER_IS_TARGET:
			if e.target != inst.owner:
				return
		BattleTypes.Filter.OWNER_IS_APPLIER:
			if e.applier != inst.owner:
				return
		BattleTypes.Filter.TARGET_IS_ENEMY_OF_OWNER:
			if not (e.target is BattleUnit and e.target.side != inst.owner.side):
				return
		BattleTypes.Filter.APPLIER_IS_ACTOR:
			if e.actor == null or e.actor != inst.applier:
				return
		BattleTypes.Filter.ACTOR_IS_OTHER_ALLY:
			if not (e.actor is BattleUnit and e.actor != inst.owner and e.actor.side == inst.owner.side):
				return
	if trigger.source_status_id != "":
		if not (e.source is StatusData and e.source.id == trigger.source_status_id):
			return
	# 공격 종류 필터: 출처가 그 공격 종류의 카드일 때만 (예: 반격은 근접 카드 피해에만)
	if trigger.source_attack_type != "":
		if not (e.source is CardData and e.source.attack_type == trigger.source_attack_type):
			return
	# 분류 필터: 출처가 그 분류의 카드일 때만 (예: 송곳니는 공격 카드에만)
	if trigger.source_category != "":
		if not (e.source is CardData and e.source.category == trigger.source_category):
			return
	# HP 피해만: 방어도에 다 막힌 피해에는 반응하지 않는다 (혈안 코인, 홍연 2단계 2026-12-05)
	if trigger.only_hp_damage and e.hp_damage <= 0:
		return
	# 카드만: 출처가 카드인 이벤트에만 (반격·상태 피해 제외)
	if trigger.only_card_source and not (e.source is CardData):
		return
	# 행위자 있는 이벤트만: 상태 피해·아이템 제외 (표식: 출혈, 홍연 4단계 2026-12-08)
	if trigger.only_with_actor and e.actor == null:
		return
	# 라운드당 발동 횟수 제한 — 실제로 실행할 때만 센다
	if inst.data.max_triggers_per_round > 0 and not trigger.exempt_from_round_limit:
		if inst.triggers_this_round >= inst.data.max_triggers_per_round:
			return
		inst.triggers_this_round += 1
	var ctx := EffectContext.new()
	ctx.battle = self
	ctx.actor = null
	ctx.applier = inst.applier
	ctx.owner = inst.owner
	ctx.source = inst.data
	ctx.event = e
	if e.target is BattleUnit:
		ctx.targets.append(e.target)
	for effect in trigger.effects:
		if effect:
			effect.apply(ctx)


## 상태 변화로 속도가 바뀌었으면 남은 행동 순서를 즉시 다시 정렬하고 TURN_ORDER_CHANGED 발행.
func _refresh_speeds() -> void:
	if turn_order.refresh():
		events.emit(BattleEvent.make(BattleTypes.Event.TURN_ORDER_CHANGED))


# --- 본능 고르기 (홍연 3단계 2026-12-05) ---
# 레벨업이 대기만 남기고(queue_instinct_pick), 화면이 후보를 보여 주고(instinct_offers), 고르면 상태를 건다(pick_instinct).

## 아직 안 고른 본능들 (풀 − 고른 것)
func _remaining_instincts(u: BattleUnit) -> Array[InstinctData]:
	var out: Array[InstinctData] = []
	for d in u.data.instincts:
		if d and not u.picked_instincts.has(d):
			out.append(d)
	return out


## 레벨업으로 고르기 1번을 남긴다. 풀이 비었거나 남은 본능이 없으면 아무것도 안 한다.
## 적은 고르기 화면이 없으므로 바로 무작위로 고른다.
func queue_instinct_pick(u: BattleUnit) -> void:
	if _remaining_instincts(u).size() <= u.pending_instinct_picks:
		return
	u.pending_instinct_picks += 1
	if u.side == BattleTypes.Side.ENEMY:
		var offers := instinct_offers(u)
		pick_instinct(u, rng.randi_range(0, offers.size() - 1))


## 지금 고르기의 후보 (대기가 없으면 빈 배열). 처음 부를 때 굴리고, 고를 때까지 같은 후보를 돌려준다.
func instinct_offers(u: BattleUnit) -> Array[InstinctData]:
	if u.pending_instinct_picks <= 0:
		return []
	if u.instinct_offers.is_empty():
		u.instinct_offers = _roll_instinct_offers(u)
	return u.instinct_offers


## 후보 굴리기 (전투 rng — 같은 시드면 같은 후보). 최대 3장, 겹치지 않게.
## 1장은 이번 전투에서 가장 많이 쓴 카드 빌드의 본능 (동률이면 그중 무작위 빌드), 나머지는 남은 본능 전체에서 무작위.
## 쓴 카드가 없거나 그 빌드의 본능이 남아 있지 않으면 전부 무작위. (사용자 결정 2026-12-05: 레벨별 깊이 제한 없음)
func _roll_instinct_offers(u: BattleUnit) -> Array[InstinctData]:
	var left := _remaining_instincts(u)
	var out: Array[InstinctData] = []
	# 1. 가장 많이 쓴 빌드
	var best := 0
	var tops: Array[String] = []
	var counts := history.build_counts(u)
	for b in counts:
		var n: int = counts[b]
		if n > best:
			best = n
			tops = [b]
		elif n == best and n > 0:
			tops.append(b)
	if not tops.is_empty():
		var build := tops[rng.randi_range(0, tops.size() - 1)]
		var match_build := left.filter(func(d): return d.build == build)
		if not match_build.is_empty():
			var pick: InstinctData = match_build[rng.randi_range(0, match_build.size() - 1)]
			out.append(pick)
			left.erase(pick)
	# 2. 나머지는 무작위로 채움
	while out.size() < 3 and not left.is_empty():
		out.append(left.pop_at(rng.randi_range(0, left.size() - 1)))
	return out


## 후보 index 를 고른다: 그 본능의 상태를 주인에게 걸고(건 유닛 = 주인), 고른 목록에 넣고, 대기 −1, 후보를 비운다.
## 대기가 없거나 index 가 범위 밖이면 false.
func pick_instinct(u: BattleUnit, index: int) -> bool:
	var offers := instinct_offers(u)
	if index < 0 or index >= offers.size():
		return false
	var chosen := offers[index]
	u.picked_instincts.append(chosen)
	u.pending_instinct_picks -= 1
	u.instinct_offers = []
	if chosen.status:
		apply_status(u, chosen.status, chosen.stacks, u)
	return true


# --- 사망 ---

## 유닛이 죽었을 때 공통 처리: 남은 행동을 순서에서 빼고, 한쪽이 전멸했으면 전투 종료(한 번만).
## killer: 죽인 유닛 (UNIT_DIED 의 actor — 굶주림 "적을 쓰러뜨리면", 홍연 3단계). 상태 피해·HP 감소면 null.
func _on_unit_died(u: BattleUnit, killer: BattleUnit = null) -> void:
	u.alive = false
	turn_order.remove(u)
	discard_intents(u)
	_refresh_intent_targets()
	events.emit(BattleEvent.make(BattleTypes.Event.UNIT_DIED, killer, u))
	var w := winner()
	if w != -1 and not _ended:
		_ended = true
		events.emit(BattleEvent.make(BattleTypes.Event.BATTLE_END, null, null, w))


# --- 내부 도우미 ---

## 상대 편
func _other_side(side: int) -> int:
	return BattleTypes.Side.ENEMY if side == BattleTypes.Side.ALLY else BattleTypes.Side.ALLY
