# 홍연 3단계 — 본능 고르기·혈안 레벨 카드 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 혈안 레벨업마다 본능 3장 중 1장 고르기(회색 판 + 카드 3장), 본능 10종, 본능의 발톱·하품 계열·눈뜨는 피를 동작하게 한다.

**Architecture:** 범용 부품(트리거·상태 칸·효과·값 소스)을 조금 늘리고, 본능은 새 리소스 `InstinctData`(걸 상태를 가리킴)로 만든다. 고르기는 전투 로직에 "대기"(`BattleUnit.pending_instinct_picks`)만 남기고 `BattleSession` 이 고르기 API 와 입력 막기를, 전투 화면이 오버레이를 맡는다. 데이터 `.tres` 는 에디터를 끈 상태에서 헤드리스로 저장한다.

**Tech Stack:** Godot 4.7.2, GDScript, GUT 9.7.1

**Spec:** `docs/superpowers/specs/2026-12-05-hongyeon-instincts-design.md`

## Global Constraints

- 게임 스크립트는 `Scripts/<기능>/`, 씬은 `Scenes/`, 테스트는 `tests/<기능>/`, 데이터 `.tres` 는 기능 폴더 (`statuses/data/`, 새 `instincts/hongyeon/`).
- 모든 스크립트(테스트 제외)에 한국어 주석: 클래스 맨 위 `##`, `@export`·공개 함수 위 `##` (CLAUDE.md 주석 원칙).
- enum 새 값은 **맨 뒤에만** 붙인다 (.tres 에 숫자로 저장됨) — `Event.DEATH_PREVENTED`, `Target.SELF_AND_TARGETS`.
- **테스트는 복사본에서만**: `bash C:/Users/User/AppData/Local/Temp/claude/s/726656686701/scratchpad/run_tests.sh -gtest=res://tests/<경로>.gd` (인자 없으면 전체). 같은 프로젝트로 Godot 을 헤드리스 실행하지 않는다 (데이터 저장 단계 제외).
- 스크립트 리소스 `.tres` 는 **에디터를 끈 상태에서** 헤드리스 `--editor` + `_process` 3번째 프레임 `ResourceSaver.save` (scratchpad 스크립트). 에디터 상태는 `tasklist | grep -i godot_v` 로 확인, 켜져 있으면 사용자에게 꺼 달라고 요청. 씬(.tscn)은 에디터를 켜고 Godot AI MCP 로 (Task 8).
- 전체 테스트 기준선: 1235개 전부 통과 (2026-12-05).
- 커밋은 사용자가 허락할 때만 (이번 세션에서 커밋을 한 번 거절함 — 커밋 단계에서 먼저 물을 것).
- 빌드 값: `none`(기본, 안 셈) / `bleed` 출혈 / `frenzy` 광폭 / `survival` 생존 / `link` 연계 / `common` 공용.

## Review Focus

1. 고르기 대기 중 카드·이동·아이템·차례 끝내기 — 로직에서도 막혀야 한다 (화면만 막으면 단축키·테스트로 뚫림) → Task 6 `test_actions_blocked_while_pick_pending`
2. 한 차례에 두 번 레벨업 (DRAW_PHASE 레벨업 + 눈뜨는 피) — 고르기가 차례대로 두 번 나와야 함 → Task 6 `test_two_pending_picks_in_a_row`
3. 남은 본능이 3장보다 적음 / 다 고름 → 남은 만큼만, 0 이면 대기 없음 → Task 6 `test_offers_shrink_when_pool_runs_out`
4. 다음 전투(의뢰 안 같은 BattleUnit 재사용) — 고른 본능·대기·빌드 횟수가 새로 시작해야 함 → Task 6 `test_start_battle_resets_instinct_state`
5. 같은 시드면 같은 후보 (재현) → Task 6 `test_offers_same_for_same_seed`

---

### Task 1: 카드 빌드 분류 + 쓴 빌드 세기

**Files:**
- Modify: `Scripts/cards/card_data.gd` (Godot 그룹), `Scripts/battle/battle_unit.gd`, `Scripts/battle/battle_card_play.gd:68-96`, `Scripts/battle/battle.gd` (`start_battle`)
- Test: `tests/cards/test_card_play.gd`, `tests/cards/test_card_importer.gd`

**Interfaces:**
- Produces: `CardData.build: String` (`@export_enum("none","bleed","frenzy","survival","link","common")`, 기본 `"none"`); `BattleUnit.build_counts: Dictionary` (빌드 → 이번 전투에서 쓴 장수, `"none"` 은 안 넣음); `start_battle` 이 비움.

- [ ] **Step 1: 실패하는 테스트**
  - `test_card_play.gd::test_play_counts_card_build` — build `"bleed"` 카드 2번, `"none"` 카드 1번 사용 → `u.build_counts == {"bleed": 2}`. 대체 카드가 있으면 대체 카드(실제로 쓴 카드)의 build 를 센다.
  - `test_card_play.gd::test_start_battle_clears_build_counts` — 세고 나서 `start_battle()` → `{}`.
  - `test_card_importer.gd::test_import_keeps_build_on_card_and_upgrades` — 기존 카드와 그 강화 1번에 build 를 넣어 두고 같은 id 로 다시 가져오기 → 둘 다 build 유지.
- [ ] **Step 2: 실패 확인** — 세 테스트 FAIL (`build` 없음).
- [ ] **Step 3: 구현** — `play_card` 의 효과 실행 뒤 `eff.build != "none"` 이면 `u.build_counts[eff.build] += 1`. 가져오기가 build 를 덮어쓰면 effects 와 같은 방식으로 보존(강화는 순번).
- [ ] **Step 4: 통과 확인** — 세 테스트 + `tests/cards` 전체 PASS.
- [ ] **Step 5: Commit** — `feat: card build tag and per-battle build counts`

### Task 2: 범용 상태·트리거 칸

**Files:**
- Modify: `Scripts/statuses/status_trigger.gd`, `Scripts/statuses/status_data.gd`, `Scripts/battle/battle.gd` (`_on_trigger`, `damage_after_modifiers`), `Scripts/battle/battle_unit.gd` (`add_status`, `status_sum`), `Scripts/cards/conditions/has_status_condition.gd`
- Create: `Scripts/cards/effects/remove_status_effect.gd`
- Test: `tests/battle/test_status_triggers.gd`, `tests/battle/test_battle_damage.gd`, `tests/cards/test_effects.gd`

**Interfaces:**
- Produces:
  - `StatusTrigger.source_category: String` — 비어 있지 않으면 출처가 그 `category`(attack/skill/special)의 카드일 때만.
  - `StatusData.max_stacks: int = 0` — 0 이면 제한 없음, 넘으면 `add_status` 가 잘라냄.
  - `StatusData.damage_dealt_percent_per_stack: float` — 주는 피해 % 에 수치 × 이 값 (`damage_after_modifiers` 의 dealt 에 더함, 행위자 있을 때만).
  - `StatusData.requires_status_id: String` — 비어 있지 않으면 주인이 그 상태를 가질 때만 이 상태의 **전투 규칙 칸**(`status_sum` 으로 읽는 값, per_stack 포함)이 적용됨. 트리거·스탯 보정은 그대로.
  - `HasStatusCondition`: `min_stacks <= 0` 이면 "상태가 걸려 있음"(수치 0 포함)으로 판정.
  - `RemoveStatusEffect` (`status_id: String`, `target` 기본 OWNER) — 대상에서 상태를 뗀다.

- [ ] **Step 1: 실패하는 테스트**
  - `test_trigger_source_category_filters_cards` — source_category `"attack"` 트리거: 공격 카드 피해엔 반응, 스킬 카드·상태 피해엔 반응 안 함.
  - `test_max_stacks_caps_apply` — max 5 상태에 3 + 4 → 5.
  - `test_damage_dealt_per_stack` — per_stack 10, 수치 3 → 피해 100 이 130.
  - `test_requires_status_gates_rule_fields` — 받는 피해 −20, requires `"frenzy"`: frenzy 없으면 100 그대로, 있으면 80.
  - `test_has_status_min_zero_means_present` — 수치 0 으로 걸린 상태: min 0 → true, 상태 없음 → false.
  - `test_remove_status_effect` — 대상 상태가 사라지고 STATUS_REMOVED 발행.
- [ ] **Step 2: 실패 확인**
- [ ] **Step 3: 구현** (위 Interfaces 대로)
- [ ] **Step 4: 통과 확인** — 새 테스트 + `tests/battle`, `tests/cards` 전체.
- [ ] **Step 5: Commit** — `feat: category trigger filter, max stacks, per-stack damage, gated rule fields`

### Task 3: 죽인 유닛·불굴 발동 이벤트, HP 문턱 올림

**Files:**
- Modify: `Scripts/battle/battle_types.gd` (Event 맨 뒤 `DEATH_PREVENTED`), `Scripts/battle/battle.gd` (`apply_damage`, `lose_hp`, `_on_unit_died`), `Scripts/cards/effects/hp_threshold_status_effect.gd`
- Test: `tests/battle/test_battle_damage.gd`, `tests/battle/test_status_triggers.gd`

**Interfaces:**
- Produces:
  - `UNIT_DIED` 이벤트의 `actor` = 죽인 유닛 (`apply_damage` 의 행위자; 상태 피해·HP 감소면 null). `_on_unit_died(u: BattleUnit, killer: BattleUnit = null)`.
  - `Event.DEATH_PREVENTED` — 불굴(prevents_death)이 버텨 줄 때, 수치를 줄이기 **전에** 발행. target = 버틴 유닛, source = 그 불굴 상태의 `StatusData`.
  - `HpThresholdStatusEffect.raise_status_id: String`, `raised_percent: float` — 주인이 그 상태를 가지면 문턱 = raised_percent.

- [ ] **Step 1: 실패하는 테스트**
  - `test_unit_died_actor_is_killer` — 카드 피해로 죽음 → actor = 공격자. 출혈로 죽음 → actor null.
  - `test_death_prevented_event_before_stacks_drop` — 불굴 1 상태의 DEATH_PREVENTED 트리거가 실행될 때 그 상태가 아직 붙어 있음 (트리거로 다른 상태를 걸 수 있음). `lose_hp` 도 같음.
  - `test_threshold_raised_by_status` — HP 50/100, 문턱 40·올림 60: 올림 상태 없으면 광폭 없음, 걸면(STATUS_APPLIED 로 다시 판정) 광폭.
- [ ] **Step 2: 실패 확인**
- [ ] **Step 3: 구현**
- [ ] **Step 4: 통과 확인** — 새 테스트 + 전체 (`UNIT_DIED` 를 쓰는 화면·기록 코드가 actor 를 가정하지 않는지 grep).
- [ ] **Step 5: Commit** — `feat: killer on death event, death-prevented event, raisable hp threshold`

### Task 4: 카드 부품 — 반복·레벨 값·적 수치 합·최소 방어도·자신과 대상

**Files:**
- Create: `Scripts/cards/effects/repeat_effect.gd`, `Scripts/cards/values/status_level_value.gd`, `Scripts/cards/values/enemy_stacks_sum_value.gd`
- Modify: `Scripts/cards/effects/block_effect.gd`, `Scripts/battle/battle_types.gd` (Target 맨 뒤 `SELF_AND_TARGETS`), `Scripts/cards/card_effect.gd` (`resolve_targets`)
- Test: `tests/cards/test_effects.gd`, `tests/cards/test_value_sources.gd`

**Interfaces:**
- Produces:
  - `RepeatEffect` (`count: ValueSource` — 비면 1, `floori` 회; `effects: Array[CardEffect]`). 회마다 안의 효과를 순서대로. `ctx.targets` 가 모두 죽었으면 남은 회는 안 함. `preview_amount` = 첫 안쪽 효과의 값(1회분).
  - `StatusLevelValue` (`status_id`, `of: Who` 기본 OWNER, `offset: float = 0`) → 그 상태의 `level + offset`, 상태 없으면 `offset`.
  - `EnemyStacksSumValue` (`status_id`) → 주인의 적 전체(살아 있는)의 그 상태 수치 합.
  - `BlockEffect.min_percent: float = 0` — 결과 방어도 = max(계산값, floor(방어 × min_percent / 100)). 배율이 0 이어도 min_percent > 0 이면 최소값은 준다.
  - `Target.SELF_AND_TARGETS` — 행위자 + 카드 대상, 겹치면 한 번.

- [ ] **Step 1: 실패하는 테스트**
  - `test_repeat_runs_n_times` — StatusLevelValue(레벨 2, offset 1) 반복 안의 고정 피해 1 → 대상 HP −3, DAMAGE_DEALT 3번.
  - `test_repeat_stops_when_targets_dead`
  - `test_status_level_value_missing_status` — 상태 없음, offset 1 → 1.
  - `test_enemy_stacks_sum` — 적 둘에 출혈 3·4 → 7.
  - `test_block_min_percent` — 출혈 합 0, 방어 10, min 100 → 방어도 10; 합 15 → 15.
  - `test_self_and_targets_dedupes` — 대상이 자신이면 방어도 한 번.
- [ ] **Step 2: 실패 확인**
- [ ] **Step 3: 구현**
- [ ] **Step 4: 통과 확인**
- [ ] **Step 5: Commit** — `feat: repeat effect, level/enemy-sum values, min block, self-and-targets`

### Task 5: InstinctData + 레벨업이 고르기 대기를 남김 + 무료 레벨업

**Files:**
- Create: `Scripts/instincts/instinct_data.gd`
- Modify: `Scripts/entities/unit_data.gd` (실제 위치는 `class_name UnitData` 로 찾을 것), `Scripts/battle/battle_unit.gd`, `Scripts/battle/battle.gd`, `Scripts/cards/effects/level_up_effect.gd`
- Test: `tests/cards/test_level_up_effect.gd`, 새 `tests/battle/test_instinct_pick.gd`

**Interfaces:**
- Produces:
  - `InstinctData extends Resource`: `id: String`, `display_name: String`, `description: String` (multiline), `build: String` (bleed/frenzy/survival/link/common), `art: Texture2D`, `status: StatusData`, `stacks: int = 0` (걸 때 수치 — 죽지 않는 심장만 1). `const BUILD_NAMES := {"bleed":"출혈","frenzy":"광폭","survival":"생존","link":"연계","common":"공용"}`.
  - `UnitData.instincts: Array[InstinctData]` — 이 유닛이 레벨업 때 고를 본능 풀 (비면 고르기 없음).
  - `BattleUnit`: `pending_instinct_picks: int`, `instinct_offers: Array[InstinctData]`, `picked_instincts: Array[InstinctData]` — `start_battle` 이 비움.
  - `Battle.queue_instinct_pick(u: BattleUnit) -> void` — 풀이 비었거나 남은 본능이 0 이면 아무것도 안 함. 아군이면 대기 +1, 적이면 즉시 무작위로 `pick_instinct`.
  - `Battle.instinct_offers(u: BattleUnit) -> Array[InstinctData]` — 대기가 있고 후보가 비었으면 굴려서 `u.instinct_offers` 에 저장(다시 불러도 같은 후보). 대기 없으면 [].
  - `Battle.pick_instinct(u: BattleUnit, index: int) -> bool` — 후보 index 의 상태를 `apply_status(u, status, stacks, u)`, `picked_instincts` 에 추가, 대기 −1, 후보 비움.
  - `LevelUpEffect.free: bool` — true 면 코인 없이(빼지도 않고) 1레벨. `steps` 가 비면 그 상태(`status_id`)의 트리거 중 `start == false` 인 LevelUpEffect 의 steps 를 쓴다. **start 가 아닌 레벨업이 일어날 때마다** `ctx.battle.queue_instinct_pick(u)`. 다음 단계가 없으면(레벨 4) 아무 일 없음.
- 후보 굴리기 (`Battle` 안, 전투 `rng`): 남은 본능 = 풀 − 고른 것. `build_counts` 최댓값 빌드(동률이면 rng 로 하나)에 남은 본능이 있으면 그중 1장, 나머지는 남은 전체에서 겹치지 않게 채워 최대 3장. 쓴 카드가 없거나 그 빌드가 다 나갔으면 전부 무작위.

- [ ] **Step 1: 실패하는 테스트** (`test_instinct_pick.gd`, 본능 데이터는 테스트에서 `InstinctData.new()` 로)
  - `test_level_up_queues_pick` — 코인 레벨업 → `pending_instinct_picks == 1`; `start` 모드는 대기 없음.
  - `test_free_level_up_ignores_coins` — 코인 0, free → 레벨 1, 코인 그대로 0, 대기 1. 레벨이 끝(steps 마지막)이면 변화·대기 없음.
  - `test_free_level_up_uses_status_steps` — steps 빈 free 효과가 상태 트리거의 steps 로 단계 상태를 건다.
  - `test_offers_include_most_used_build` — build_counts `{"frenzy": 3, "bleed": 1}`, 풀에 frenzy 1장 + 다른 5장 → 후보 3장 중 frenzy 포함 (시드 여러 개로 반복).
  - `test_pick_applies_status_and_clears` — 고르면 상태 붙음(STATUS_APPLIED), 대기 0, 다음 굴림에서 그 본능 안 나옴.
  - `test_offers_shrink_when_pool_runs_out` — 남은 2장 → 후보 2장; 다 고르면 `queue_instinct_pick` 이 대기를 안 늘림.
  - `test_offers_same_for_same_seed`
  - `test_enemy_picks_automatically` — 적 유닛의 레벨업 → 대기 0, 상태 하나 붙음.
  - `test_start_battle_resets_instinct_state` — 고른 뒤 `start_battle()` → picked·대기·후보 비고, 본능 상태 떨어짐.
- [ ] **Step 2: 실패 확인**
- [ ] **Step 3: 구현**
- [ ] **Step 4: 통과 확인** — 새 테스트 + `test_level_up_effect.gd` + `tests/data/test_blood_eye.gd`.
- [ ] **Step 5: Commit** — `feat: instinct data, level-up pick queue, free level-up`

### Task 6: BattleSession 고르기 API·입력 막기

**Files:**
- Modify: `Scripts/battle/battle_session.gd`
- Test: `tests/battle/test_battle_session.gd`

**Interfaces:**
- Consumes: Task 5 의 `Battle.instinct_offers / pick_instinct`, `BattleUnit.pending_instinct_picks`.
- Produces: `BattleSession.pick_pending() -> bool` (지금 아군 차례 유닛에 대기가 있는지), `BattleSession.instinct_offers() -> Array[InstinctData]`, `BattleSession.pick_instinct(index: int) -> bool` (성공하면 `changed`). `play` / `move` / `end_player_turn` / `use_item` 은 `pick_pending()` 이면 아무것도 안 하고 false.

- [ ] **Step 1: 실패하는 테스트**
  - `test_actions_blocked_while_pick_pending` — 대기 1 인 아군 차례: play·move·use_item false, end_player_turn 해도 차례 그대로.
  - `test_pick_instinct_unblocks` — 고른 뒤 play 가능, `changed` 1번.
  - `test_two_pending_picks_in_a_row` — 대기 2: 첫 고르기 뒤에도 `pick_pending()` true, 새 후보가 나옴(앞에서 고른 것 제외), 두 번째 뒤 false.
- [ ] **Step 2: 실패 확인**
- [ ] **Step 3: 구현**
- [ ] **Step 4: 통과 확인** — `tests/battle` 전체.
- [ ] **Step 5: Commit** — `feat: battle session instinct pick API and input lock`

### Task 7: 데이터 — 본능 10종, 홍연 풀, 카드 빌드·효과 (에디터 끈 상태)

**Files:**
- Create: `statuses/data/instinct_*.tres` (아래 표), `instincts/hongyeon/<이름>.tres` 10개
- Modify: `entities/units/hongyeon.tres` (instincts = 10개), `cards/data/홍연/*.tres` (build 전부, 본능의 발톱·하품·사혈 효과)
- Test: 새 `tests/data/test_hongyeon_instincts.gd` (실제 `.tres` 로드, `test_blood_eye.gd` 의 준비 방식)

본능 상태 (모두 tag BUFF, 아래에 적은 것 말고는 `uses_stacks = false`):

| 본능 (InstinctData id / 파일) | build | 상태 id | 내용 |
|---|---|---|---|
| 송곳니 `fang` | bleed | `instinct_fang` | 트리거 DAMAGE_DEALT·OWNER_IS_ACTOR·only_hp_damage·only_card_source·source_category attack → ApplyStatus 출혈 1 (TARGETS) |
| 혈향 `blood_scent` | bleed | `instinct_blood_scent` | bonus_vs_status `bleed` 20 |
| 선혈 `fresh_blood` | bleed | `instinct_fresh_blood` | END_PHASE·OWNER_IS_ACTOR → ApplyStatus 출혈 1 (ALL_ENEMIES) |
| 피의 맛 `taste_of_blood` | frenzy | `instinct_taste_of_blood` | 효과 없음 — `blood_lust.tres` 의 HpThresholdStatusEffect 들에 raise_status_id `instinct_taste_of_blood`, raised_percent 60 |
| 상처가 힘 `wound_power` | frenzy | `instinct_wound_power` | DAMAGE_TAKEN·OWNER_IS_TARGET·only_card_source → ApplyStatus `instinct_wound_power_stack` 1 (OWNER) |
| (중첩) | — | `instinct_wound_power_stack` | uses_stacks, max_stacks 5, damage_dealt_percent_per_stack 10, TURN_END·OWNER_IS_ACTOR → RemoveStatus 자신. 이름 "상처가 힘" |
| 버티는 짐승 `enduring_beast` | frenzy | `instinct_enduring_beast` | damage_taken_percent −20, requires_status_id `frenzy` |
| 죽지 않는 심장 `undying_heart` | frenzy | `instinct_undying_heart` | uses_stacks, prevents_death, InstinctData.stacks 1. DEATH_PREVENTED·OWNER_IS_TARGET·source_status_id 자신 → ApplyStatus `instinct_undying_hold` (OWNER) |
| (버팀) | — | `instinct_undying_hold` | prevents_death, uses_stacks false, TURN_START·OWNER_IS_ACTOR → RemoveStatus 자신. 이름 "버티는 심장" |
| 털 곤두섬 `bristling` | survival | `instinct_bristling` | `counter.tres` 와 같은 반격 트리거에서 source_attack_type 비움·only_card_source true, 30% |
| 야행 `night_prowl` | link | `instinct_night_prowl` | MOVE FLAT +1, UNIT_MOVED·OWNER_IS_ACTOR → ApplyStatus `instinct_night_prowl_ready` |
| (이동 직후) | — | `instinct_night_prowl_ready` | damage_dealt_percent 20, AFTER_CARD_PLAYED·OWNER_IS_ACTOR·source_category attack → RemoveStatus 자신, TURN_END·OWNER_IS_ACTOR → RemoveStatus 자신. 이름 "야행: 이동 직후" |
| 굶주림 `hunger` | common | `instinct_hunger` | UNIT_DIED·OWNER_IS_ACTOR → GainSp 2 (OWNER), Draw 1 (OWNER) |

InstinctData 의 display_name·description 은 노션 본능 표 문구 그대로. art 는 비움.

카드 빌드 (name_ko → build, 기본·강화 모두):
할퀴기 bleed, 깊은 할퀴기 bleed, 피보라 bleed, 광포한 할퀴기 frenzy / 덮치기 common, 몰아세우기 bleed, 달려들기 frenzy, 무리 사냥 link / 덧난 상처 bleed, 곪은 상처 bleed, 번지는 상처 bleed, 딱지 survival / 핏빛 표식 link, 짙은 표식 bleed, 사냥감 표식 link, 피 냄새 link / 흡혈 survival, 탐식 survival, 피 터뜨리기 bleed, 들끓는 피 frenzy / 하품 survival, 웅크린 잠 survival, 피의 막 bleed, 잠꼬대 link / 본능의 발톱 common, 피 묻은 발톱 bleed, 미친 발톱 frenzy, 날 선 발톱 common / 사혈 common, 피를 쏟다 frenzy, 눈뜨는 피 common, 수혈 link / 광란 frenzy, 광분 frenzy, 피의 광란 bleed, 굶주린 광란 survival / 광기의 문턱 frenzy, 열린 문턱 frenzy, 피의 문턱 bleed, 버티는 문턱 survival.

카드 효과 (강화는 name_ko 로 찾아서):
- 본능의 발톱·날 선 발톱: Repeat(count = StatusLevelValue `blood_eye` offset 1) [Damage 40%]
- 피 묻은 발톱: Repeat(같음) [Damage 40%, ApplyStatus 출혈 1 TARGETS]
- 미친 발톱: Repeat(같음) [Damage 40%] + Conditional(HasStatus ACTOR `frenzy`) [Damage 40%]
- 하품: Block 100% (SELF) + Conditional(HasStatus ACTOR `mimong` min 0) [Draw 1 SELF]; 웅크린 잠 Block 160%; 피의 막 Block use_flat flat 1 × EnemyStacksSumValue `bleed`, min_percent 100; 잠꼬대 Block 100% target SELF_AND_TARGETS. 미몽 드로우는 넷 모두.
- 눈뜨는 피: 비용 HpCost 5 (없으면 추가), 효과 LevelUpEffect `blood_eye`, free, steps 비움.

- [ ] **Step 1: 실패하는 테스트** (`test_hongyeon_instincts.gd`)
  - `test_hongyeon_has_ten_instincts` — 풀 10개, id·build 가 위 표와 같음, 각 status 가 null 아님.
  - `test_all_hongyeon_cards_have_build` — 홍연 카드와 강화 40종 build 가 표대로 (`none` 없음).
  - `test_claws_hits_level_plus_one` — 혈안 레벨 2 로 맞춘 홍연이 본능의 발톱 → DAMAGE_DEALT 3번; 미친 발톱 + 광폭 → 4번; 피 묻은 발톱 → 대상 출혈 3.
  - `test_yawn_draws_only_in_mimong` — 레벨 0(미몽) 하품 → 손패 +1(쓴 카드 빼고), 레벨 1 → 드로우 없음. 피의 막: 적 출혈 합만큼, 최소 방어 100%. 잠꼬대: 아군과 홍연 둘 다.
  - `test_awakening_blood_levels_up_and_queues_pick` — 눈뜨는 피 → HP −5, 레벨 +1, 대기 1, 코인 그대로.
  - 본능별 한 줄씩: `test_fang`, `test_blood_scent`, `test_fresh_blood`, `test_taste_of_blood_threshold_60` (HP 55% 에서 고르면 바로 광폭), `test_wound_power_stacks_cap_and_clear`, `test_enduring_beast_only_in_frenzy`, `test_undying_heart_once_then_hold_until_my_turn` (0 → 1, 같은 라운드에 또 맞아도 1, 다음 홍연 TURN_START 에 버팀 사라짐, 그 뒤엔 죽음), `test_bristling_counters_ranged_card`, `test_night_prowl_first_attack_after_move`, `test_hunger_on_kill_not_bleed_kill`.
- [ ] **Step 2: 실패 확인** — `.tres` 없음으로 FAIL.
- [ ] **Step 3: 에디터 꺼짐 확인** — `tasklist | grep -i godot_v` 가 비어야 함. 켜져 있으면 사용자에게 꺼 달라고 요청하고 멈춤.
- [ ] **Step 4: 데이터 생성** — scratchpad `make_instincts.gd` (SceneTree, `_process` 3번째 프레임에 저장)로 위 상태·본능·`hongyeon.tres`·`blood_lust.tres`·카드 `.tres` 저장. 실행: `Godot_v4.7.2-stable_win64_console.exe --headless --editor --path C:/Users/User/Desktop/Godot/Void -s <scratchpad>/make_instincts.gd`. 저장 뒤 `git diff --stat` 로 예상한 파일만 바뀌었는지, 기존 `.tres` 의 `uid=` 가 빠지지 않았는지 확인.
- [ ] **Step 5: 통과 확인** — `test_hongyeon_instincts.gd` + 전체.
- [ ] **Step 6: Commit** — `feat: Hongyeon instincts data, card builds, claws/yawn/awakening blood effects`

### Task 8: 고르기 화면 (에디터 켠 상태, Godot AI MCP)

**Files:**
- Create: `Scenes/ui/battle_screen/instinct_card.tscn`, `Scripts/ui/instinct_card.gd`
- Modify: `Scenes/ui/battle_screen/battle_screen.tscn` (OverlayLayer 아래 `InstinctPick`), `Scripts/ui/battle_screen.gd`
- Test: 새 `tests/ui/test_instinct_pick_overlay.gd` (기존 `tests/ui/test_*` 처럼 씬 instantiate)

**Interfaces:**
- Consumes: Task 6 `BattleSession.pick_pending / instinct_offers / pick_instinct`.
- Produces: `InstinctCard` (`set_instinct(data: InstinctData) -> void`, 시그널 `picked`). 루트 `@export var build_colors: Dictionary` (빌드 → Color, 그림 없을 때 판 색·빌드 글자 색). 표시: 이름, 빌드 이름(`InstinctData.BUILD_NAMES`), 설명, 그림(없으면 빌드 색 판).
- 씬 구조 (`battle_screen.tscn`): `OverlayLayer/InstinctPick` (Control 전체 화면, 기본 숨김) → `Dim` (ColorRect 회색 반투명, 예: `Color(0.2,0.2,0.2,0.7)`, mouse_filter STOP) + `Box` (VBox 가운데) → `Title` (Label "혈안 레벨 N — 본능을 고르세요") + `Row` (HBox, 카드 3장 자리).
- `battle_screen.gd`: `refresh()`(연출이 끝난 뒤)에서 `session.pick_pending()` 이면 `_open_instinct_pick()` — Row 를 비우고 후보만큼 `instinct_card.tscn` instantiate, picked → `session.pick_instinct(i)` 후 닫기(대기가 남았으면 다시 열림). 열려 있는 동안 `_unhandled_input`·`_input` 의 카드·이동·가방·차례 끝내기·ESC 설정 창을 처리하지 않음. 레벨 N = 혈안 상태의 `level` (없으면 제목에서 레벨 생략).

- [ ] **Step 1: 실패하는 테스트**
  - `test_overlay_opens_when_pick_pending` — 대기 1 인 세션으로 화면 시작 → `InstinctPick.visible`, Row 자식 3개.
  - `test_clicking_card_picks_and_closes` — 첫 카드 `picked` emit → 상태 붙음, 오버레이 닫힘.
  - `test_end_turn_ignored_while_open` — 열린 상태에서 `press_end_turn()` → 차례 그대로.
- [ ] **Step 2: 실패 확인**
- [ ] **Step 3: 에디터 켜짐 확인** — 꺼져 있으면 사용자에게 켜 달라고 요청. Godot AI MCP 로 `instinct_card.tscn` 만들고 `battle_screen.tscn` 에 노드 추가 (에디터 undo 안에서, 저장). 스크립트는 파일로.
- [ ] **Step 4: 구현** — `battle_screen.gd`, `instinct_card.gd`.
- [ ] **Step 5: 통과 확인** — `tests/ui` 전체 + 전체.
- [ ] **Step 6: 직접 실행 확인** — F6 시험 전투에서 홍연으로 코인 3개 모아 다음 차례에 판이 뜨는지, 고르면 상태 칸에 아이콘이 생기는지, 판이 뜬 동안 손패·ESC 가 안 되는지 (사용자에게 확인 요청 또는 스크린샷).
- [ ] **Step 7: Commit** — `feat: instinct pick overlay in battle screen`

### Task 9: 문서

**Files:**
- Modify: `CLAUDE.md` ("홍연 3단계 — 본능" 섹션: 규칙 요약 + 설계 경로), `docs/progress.md` (표에 한 줄)

- [ ] **Step 1:** CLAUDE.md 에 3단계 규칙(고르기 조건·후보 규칙·화면·본능 10종 요약·빌드 칸·무리의 본능은 4단계) 추가, 2단계 섹션의 "본능 카드 고르기…는 3단계" 줄 갱신.
- [ ] **Step 2:** progress.md 에 `홍연 3단계 본능 (2026-12-05, feat/hongyeon-cards-1)` 줄.
- [ ] **Step 3: Commit** — `docs: Hongyeon stage 3 instincts rules and progress`
