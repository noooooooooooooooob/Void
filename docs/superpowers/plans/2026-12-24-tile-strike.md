# 칸 공격과 지목 공격 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 적의 카드마다 "칸 공격"과 "지목 공격"을 정하고, 모든 전투에서 붉은 칸을 보고 피할 수 있게 한다.

**Architecture:** `CardData.tile_strike` 가 켜진 적의 원거리 공격 카드는 라운드 시작에 `EnemyIntent.locked_tiles` 를 채운다. 첫 원정의 전투 스위치 `Battle.lock_strikes` 는 회피 보상 전용 스위치로 좁힌다. 화면은 붉은 칸 그리기를 첫 원정 안내 글과 떼어 모든 전투에서 부른다.

**Tech Stack:** Godot 4.7.2, GDScript, GUT 9.7.1

**Spec:** `docs/superpowers/specs/2026-12-24-tile-strike-design.md`

## Global Constraints
- 근접과 원거리 지목 규칙은 바꾸지 않는다. 화살표 색도 그대로 둔다
- 회피 보상(카드 뽑기)은 첫 원정에만 있다
- 적 전용 카드는 `cards/enemy/`, 분류 `enemy`. `cards/data/` 에 두지 않는다
- 에디터가 켜져 있는 동안 원본의 `.tscn`·`.tres` 를 바깥에서 쓰지 않는다. 구현과 테스트는 복사본에서 한다
- 스크립트에는 한국어 주석, 새 화면 글은 `i18n/ui.csv` 키로
- 커밋은 사용자가 승인한 뒤에 한다

## Review Focus
1. 붉은 칸에 은신한 아군이 서 있다 → 그래도 맞는다 (Task 1)
2. 다른 아군이 도발 중이다 → 예고한 칸을 그대로 친다 (Task 1)
3. 범위가 진영 밖으로 나간다 → 안쪽 칸만 붉다 (Task 1)
4. 범위에 가운데 칸 `(0, 0)` 이 없다 → 노린 아군의 칸은 붉지 않고 맞지도 않는다 (Task 1)
5. 칸을 노린 적이 먼저 쓰러진다 → 붉은 칸이 사라진다 (Task 2)

---

### Task 1: 카드가 칸 공격을 정한다

**Files:**
- Modify: `Scripts/cards/card_data.gd`, `Scripts/battle/enemy_ai.gd`, `Scripts/battle/enemy_intent.gd`, `Scripts/battle/battle.gd`, `Scripts/battle/battle_card_play.gd`, `Scripts/stage/first_floor.gd`, `Scripts/ui/battle_screen.gd` (이름만)
- Modify: `tests/stage/test_first_expedition.gd`, `tests/helpers/expedition_routes.gd` (이름만)
- Test: `tests/battle/test_tile_strike.gd`

**Interfaces:**
- Produces: `CardData.tile_strike: bool`, `EnemyIntent.is_tile_strike() -> bool`, `Battle.dodge_rewards: bool` (`lock_strikes` 의 새 이름), `can_play(u, card, origin, dash_to, plan: EnemyIntent = null) -> String`

- [ ] **Step 1: 실패하는 테스트** — `test_tile_strike.gd` 에 아래 이름으로 쓴다
  - `test_tile_strike_stays_on_the_tile`: 대상이 옮기면 HP 그대로, `strike_evaded` 발행
  - `test_someone_else_on_the_tile_is_hit`
  - `test_targeted_shot_follows_the_unit`: `tile_strike` 꺼짐 → 옮겨도 맞는다
  - `test_one_enemy_mixes_both`: 행동 2회, 예고 하나만 `is_tile_strike()`
  - `test_stealth_and_taunt_do_not_cancel_it`
  - `test_area_is_clipped_to_the_grid`: 대상 `(3, 0)`, 범위 `(0,0),(1,0),(0,-1),(0,1)` → `[(3,0),(3,1)]`
  - `test_area_without_center_spares_the_target`: 범위 `(-1,0)` → 가운데는 `covers` 거짓, 피해 없음
  - `test_no_draw_reward_without_dodge_rewards`: 피해도 손패 수 그대로
- [ ] **Step 2:** `-gtest=res://tests/battle/test_tile_strike.gd` → 실패
- [ ] **Step 3: 구현**
  - `locked_tiles` = 대상 칸 + `area` (비면 대상 칸 하나). `covers(cell)` 은 `locked_tiles` 만 본다
  - `run_turn` 은 칸 공격이면 언제나 `plan` 을 넘긴다. `can_play` 는 `plan` 이 칸 공격이면 도발·은신 대상 검사를 건너뛴다
  - `BelfryRules.pattern` 이 빈 글이 아니면 첫 원정 모양을 쓴다
  - `FirstFloor._enemy` 의 카드는 `tile_strike` 를 켠 사본을 쓴다 (원본 `사격.tres` 는 그대로)
- [ ] **Step 4:** `tests/battle`, `tests/stage`, `tests/smoke` 통과

### Task 2: 모든 전투에서 붉은 칸을 보여 준다

**Files:**
- Modify: `Scripts/ui/battle_screen.gd`
- Test: `tests/ui/test_battle_screen_tile_strike.gd`

**Interfaces:**
- Consumes: Task 1 의 `is_tile_strike()`, `locked_tiles`
- Produces: `BattleScreen._draw_tiles() -> Dictionary` (`{"count": {칸: 횟수}, "damage": {칸: 피해}}`)

- [ ] **Step 1: 실패하는 테스트** — 첫 원정이 아닌 전투에서
  - `test_red_tiles_show_in_normal_battles`: 노린 칸의 `GridCell.danger == 1`, 나머지 0
  - `test_red_tiles_clear_when_the_enemy_falls`
  - `test_m_key_toggles_move`
- [ ] **Step 2:** 실패 확인
- [ ] **Step 3: 구현** — `refresh()` 는 늘 `_draw_tiles()` 를 부르고, 첫 원정 안내 글은 그 결과를 받아 쓴다. M 키 조건에서 `_danger_hint` 를 뺀다. `strike_evaded` 는 모든 전투에서 "회피" 글을 띄우고, 회피 횟수는 첫 원정일 때만 센다
- [ ] **Step 4:** `tests/ui` 통과

### Task 3: 산 신사 적의 시험용 카드

**Files:**
- Create: `cards/enemy/mountain_shrine/{석상 물기,저주 부적,원혼 물결,등불 쏘기}.tres`
- Modify: `entities/units/enemies/mountain_shrine/{cracked_komainu,vengeful_miko,paper_lantern}/*.tres` (덱만)
- Test: `tests/data/test_shrine_enemy_decks.gd`

| 카드 | 종류 | 피해 | 칸 공격 | 범위 |
|---|---|---|---|---|
| 석상 물기 | 근접 | 100% | 아니오 | 없음 |
| 저주 부적 | 원거리 | 100% | 예 | 없음 |
| 원혼 물결 | 원거리 | 100% | 예 | `(0,0),(-1,0)` |
| 등불 쏘기 | 원거리 | 100% | 아니오 | 없음 |

덱: 석상 = 물기 ×3·방어 / 무녀 = 부적 ×2·물결·방어 / 등롱 = 쏘기 ×3·방어. 그림은 공용 타격·사격 그림을 같이 쓴다.

- [ ] **Step 1: 실패하는 테스트** — 세 적의 덱 구성, 카드 분류 `enemy`, 공용 카드 원본의 `tile_strike` 가 꺼져 있음, `CardPool` 에 새 카드가 없음
- [ ] **Step 2:** 실패 확인
- [ ] **Step 3:** Godot 헤드리스 스크립트로 복사본에서 저장한다 (`_process` 3번째 프레임, uid 유지)
- [ ] **Step 4:** 전체 테스트를 네 묶음으로 나눠 통과
- [ ] **Step 5:** 신사 정원 의뢰를 화면으로 플레이해 붉은 칸·근접·지목을 캡처로 확인

### Task 4: 원본에 옮기기

- [ ] **Step 1:** `CLAUDE.md`(카드·적 행동 예고)와 `docs/progress.md` 에 새 규칙을 적는다
- [ ] **Step 2:** 에디터가 꺼진 것을 확인한 뒤, 바뀐 파일만 복사본에서 원본으로 옮긴다. 원본이 그사이 바뀌었으면 덮어쓰지 않는다
- [ ] **Step 3:** 사용자 승인 뒤 커밋
