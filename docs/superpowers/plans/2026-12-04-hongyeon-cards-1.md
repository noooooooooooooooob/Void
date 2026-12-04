# 홍연 카드 1단계 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 홍연 시작 덱을 고치고, 할퀴기·덧난 상처·흡혈·사혈·광란·광기의 문턱과 강화 17종이 카드 설명대로 동작하게 한다.

**Architecture:** 기존 효과 부품 시스템(`CardEffect`·`CardCost`·`ValueSource`·`StatusData` 트리거)에 범용 부품 몇 개를 보태고, 카드·상태·유닛 `.tres` 는 헤드리스 빌드 스크립트로 채운다. 전투 규칙 변경은 `Battle.apply_damage`(최종 피해 추가)와 `BattleDeck`(개전) 두 곳뿐.

**Tech Stack:** Godot 4.7.2, GDScript, GUT 9.7.1

**Spec:** `docs/superpowers/specs/2026-12-04-hongyeon-cards-1-design.md`

## Global Constraints

- 게임 스크립트는 `Scripts/<기능>/`, 데이터는 `statuses/data/`·`cards/data/`·`entities/units/` (CLAUDE.md)
- 테스트 외 모든 스크립트에 한국어 주석: 클래스 맨 위 `##`, `@export`·공개 함수 위 `##` (CLAUDE.md 주석 원칙)
- `.tres` 에 숫자로 저장되는 enum(`BattleTypes.Who` 등)은 **맨 뒤에만** 값 추가
- 에디터가 켜져 있으면 바깥에서 `res://` 의 `.tres`/`.tscn` 을 쓰지 않는다. 데이터 Task(5)는 **사용자에게 에디터를 꺼 달라고 한 뒤** 실행
- 테스트는 복사본에서: `C:/Users/User/AppData/Local/Temp/claude/s/824998730006/scratchpad/sync_and_test.sh [-gselect=<파일 이름 일부>]` (원본을 `Void_testcopy` 로 미러링, MCP 플러그인 뺌, import 후 GUT). Task 5 전까지는 이 스크립트가 복사본에만 지워진 홍연 카드를 되살려 둔다 — Task 5 에서 그 줄을 지운다
- 이미 깨져 있는 `tests/performances/test_card_performance.gd::test_looping_perform_still_finishes` 는 이 작업과 무관 — 통과 판정에서 제외하고 보고만 한다
- 수치 규칙: 효과 수치는 마지막에 한 번 내림, 최소 1 (`CardEffect.final_amount`) — 그대로 따른다

## Review Focus

1. **광폭 중 HP 소모(사혈)로 HP 가 40% 이하가 됨** → 피의 갈망이 `HP_LOST` 에도 반응해 광폭이 붙어야 한다 (Task 3 테스트)
2. **흡혈 계열인데 대상 출혈 1** → 절반 0.5 → 회복 1 (최소 1 규칙), 출혈 0 이면 회복 없음 (Task 5 테스트)
3. **광포한 할퀴기 첫 타로 대상이 죽음** → 두 번째 묶음은 남은 범위 안 산 유닛에게만, 대상 재지정 없음, 오류 없음 (Task 3 테스트)
4. **덱을 다시 섞을 때 개전 카드가 덱에 없음(손패·제외에 있음)** → 아무 일 없이 섞기만 (Task 4 테스트)
5. **문턱 카드를 두 장 써서 같은 상태가 2 수치** → 효과도 2배 (SP +2) (Task 5 테스트)

---

### Task 1: 최종 피해 추가 · 준 피해 기록 · 카드 피해 고정 보너스

**Files:**
- Modify: `Scripts/battle/battle.gd` (`apply_damage` 396~)
- Modify: `Scripts/cards/effects/damage_effect.gd`
- Modify: `Scripts/statuses/status_data.gd` ("전투 규칙" 그룹 끝)
- Modify: `Scripts/battle/battle_unit.gd` (`status_sum` 근처)
- Test: `tests/battle/test_battle_damage.gd`, `tests/cards/test_effects.gd`

**Interfaces:**
- Produces:
  - `Battle.apply_damage(actor, target, amount: int, source = null, applier = null, crit := false, bonus := 0) -> int` — `bonus` 는 `damage_after_modifiers` **뒤**, 대신 맞기 처리 뒤, 방어도 **앞**에 더한다. 반환 = 방어도 계산 전 최종 피해량(이벤트·흡혈에 쓰는 `amount` 와 같은 값). 피해가 안 들어가면 0
  - `DamageEffect.final_bonus: ValueSource` (비우면 0) — 대상마다 그 대상 기준으로 평가해서 `bonus` 로 넘김 (내림)
  - `DamageEffect` 가 준 최종 피해 합을 `ctx.values["dealt"]` 에 **더해 기록**
  - `StatusData.card_damage_bonus_per_stack: float = 0.0` — 주인이 행위자인 카드 피해(`DamageEffect`)의 기준값에 `수치 × 이 값` 을 더한다
  - `BattleUnit.card_damage_bonus() -> float` — 붙은 상태들의 `stacks × card_damage_bonus_per_stack` 합 (`uses_stacks` 가 false 면 수치 1 로 침)
- 순서 (DamageEffect): 기준 = 공격 × % (또는 flat) **+ 행위자.card_damage_bonus()** → × 배율 → × 치명 → `apply_damage(..., bonus)` → 거기서 주는/받는 % → + bonus → 방어도

`final_bonus` 를 대상마다 평가하려면 값 부품이 "지금 맞는 대상"을 알아야 한다 → Task 2 의 `ctx.current_target` 을 여기서 먼저 만든다: `EffectContext.current_target: BattleUnit` (DamageEffect 가 대상 루프 안에서 설정, 루프 뒤 null 로).

- [ ] **Step 1: 실패 테스트**

`tests/battle/test_battle_damage.gd`:
```gdscript
func test_bonus_added_after_percent_modifiers_before_block():
	# 공격자 주는 +20% (광폭 같은 상태), 대상 쉴드 10
	# amount 60 → 72 → +6 = 78 → 쉴드 10 → HP -68
	...
	var dealt := battle.apply_damage(a, t, 60, null, null, false, 6)
	assert_eq(dealt, 78)
	assert_eq(t.hp, 100 - 68)
	assert_eq(t.block, 0)

func test_apply_damage_returns_zero_on_dead_target():
	t.alive = false
	assert_eq(battle.apply_damage(a, t, 10), 0)
```
`tests/cards/test_effects.gd`:
```gdscript
func test_damage_final_bonus_reads_each_target():  # 공격 100, 60%, final_bonus = StackCountValue("bleed", TARGET)
	# foe 출혈 6, foe2 출혈 0 → foe 66, foe2 60
func test_damage_records_dealt_total():            # 두 대상에 60씩 → ctx.values["dealt"] == 120
func test_card_damage_bonus_status_adds_to_base(): # 행위자에게 per_stack 1, 수치 3 → 60% 피해 63; 치명 200% 면 126
func test_card_damage_bonus_ignored_without_actor(): # 상태 발동(actor null) 피해는 그대로
```
- [ ] **Step 2: 복사본에서 FAIL 확인** — `sync_and_test.sh -gselect=test_battle_damage` 와 `-gselect=test_effects`
- [ ] **Step 3: 구현** — 위 Interfaces 대로. 기존 `apply_damage` 호출부는 반환값을 무시하므로 그대로 둔다
- [ ] **Step 4: 두 파일 PASS, 그 뒤 전체 실행해 회귀 없음 확인**
- [ ] **Step 5: 커밋** `feat: final damage bonus, dealt record, card damage bonus status field`

---

### Task 2: 값 부품 — 대상의 상태 수치 · 기록된 값 · 잃은 HP 단계

**Files:**
- Modify: `Scripts/battle/battle_types.gd` (`enum Who { ACTOR, OWNER, TARGET }` — TARGET 맨 뒤)
- Modify: `Scripts/battle/effect_context.gd` (`who()`, `current_target` 은 Task 1)
- Modify: `Scripts/cards/values/stack_count_value.gd` (`percent` 칸 추가)
- Create: `Scripts/cards/values/recorded_value.gd`
- Create: `Scripts/cards/values/missing_hp_step_value.gd`
- Test: `tests/cards/test_value_sources.gd`

**Interfaces:**
- Consumes: `EffectContext.current_target` (Task 1)
- Produces:
  - `EffectContext.who(BattleTypes.Who.TARGET)` → `current_target` 이 있으면 그것, 없으면 `targets[0]`(없으면 null). **죽은 유닛도 그대로 돌려준다** (막타 뒤 남은 출혈을 읽기 위해 — 설계 "리뷰 뒤 정한 것")
  - `StackCountValue.percent: float = 100.0` — 결과 = 수치 × percent/100 (흡혈 50)
  - `RecordedValue` (`class_name RecordedValue extends ValueSource`): `@export var key: String`, `@export var percent: float = 100.0`; `evaluate` = `ctx.values.get(key, 0) × percent/100`
  - `MissingHpStepValue` (`extends ValueSource`): `@export var of: BattleTypes.Who = OWNER`, `@export var step_percent: float = 10.0`, `@export var base: float = 1.0`, `@export var per_step: float = 0.1`; `evaluate` = `base + per_step × floor(잃은 HP% / step_percent)` (잃은 HP% 는 `MissingHpPercentValue` 와 같은 계산, 대상 없으면 `base`)

- [ ] **Step 1: 실패 테스트** (`tests/cards/test_value_sources.gd`)
```gdscript
func test_stack_count_target_uses_current_target_then_first_target()
func test_stack_count_target_reads_dead_unit()            # alive = false 여도 수치 반환
func test_stack_count_percent_halves()                    # 출혈 7, percent 50 → 3.5
func test_recorded_value_reads_ctx_values()               # values["dealt"]=91, percent 25 → 22.75; 키 없으면 0
func test_missing_hp_step():                              # 최대 100
	# hp 100 → 1.0 / hp 91 → 1.0 / hp 65 → 1.3 / per_step 0.15, hp 65 → 1.45 / base 0, per_step 1, hp 65 → 3.0
```
- [ ] **Step 2: FAIL 확인** `-gselect=test_value_sources`
- [ ] **Step 3: 구현**
- [ ] **Step 4: PASS + 전체 회귀 없음**
- [ ] **Step 5: 커밋** `feat: target stack value, recorded value, missing HP step value`

---

### Task 3: 효과·비용 부품 — 수치 2배 · SP 얻기 · 조건부 묶음 · HP 소모

**Files:**
- Modify: `Scripts/cards/effects/modify_stacks_effect.gd` (`double` 칸)
- Create: `Scripts/cards/effects/gain_sp_effect.gd`
- Create: `Scripts/cards/effects/conditional_effect.gd`
- Create: `Scripts/cards/costs/hp_cost.gd`
- Test: `tests/cards/test_effects.gd`, `tests/cards/test_card_play.gd`

**Interfaces:**
- Produces:
  - `ModifyStacksEffect.double: bool = false` — 대상마다 지금 수치만큼 더함(0 이면 그대로). 늘어난 양의 합을 `ctx.values["added:<status_id>"]` 에 더해 기록. `halve` 와 같이 켜면 `double` 이 우선하지 않도록 — 둘 다 켜지 않는다고 주석에 적고 `halve` 먼저 검사(기존 동작 유지)
  - `GainSpEffect` (`extends CardEffect`): `@export var amount: int = 1`, `@export var multiplier: ValueSource`; 대상마다 `sp = max(0, sp + floor(amount × 배율))`, 최대 SP 초과 허용. 배율 0 이하면 아무것도 안 함
  - `ConditionalEffect` (`extends CardEffect`): `@export var conditions: Array[CardCondition]`, `@export var effects: Array[CardEffect]`; 실행 시점에 조건을 **모두** 검사(`cond.check(ctx)`)하고 통과하면 `effects` 를 차례로 `apply(ctx)`. 자기 `target` 칸은 쓰지 않음
  - `HpCost` (`extends CardCost`): `@export var amount: int = 10`; `can_pay` = `ctx.actor.hp > amount`; `pay` = `ctx.battle.lose_hp(ctx.actor, amount, ctx.source)`
  - `HasStatusCondition.check` 는 `ctx.actor` 를 본다 — 조건부 묶음은 카드에서만 쓰므로 그대로 재사용

- [ ] **Step 1: 실패 테스트**
```gdscript
# test_effects.gd
func test_modify_stacks_double_each_target_and_records_added()  # foe 4, foe2 2 → 8, 4, values["added:bleed"] == 6
func test_modify_stacks_double_without_status_does_nothing()    # 출혈 없음 → 상태 안 생김, added 0
func test_gain_sp_can_exceed_max()                               # 최대 3, sp 3 → 4
func test_conditional_runs_only_when_condition_holds()           # frenzy 없으면 피해 0, 있으면 피해
func test_conditional_second_hit_skips_dead_target()             # 첫 피해로 대상 사망 → 두 번째 피해 오류 없이 넘어감 (Review Focus 3)
# test_card_play.gd
func test_hp_cost_blocks_when_hp_not_above_amount()              # hp 10, amount 10 → can_play "cost"
func test_hp_cost_loses_hp_not_damage()                          # hp 50, 쉴드 20 → hp 40, 쉴드 20, HP_LOST 이벤트, DAMAGE_TAKEN 없음
func test_hp_cost_triggers_frenzy_threshold()                    # 피의 갈망(실제 statuses/data/blood_lust.tres) 가진 유닛 hp 45 → 사혈 10 → 광폭 붙음 (Review Focus 1)
```
- [ ] **Step 2: FAIL 확인**
- [ ] **Step 3: 구현.** (`blood_lust.tres` 트리거에 이미 `HP_LOST`(enum 26)가 있어 마지막 테스트는 HpCost 가 `lose_hp` 를 쓰기만 하면 통과한다)
- [ ] **Step 4: PASS + 전체 회귀 없음**
- [ ] **Step 5: 커밋** `feat: double stacks, gain SP, conditional effect, HP cost`

---

### Task 4: 개전 키워드

**Files:**
- Modify: `Scripts/cards/keyword_rules/keyword_rule.gd` (새 시점 함수)
- Create: `Scripts/cards/keyword_rules/deck_top_rule.gd`
- Modify: `Scripts/battle/battle.gd` (공개 `keyword(id) -> KeywordData`), `Scripts/battle/battle_card_play.gd` (`_keyword` → `battle.keyword`)
- Modify: `Scripts/battle/battle_deck.gd` (`prepare` 와 `draw` 의 재섞기 뒤)
- Test: `tests/cards/test_keyword_lookup.gd` 또는 새 `tests/battle/test_deck_top_rule.gd`

**Interfaces:**
- Produces:
  - `KeywordRule.goes_on_top() -> bool` (기본 false) — "섞은 뒤 덱 맨 위로"
  - `DeckTopRule extends KeywordRule`: `goes_on_top()` → true
  - `Battle.keyword(id: String) -> KeywordData` — 지금 `BattleCardPlay._keyword` 의 캐시 로직을 옮긴 것
  - `BattleDeck._raise_deck_top(u)` — 덱에서 개전 카드(키워드 중 `goes_on_top()` 규칙이 있는 카드)를 **덱 안 순서 그대로** 앞(= `pop_front` 로 먼저 뽑히는 쪽)으로 옮긴다. `prepare` 의 섞기 뒤, `draw` 의 재섞기 뒤에 부른다

- [ ] **Step 1: 실패 테스트**
```gdscript
func test_deck_top_card_first_after_prepare()     # 덱 6장 중 개전 1장, 여러 시드에서 첫 드로우 = 개전 카드
func test_two_deck_top_cards_keep_relative_order() # 개전 2장 → 앞 두 자리, 섞인 순서 유지
func test_deck_top_after_reshuffle()               # 덱 비고 버린 더미에 개전 카드 → 드로우 페이즈 재섞기 후 첫 장
func test_reshuffle_without_deck_top_card_ok()     # 개전 카드가 손패에 있을 때 재섞기 정상 (Review Focus 4)
```
키워드는 테스트에서 `KeywordData` 를 만들어 `battle.keyword_cache[id]` 에 직접 넣는다
- [ ] **Step 2: FAIL 확인**
- [ ] **Step 3: 구현**
- [ ] **Step 4: PASS + 전체 회귀 없음 (소멸 키워드 테스트 포함)**
- [ ] **Step 5: 커밋** `feat: deck-top keyword rule (개전)`

---

### Task 5: 홍연 카드·상태·유닛 데이터

**Files:**
- Create (커밋 안 함): `<scratchpad>/build_hongyeon_cards.gd` (`extends SceneTree`, `_init` 에서 만들고 저장 후 `quit()`)
- Create: `statuses/data/threshold_sp.tres`, `threshold_bleed.tres`, `threshold_guard.tres`, `next_turn_sp.tres`, `boiling_blood.tres`
- Modify (uid 유지): `cards/data/홍연/할퀴기.tres`, `덧난 상처.tres`, `흡혈.tres`, `사혈.tres`, `광란.tres`, `광기의 문턱.tres` (각 파일의 기본 카드 + `upgrades[0..2]`)
- Modify: `cards/keywords/개전.tres` (`rules = [DeckTopRule]`), `entities/units/hongyeon.tres`
- Modify: `sync_and_test.sh` — 지워진 홍연 카드를 되살리는 줄 삭제
- Test: 새 `tests/data/test_hongyeon_cards.gd`

**Interfaces:**
- Consumes: Task 1~4 의 모든 부품
- 상태 (모두 `tag = BUFF`, `uses_stacks = true`, 트리거 filter = `OWNER_IS_ACTOR`):

| id | 이름 | 트리거 이벤트 → 효과 |
|---|---|---|
| threshold_sp | 문턱: SP | DRAW_PHASE → GainSp(1 × StackCount(threshold_sp, OWNER)), target OWNER |
| threshold_bleed | 문턱: 출혈 | DRAW_PHASE → ApplyStatus(blood.tres, 2 × StackCount(threshold_bleed, OWNER)), target ALL_ENEMIES |
| threshold_guard | 문턱: 쉴드 | DRAW_PHASE → Block(50% × StackCount(threshold_guard, OWNER)), target OWNER |
| next_turn_sp | 수혈 | DRAW_PHASE → GainSp(1 × StackCount(next_turn_sp, OWNER)) → ModifyStacks(next_turn_sp, −1 × StackCount(next_turn_sp, OWNER)), 둘 다 target OWNER |
| boiling_blood | 들끓는 피 | `card_damage_bonus_per_stack = 1`; TURN_END → ModifyStacks(boiling_blood, −1 × StackCount(boiling_blood, OWNER)), target OWNER |

- 카드 효과 (`bleed` = `statuses/data/blood.tres`, `S(id, who, %)` = StackCountValue, `R(key, %)` = RecordedValue, `M(base, per)` = MissingHpStepValue(OWNER, 10, base, per), `frenzy` 조건 = HasStatusCondition("frenzy")):

| 카드 (파일 · upgrades 순번) | costs | conditions | effects (순서대로) |
|---|---|---|---|
| 할퀴기 (기본) | | | Damage 60 → ApplyStatus(bleed, 3) |
| 깊은 할퀴기 (할퀴기 [0]) | | | Damage 50 → ApplyStatus(bleed, 5) |
| 피보라 ([1]) | | | Damage 40 → ApplyStatus(bleed, 3) |
| 광포한 할퀴기 ([2]) | | | Damage 60 → ApplyStatus(bleed, 3) → Conditional([frenzy], [Damage 60, ApplyStatus(bleed, 3)]) |
| 덧난 상처 / 곪은 상처 [0] / 번지는 상처 [1] | | | ModifyStacks(bleed, double) |
| 딱지 [2] | | | ModifyStacks(bleed, double) → Block(use_flat, flat 1, × R("added:bleed", 100)), target SELF |
| 흡혈 | | | Damage 60 → Heal(use_flat, flat 1, × S(bleed, TARGET, 50)), target SELF |
| 탐식 [0] | | | Damage 60 → Heal(flat 1 × S(bleed, TARGET, 100)), SELF |
| 피 터뜨리기 [1] | | | Damage 60, final_bonus = S(bleed, TARGET, 100) |
| 들끓는 피 [2] | | | Damage 60 → ApplyStatus(boiling_blood, 1 × S(bleed, TARGET, 50)), SELF |
| 사혈 | HpCost 10 | | GainSp 1, SELF |
| 피를 쏟다 [0] | HpCost 5 | | GainSp 1, SELF |
| (눈뜨는 피 [1]) | — 3단계, 비워 둠 — | | |
| 수혈 [2] | HpCost 5 | | ApplyStatus(next_turn_sp, 1), TARGETS |
| 광란 | | | Damage 70 × M(1, 0.1) |
| 광분 [0] | | | Damage 70 × M(1, 0.15) |
| 피의 광란 [1] | | | Damage 70 × M(1, 0.1) → ApplyStatus(bleed, 1 × M(0, 1)) |
| 굶주린 광란 [2] | | | Damage 70 × M(1, 0.1) → Heal(flat 1 × R("dealt", 25)), SELF |
| 광기의 문턱 | | frenzy | ApplyStatus(threshold_sp, 1), SELF |
| 열린 문턱 [0] | | | ApplyStatus(threshold_sp, 1), SELF |
| 피의 문턱 [1] | | frenzy | ApplyStatus(threshold_bleed, 1), SELF |
| 버티는 문턱 [2] | | frenzy | ApplyStatus(threshold_guard, 1), SELF |

ApplyStatus 의 기본 target 은 TARGETS(카드 대상). 위 표에 SELF 라고 쓴 것만 바꾼다. upgrades 순번은 파일의 `upgrades` 배열 순서이고, 빌드 스크립트는 **이름(`name_ko`)으로 확인**한 뒤 넣어 순번이 어긋나면 멈춘다.

- 홍연 유닛: `deck` = [`common/타격`, `common/타격`, `common/방어`, `common/방어`, `홍연/할퀴기`], `passives` = [`blood_lust.tres`, `nap.tres`]

- [ ] **Step 1: 실패 테스트** `tests/data/test_hongyeon_cards.gd` — 실제 `.tres` 를 불러 Fixture 유닛(공격 100, 방어 50, 최대 HP 100, SP 3)에게 쥐여 주고 `battle.play_card` 로 쓴다. 카드는 `_card("할퀴기")`(기본) / `_card("할퀴기", 2)`(upgrades[2]). 기대값:
```gdscript
func test_scratch():            # 적 앞열+그 뒤 칸 → 각 60, 출혈 3
func test_deep_scratch():       # 50, 출혈 5, 한 명만
func test_blood_spray():        # 십자 → 40, 출혈 3
func test_frenzied_scratch():   # 광폭 없음: 60/출혈 3 · 광폭(frenzy.tres 부여): 72+72, 출혈 6
func test_festering():          # 출혈 4 → 8, 출혈 없으면 변화 없음
func test_spreading():          # 십자 두 적 4·2 → 8·4
func test_scab():               # 출혈 4 → 8, 홍연 쉴드 +4
func test_drain():              # 출혈 6, 홍연 HP 50 → 60 피해, HP 53 / 출혈 1 → HP +1 / 출혈 0 → 회복 없음 (Review Focus 2)
func test_gorge():              # 출혈 6 → HP +6
func test_burst():              # 출혈 6 → 66 피해, 출혈 6 그대로
func test_boiling_blood():      # 출혈 6 → boiling_blood 3 → 이어서 할퀴기 63 → 차례 끝에 boiling_blood 사라짐
func test_bloodletting():       # HP 50 → 40, SP +1 / HP 10 → can_play == "cost"
func test_pour_blood():         # HP 50 → 45, SP +1
func test_transfusion():        # 아군 대상 → 그 아군 다음 차례 DRAW_PHASE 뒤 SP 4, 그 다음 차례엔 3
func test_frenzy_card():        # HP 100 → 70 / HP 65 → 91
func test_rage():               # HP 65 → 101
func test_bloody_frenzy():      # HP 65 → 91, 출혈 3 / HP 100 → 출혈 없음
func test_hungry_frenzy():      # HP 65 → 91 피해, HP 65+22 = 87
func test_threshold():          # 광폭 없음 → "condition" / 광폭 → 사용 후 제외 더미, 다음 차례 SP 4
func test_threshold_stacks():   # 두 번 걸면 SP 5 (Review Focus 5)
func test_open_threshold():     # 광폭 없이 사용 가능
func test_blood_threshold():    # 다음 차례 시작에 모든 적 출혈 2
func test_enduring_threshold(): # 다음 차례 시작에 쉴드 25
func test_opening_keyword_has_rule()  # 개전.tres rules 에 DeckTopRule
func test_hongyeon_unit():      # deck 5장(타격 2·방어 2·할퀴기), passives 에 blood_lust·nap, 덱의 모든 카드 load 성공
```
`test_battle_session.gd` 등에서 `battles/test_battle.tres` 를 여는 기존 테스트가 이 Task 뒤 복사본 복원 없이 통과해야 한다
- [ ] **Step 2: 복사본에서 FAIL 확인** (`-gselect=test_hongyeon_cards`)
- [ ] **Step 3: 빌드 스크립트 작성** — `load` 한 기존 카드의 `costs`/`conditions`/`effects` 와 각 `upgrades[i]` 의 것을 **교체**(다시 돌려도 같은 결과), 새 상태는 `ResourceSaver.save` 로 만들고, 저장은 같은 경로. 각 카드·강화의 `name_ko` 가 표와 다르면 `push_error` 후 아무것도 저장하지 않고 종료
- [ ] **Step 4: 사용자에게 Godot 에디터를 꺼 달라고 요청**하고 확인을 받은 뒤, 실제 프로젝트에서 `Godot_v4.7.2-stable_win64_console.exe --headless --editor --path . -s <스크립트>` (절대 경로가 안 되면 스크립트를 프로젝트 루트에 잠시 복사 → 실행 → 삭제)
- [ ] **Step 5: `git diff` 로 고친 `.tres` 첫 줄 `uid` 가 그대로인지, 새 상태 파일 첫 줄에 `uid=` 가 있는지 확인**
- [ ] **Step 6: `sync_and_test.sh` 에서 홍연 카드 복원 줄 삭제 → 전체 테스트 PASS** (제외 테스트 하나만 실패)
- [ ] **Step 7: 사용자에게 에디터를 다시 켜도 된다고 알리고, F6 시험 전투에서 홍연으로 할퀴기를 써서 피해·출혈이 보이는지 직접 확인 요청**
- [ ] **Step 8: 커밋** `feat: Hongyeon stage-1 cards, statuses, start deck`

---

### Task 6: 문서

**Files:**
- Modify: `CLAUDE.md` ("확정된 게임 규칙" 에 `### 홍연 1단계 (2026-12-04)` — 피 터뜨리기 최종 피해 +출혈, 들끓는 피 카드 피해 +N, HP 소모 = HP 감소·HP 가 소모량 이하면 못 씀, 문턱·수혈 = SP 회복 뒤(DRAW_PHASE), 개전 = 섞은 뒤 덱 맨 위, 강화 효과는 강화 순번에 붙음 — 한 줄씩 + 설계 경로)
- Modify: `docs/progress.md` (표에 한 줄 — 무엇이 되고, 2~4단계 카드는 아직 효과 없음)

- [ ] **Step 1: 두 문서 갱신**
- [ ] **Step 2: 커밋** `docs: Hongyeon stage-1 rules and progress`
