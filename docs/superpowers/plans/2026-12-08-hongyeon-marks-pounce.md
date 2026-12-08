# 홍연 4단계 — 표식·덮치기 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 핏빛 표식 계열(표식: 출혈)·덮치기 계열(칸 골라 이동 후 공격)·무리의 본능을 동작하게 한다.

**Architecture:** 범용 부품을 조금 늘린다 — 상태 칸(큰 쪽 유지·라운드당 발동 제한·공격에만 받는 피해 %), 트리거 칸(행위자 있는 피해만·다른 아군 필터), 효과(밀어내기·대상 행으로 이동), 값(기록 값 + 더하기), 조건(이번 라운드 다른 아군에게 맞음). 덮치기는 `CardData.dash_range`(Godot 칸)로 표시하고, `play_card` 에 도착 칸을 넘긴다. 데이터 `.tres` 는 에디터를 끈 상태에서 헤드리스로, 화면은 `battle_screen.gd` 의 끌기 처리에 칸 고르기를 더한다.

**Tech Stack:** Godot 4.7.2, GDScript, GUT 9.7.1

**Spec:** `docs/superpowers/specs/2026-12-08-hongyeon-marks-pounce-design.md`

## Global Constraints

- 작업 브랜치 `feat/hongyeon-marks` (main 에서). 지금 main 에 커밋 안 된 변경(`unit_token.gd`·`progress.md`·`test_enemy_intent_view.gd`)이 있다 — 시작 전에 사용자에게 어떻게 할지 묻는다 (먼저 커밋 / 그대로 들고 감).
- 게임 스크립트 `Scripts/<기능>/`, 테스트 `tests/<기능>/`, 데이터 `statuses/data/`·`instincts/hongyeon/`·`cards/data/홍연/`.
- 모든 스크립트(테스트 제외)에 한국어 주석: 클래스 맨 위 `##`, `@export`·공개 함수 위 `##`.
- enum 새 값은 **맨 뒤에만** (`.tres` 에 숫자로 저장됨).
- **테스트는 복사본에서만**: `bash C:/Users/User/AppData/Local/Temp/claude/s/727984666405/scratchpad/run_tests.sh -gtest=res://tests/<경로>.gd` (인자 없으면 전체). 시작할 때 전체를 한 번 돌려 기준선 개수를 적어 둔다.
- 스크립트 리소스 `.tres` 는 **에디터를 끈 상태에서** 헤드리스 `--editor` + `_process` 3번째 프레임 `ResourceSaver.save`. `tasklist | grep -i godot_v` 로 확인, 켜져 있으면 사용자에게 꺼 달라고 요청.
- 커밋은 단계마다 하되, 첫 커밋 전에 사용자에게 한 번 확인.
- 기존 `force_move` / `path_length` 규칙: 상하좌우, 다른 살아 있는 같은 편 유닛 칸 통과 불가, 이동력 안 씀.
- 수치: 표식 발동 라운드당 3회 / 짙은 표식 출혈 2, 나머지 1 / 사냥감 +20% / 덮치기 ATK 80%, 0~2칸 / 달려들기 칸당 +25% / 무리 사냥 +60% / 몰아세우기 막히면 출혈 4.

## Review Focus

1. 표식 걸린 적이 출혈 피해를 받음 → 표식 발동 안 함 (고리 방지) → Task 2 `test_mark_ignores_status_damage`
2. 덮치기로 도착한 행에 적이 없음 → 이동만 하고 SP 소모·카드 버림, 피해 이벤트 없음 → Task 1 `test_dash_without_enemy_moves_only`
3. 도발한 적이 있을 때 덮치기 → 도착 행과 관계없이 도발 적을 침 (기존 근접 규칙) → Task 1 `test_dash_respects_taunt`
4. 라운드가 바뀌면 표식·사냥감·무리 사냥 기록이 모두 비어야 함 → Task 2 `test_mark_removed_at_round_end`, Task 3 `test_round_hits_cleared_on_new_round`
5. 덮치기 카드를 놓을 수 없는 칸(2칸 밖·다른 유닛 칸·적 진영)에 떼면 취소, 카드는 손패 그대로 → Task 5 `test_dash_drop_on_bad_cell_cancels`

---

### Task 1: 덮치기 로직 — 칸 목록·이동·카드 사용

**Files:**
- Modify: `Scripts/cards/card_data.gd` (Godot 그룹), `Scripts/battle/battle_movement.gd`, `Scripts/battle/battle.gd` (창구 함수, `melee_target`), `Scripts/battle/battle_card_play.gd`, `Scripts/battle/battle_session.gd`, `Scripts/cards/values/recorded_value.gd`
- Test: `tests/battle/test_movement.gd`, `tests/cards/test_card_play.gd`, `tests/battle/test_battle_session.gd`, `tests/cards/test_card_importer.gd`, `tests/cards/test_value_sources.gd`

**Interfaces:**
- Produces:
  - `CardData.dash_range: int = 0` (Godot 그룹) — 0 보다 크면 "덮치기 카드": 쓰기 전에 내 진영 칸을 고르고 그만큼 이내로 이동한 뒤 근접 대상을 친다.
  - `const BattleTypes.NO_CELL := Vector2i(-1, -1)`
  - `BattleMovement.dash_cells(u: BattleUnit, max_steps: int) -> Array[Vector2i]` — 지금 칸 포함, 최단 길이 ≤ max_steps 인 칸 (BFS, `path_length` 와 같은 통과 규칙). `Battle.dash_cells` 창구.
  - `BattleMovement.dash(u, to: Vector2i, max_steps: int) -> int` — 옮긴 칸 수(제자리 0), 못 가면 −1. 1 이상이면 UNIT_MOVED(amount = 칸 수). 이동력 안 씀. `Battle.dash` 창구.
  - `Battle.melee_target_from(u: BattleUnit, row: int) -> BattleUnit` — u 가 그 행에 있다고 칠 때의 근접 대상 (도발 우선). `melee_target(u)` 는 이것을 `u.cell.y` 로 부른다.
  - `Battle.can_play(u, card, origin = null, dash_to := BattleTypes.NO_CELL) -> String`, `Battle.play_card(u, card, origin = null, dash_to := BattleTypes.NO_CELL) -> bool` (같은 이름으로 `BattleCardPlay` 도). 덮치기 카드: 근접 대상 검사 대신 `dash_to` 검사 — NO_CELL 이면 통과(손패 밝기·고르기용), 아니면 `dash_cells` 에 있어야 함, 아니면 이유 `"dash_cell"`. 사용 순서: BEFORE_CARD_PLAYED → 비용 → **dash → `ctx.values["dashed"] = 칸 수`** → 기준 = `melee_target(u)`(없으면 대상 빈 목록) → 효과 → 나머지 그대로. 덮치기 카드는 `dash_to == NO_CELL` 로 `play_card` 하면 false.
  - `BattleSession.play(card, origin = null, dash_to := BattleTypes.NO_CELL) -> bool`, `BattleSession.dash_cells(card: CardData) -> Array[Vector2i]` (쓸 수 없으면 빈 목록), `BattleSession.dash_target(card, cell: Vector2i) -> BattleUnit` (그 칸에 섰을 때 맞을 적, 화면 강조용). `targets_for` 는 덮치기 카드면 빈 목록 — 화면은 Task 5 에서 `dash_cells` 를 본다.
  - `RecordedValue.plus: float = 0.0` — 값 = `plus + 기록 × percent/100`. 예) 달려들기: key `dashed`, percent 25, plus 1.

- [ ] **Step 1: 실패하는 테스트**
  - `test_movement.gd::test_dash_cells_within_two_steps` — 3×4 격자 (1,1) 의 유닛, (1,2)에 아군: 결과에 (1,1) 포함, (1,2) 없음, 맨해튼 3 인 칸 없음, 막힌 칸을 돌아가야 3이 되는 칸 없음.
  - `test_movement.gd::test_dash_moves_without_move_points` — move_left 0 인 유닛 dash 2칸 → 반환 2, cell 바뀜, move_left 0 그대로, UNIT_MOVED amount 2. 제자리 → 0, 이벤트 없음. 범위 밖 → −1, 그대로.
  - `test_card_play.gd::test_dash_card_moves_then_hits_row_front` — dash_range 2 카드(Damage 80%): 다른 행으로 dash 후 그 행 맨 앞 적만 피해.
  - `test_card_play.gd::test_dash_card_needs_cell` — `play_card(u, card)` false, `can_play(u, card, null, 범위 밖 칸) == "dash_cell"`, `can_play(u, card) == ""` (그 행에 적이 없어도).
  - `test_card_play.gd::test_dash_without_enemy_moves_only` — 도착 행에 적 없음: 이동함, SP 소모, 카드 버린 더미, DAMAGE_TAKEN 없음, `play_card` true.
  - `test_card_play.gd::test_dash_respects_taunt` — 다른 행에 도발 적: 어느 행으로 가든 도발 적이 맞음.
  - `test_card_play.gd::test_dash_records_steps` — 2칸 dash 후 효과에서 `ctx.values["dashed"] == 2` (RecordedValue key dashed, percent 25, plus 1 배율의 Damage 80% → 공격 100 이면 120).
  - `test_value_sources.gd::test_recorded_value_plus` — 기록 없음 + plus 1 → 1.
  - `test_battle_session.gd::test_session_dash_cells_and_target` — 덮치기 카드 `dash_cells` 에 지금 칸 포함, SP 부족이면 빈 목록. `dash_target` 이 그 칸 행의 맨 앞 적.
  - `test_card_importer.gd::test_import_keeps_dash_range` — 기존 카드·강화 1번의 dash_range 2 가 같은 id 재가져오기 뒤에도 2.
- [ ] **Step 2: 실패 확인** — 위 테스트 FAIL.
- [ ] **Step 3: 구현** (Interfaces 대로).
- [ ] **Step 4: 통과 확인** — 새 테스트 + `tests/battle`, `tests/cards` 전체.
- [ ] **Step 5: Commit** — `feat: dash cards move within own side then strike row front`

### Task 2: 표식 부품 — 상태·트리거 칸

**Files:**
- Modify: `Scripts/statuses/status_data.gd`, `Scripts/statuses/status_trigger.gd`, `Scripts/battle/status_instance.gd`, `Scripts/battle/battle_unit.gd` (`add_status`), `Scripts/battle/battle.gd` (`_on_trigger`, 라운드 시작, `damage_after_modifiers`), `Scripts/cards/effects/apply_status_effect.gd`
- Test: `tests/battle/test_status_triggers.gd`, `tests/battle/test_battle_damage.gd`

**Interfaces:**
- Produces:
  - `StatusData.keep_higher_stacks: bool` — 이미 있으면 더하지 않고 `max(지금, 새 수치)`.
  - `StatusData.max_triggers_per_round: int = 0` — 0 이면 제한 없음. 이 상태의 트리거 효과 실행 횟수(트리거 전체 합)를 라운드마다 센다: `StatusInstance.triggers_this_round: int`, ROUND_START 에 모든 유닛의 모든 상태에서 0. 이 제한은 `only_with_actor` 같은 필터를 통과해 실제로 실행될 때만 센다.
  - `StatusData.damage_taken_percent_attacks: float` — 받는 피해 %, **행위자가 있는 피해**에만 (상태 피해 제외). `damage_after_modifiers` 의 taken 합에 더함.
  - `StatusTrigger.only_with_actor: bool` — 이벤트에 행위자가 있을 때만 (상태 피해 제외, 반격 포함).
  - `BattleTypes.Filter.ACTOR_IS_OTHER_ALLY` (맨 뒤) — 이벤트 행위자가 주인과 같은 편이고 주인이 아님.
  - `ApplyStatusEffect.by_applier: bool` — 상태 트리거 안에서 건 유닛을 `ctx.applier`(발동한 상태를 건 유닛)로. 카드에서는 무시.
  - `ROUND_END` 트리거는 기존대로 `Filter.ANY` 로 받는다 (표식 제거용, 데이터는 Task 5).

- [ ] **Step 1: 실패하는 테스트** (테스트 안에서 StatusData 를 코드로 만들어 씀)
  - `test_keep_higher_stacks` — 2 위에 1 → 2, 1 위에 2 → 2.
  - `test_trigger_limit_per_round` — max 3 인 상태, DAMAGE_TAKEN 트리거로 출혈 1: 4번 맞으면 출혈 3, ROUND_START 뒤 또 맞으면 4.
  - `test_mark_ignores_status_damage` — only_with_actor 트리거: 출혈 피해에는 반응 안 하고 횟수도 안 셈, 카드 피해·반격에는 반응.
  - `test_by_applier_sets_applier` — 홍연이 건 표식 상태의 트리거가 건 출혈의 applier == 홍연 (주인 적이 아님).
  - `test_actor_is_other_ally_filter` — 주인 홍연, 아군 브람이 적을 침 → 반응, 홍연 자신이 침 → 반응 안 함, 적이 침 → 안 함.
  - `test_battle_damage.gd::test_taken_percent_attacks_only` — 20%: 카드 피해 100 → 120, 출혈 피해 10 → 10.
  - `test_mark_removed_at_round_end` — ROUND_END 트리거 + RemoveStatus(OWNER) 상태가 라운드 끝에 사라짐.
- [ ] **Step 2: 실패 확인**
- [ ] **Step 3: 구현**
- [ ] **Step 4: 통과 확인** — 새 테스트 + `tests/battle`, `tests/cards`.
- [ ] **Step 5: Commit** — `feat: keep-higher stacks, per-round trigger limit, attack-only taken %, other-ally filter`

### Task 3: 덮치기 강화용 효과·조건 — 밀어내기, 이번 라운드 맞은 적, 대상 행으로 이동

**Files:**
- Create: `Scripts/cards/effects/push_effect.gd`, `Scripts/cards/effects/move_to_target_row_effect.gd`, `Scripts/cards/conditions/hit_this_round_condition.gd`
- Modify: `Scripts/battle/battle_unit.gd`, `Scripts/battle/battle.gd` (`apply_damage`, 라운드 시작, `start_battle`)
- Test: `tests/cards/test_effects.gd`, `tests/battle/test_status_triggers.gd`

**Interfaces:**
- Produces:
  - `PushEffect` (`@export var blocked_effects: Array[CardEffect]`) — 대상마다 그 편 격자에서 앞에서 멀어지는 쪽으로 1칸 (`x − 1`; 맨 앞 열 = `cols_of(side) − 1`, `PullEffect` 참고). 칸이 없거나(끝) 차 있으면 밀지 않고 `blocked_effects` 를 그 대상 하나만 대상으로 실행 (ctx.targets 를 잠시 [그 대상]으로).
  - `MoveToTargetRowEffect` — 행위자(카드 사용자)를 첫 대상과 같은 행으로 `force_move`: 지금 열 → 막혔으면 그 행에서 열 거리 가장 가까운 빈 칸 (같은 거리면 x 가 큰 = 앞쪽) → 다 막혔거나 이미 그 행이면 이동 없음. 이동 거리 제한 없음.
  - `BattleUnit.round_attackers: Array[BattleUnit]` — 이번 라운드에 이 유닛에게 **카드 피해**(출처 CardData, 행위자 있음)를 준 유닛. `apply_damage` 가 넣고, ROUND_START·`start_battle` 이 비움.
  - `HitThisRoundCondition` (`@export var of: BattleTypes.Who = TARGET`, `@export var exclude_actor: bool = true`, `@export var negate: bool = false`) — `of` 유닛의 round_attackers 에 행위자와 같은 편 유닛이 있으면 (exclude_actor 면 행위자 자신 제외) 만족, negate 면 반대.

- [ ] **Step 1: 실패하는 테스트**
  - `test_push_moves_back_one` — 적 (3,1) → (2,1). 
  - `test_push_blocked_runs_effects` — 뒤 칸에 적이 있을 때 / 맨 뒤 열(x 0)일 때: 안 움직이고 blocked_effects(출혈 4)가 그 대상에게만.
  - `test_move_to_target_row_same_column` / `test_move_to_target_row_nearest_free` (같은 열 막힘 → 가까운 칸, 같은 거리면 앞쪽) / `test_move_to_target_row_full_row_stays`.
  - `test_hit_this_round_condition` — 브람이 카드로 친 적: 홍연 기준 true, 홍연만 친 적: false, 출혈만 받은 적: false.
  - `test_round_hits_cleared_on_new_round` — 다음 ROUND_START 뒤 false.
  - `test_hit_this_round_negate` — 위 경우들의 반대.
- [ ] **Step 2: 실패 확인**
- [ ] **Step 3: 구현**
- [ ] **Step 4: 통과 확인** — `tests/cards`, `tests/battle`.
- [ ] **Step 5: Commit** — `feat: push, move-to-target-row effects and hit-this-round condition`

### Task 4: 데이터 — 표식 상태·무리의 본능·홍연 카드 8장 (에디터 끈 상태)

**Files:**
- Create: `statuses/data/mark_bleed.tres`, `statuses/data/prey_mark.tres`, `statuses/data/instinct_pack.tres`, `instincts/hongyeon/무리의 본능.tres`
- Modify: `entities/units/hongyeon.tres` (instincts 에 무리의 본능 추가 → 11개), `cards/data/홍연/덮치기.tres`, `cards/data/홍연/핏빛 표식.tres` (기본 + 강화 순번 1~3)
- Test: 새 `tests/data/test_hongyeon_marks.gd` (`test_hongyeon_instincts.gd` 의 준비 방식), `tests/data/test_hongyeon_instincts.gd` (풀 개수 10 → 11)

상태:

| id | 이름 | 내용 |
|---|---|---|
| `mark_bleed` | 표식: 출혈 | DEBUFF, uses_stacks(= 출혈량), keep_higher_stacks, max_triggers_per_round 3. 트리거 ① DAMAGE_TAKEN·OWNER_IS_TARGET·only_with_actor → ApplyStatus 출혈, stacks 1 × StackCountValue(`mark_bleed`, OWNER), target OWNER, by_applier ② ROUND_END·ANY → RemoveStatus `mark_bleed` (OWNER). 설명 "누구에게든 맞을 때마다 출혈 N (라운드당 3회). 라운드가 끝나면 사라짐" |
| `prey_mark` | 사냥감 | DEBUFF, uses_stacks false, damage_taken_percent_attacks 20, ROUND_END·ANY → RemoveStatus 자신. 설명 "공격받는 피해 +20%. 라운드가 끝나면 사라짐" |
| `instinct_pack` | 무리의 본능 | BUFF, uses_stacks false. DAMAGE_TAKEN·ACTOR_IS_OTHER_ALLY·only_card_source → ApplyStatus `mark_bleed` 1 (TARGETS) |

본능: `InstinctData` id `pack`, display_name "무리의 본능", build link, status `instinct_pack`, description 노션 문구 "아군이 공격 시에 적에게 표식을 부여" 에 규칙을 덧붙여 "다른 아군이 카드로 적을 공격하면 그 적에게 표식: 출혈 1".

카드 (강화는 순번으로 — 1·2·3 = 웹 순서, 아래 이름으로 확인):

| 카드 | dash_range | 효과 |
|---|---|---|
| 덮치기 | 2 | Damage 80% |
| 몰아세우기 (강화 1) | 2 | Damage 80% → Push(blocked: ApplyStatus 출혈 4) |
| 달려들기 (강화 2) | 2 | Damage 80%, multiplier RecordedValue(`dashed`, 25, plus 1) |
| 무리 사냥 (강화 3) | 2 | Conditional(HitThisRound) [Damage 128%] + Conditional(HitThisRound negate) [Damage 80%] |
| 핏빛 표식 | 0 | ApplyStatus `mark_bleed` 1 |
| 짙은 표식 (강화 1) | 0 | ApplyStatus `mark_bleed` 2 |
| 사냥감 표식 (강화 2) | 0 | ApplyStatus `mark_bleed` 1, ApplyStatus `prey_mark` 1 |
| 피 냄새 (강화 3) | 0 | ApplyStatus `mark_bleed` 1, MoveToTargetRow, Draw 1 (SELF) |

무리 사냥 "피해 +60%" = 80% × 1.6 = 128%. 조건의 행위자는 카드 사용자, 대상은 덮치기 뒤 기준 유닛 (Who.TARGET).

- [ ] **Step 1: 실패하는 테스트** (`test_hongyeon_marks.gd`, 실제 `.tres` 로드)
  - `test_mark_bleeds_on_any_hit_three_per_round` — 핏빛 표식 뒤 브람 카드 1번·홍연 카드 1번 → 출혈 2, 같은 라운드에 4번 맞아도 출혈 3, 출혈 applier 홍연.
  - `test_deep_mark_bleeds_two_and_keeps_higher` — 짙은 표식 → 맞으면 출혈 2, 그 위에 핏빛 표식 → 수치 2 그대로.
  - `test_prey_mark_boosts_attacks_not_bleed`
  - `test_blood_scent_card_moves_to_target_row_and_draws`
  - `test_pounce_family` — 덮치기 / 몰아세우기(밀림·막히면 출혈 4) / 달려들기(2칸 = 80%×1.5 = 120%) / 무리 사냥(브람이 먼저 친 적 128%, 아니면 80%).
  - `test_pack_instinct_marks_on_ally_hit` — 무리의 본능 상태가 있는 홍연: 브람 카드 피해 → 적에 mark_bleed 1, 홍연 카드 → 없음.
  - `test_hongyeon_has_eleven_instincts` (기존 10개 테스트 갱신).
- [ ] **Step 2: 실패 확인**
- [ ] **Step 3: 에디터 꺼짐 확인** — 켜져 있으면 사용자에게 요청하고 멈춤.
- [ ] **Step 4: 데이터 생성** — scratchpad `make_marks.gd` (SceneTree, `_process` 3번째 프레임 저장), `Godot_v4.7.2-stable_win64_console.exe --headless --editor --path C:/Users/User/Desktop/Godot/Void -s <scratchpad>/make_marks.gd`. 뒤에 `git diff --stat` 로 예상 파일만, 기존 `uid=` 유지 확인.
- [ ] **Step 5: 통과 확인** — 새 테스트 + 전체.
- [ ] **Step 6: Commit** — `feat: Hongyeon mark and pounce card data, pack instinct`

### Task 5: 화면 — 덮치기 칸 고르기

**Files:**
- Modify: `Scripts/ui/battle_screen.gd` (`select_card`, `click_cell`, `_release_drag`, `_draw_marks`, `_draw_hand`, `_update_arrow`, `_play`)
- Test: `tests/ui/test_battle_screen.gd`

**Interfaces:**
- Consumes: Task 1 `BattleSession.dash_cells / dash_target / play(card, null, cell)`.
- 동작: 덮치기 카드를 고르면(쓸 수 있으면 = `dash_cells` 비지 않음) 그 칸들을 `GridCell.Mark.MOVE` 로, 마우스가 그 칸 위면 `dash_target` 유닛을 TARGET 강조, 화살표는 카드 → 그 칸 가운데 (유효하면 valid). 손을 떼거나 칸을 누르면 그 칸이 `dash_cells` 에 있으면 `session.play(card, null, cell)`, 아니면 `cancel()`. 같은 카드 다시 누르기로는 쓰지 않음. 손패 어둡게 = `dash_cells` 가 빔. 칸 찾기: 새 `_cell_under(pos: Vector2) -> Vector3i` (`_cells` 의 GridCell 사각형, 없으면 `Vector3i(-1, -1, -1)`).

- [ ] **Step 1: 실패하는 테스트**
  - `test_dash_card_marks_cells` — 덮치기 카드 select → 지금 칸·2칸 안 빈 칸들이 MOVE 표시.
  - `test_dash_drop_on_cell_plays` — `click_cell(ALLY, 칸)` → 유닛이 그 칸, 카드가 버린 더미, 그 행 적 HP 감소.
  - `test_dash_drop_on_bad_cell_cancels` — 3칸 밖·적 진영 칸 → 카드 손패 그대로, selected null.
- [ ] **Step 2: 실패 확인**
- [ ] **Step 3: 구현**
- [ ] **Step 4: 통과 확인** — `tests/ui` 전체 + 전체.
- [ ] **Step 5: 직접 실행 확인** — F6 시험 전투(홍연)에 덮치기·핏빛 표식 계열을 손패로 (전투 화면 씬의 시험 설정 또는 임시 덱), 끌기 → 칸 표시·대상 강조·이동 후 공격 연출, 표식 아이콘·라운드 끝 사라짐을 스크린샷으로 확인하고 사용자에게 보여 준다. 연출 중 토큰이 새 칸으로 가는지 확인 — 어색하면 사용자에게 보고(이번 범위에서 고치지 않음).
- [ ] **Step 6: Commit** — `feat: pick a cell for dash cards in battle screen`

### Task 6: 문서

**Files:**
- Modify: `CLAUDE.md` (새 섹션 "홍연 4단계 — 표식·덮치기": 결정 사항 요약 + 설계 경로, 3단계 섹션의 "무리의 본능은 4단계" 갱신), `docs/progress.md` (표에 한 줄)

- [ ] **Step 1:** CLAUDE.md 갱신.
- [ ] **Step 2:** progress.md 에 `홍연 4단계 표식·덮치기 (2026-12-08, feat/hongyeon-marks)` 줄.
- [ ] **Step 3: Commit** — `docs: Hongyeon stage 4 marks and pounce rules and progress`
