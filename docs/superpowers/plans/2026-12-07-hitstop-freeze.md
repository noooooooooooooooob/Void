# 히트스톱 완전 정지 구간 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** hit 순간 `hitstop_freeze` 초 동안 완전히 멈춘 뒤 기존 슬로모션으로 이어지게 한다 (게임 전투 화면 + 에디터 연출 화면 독).

**Architecture:** `BattleScreen._hitstop` 에 정지 단계 하나를 앞에 붙이고, 값은 기존 피격 반응 값처럼 공통값(`BattleScreen`) + 카드별 값(`CardPerformance`, 0 미만 = 공통값). 연출 화면 독(`PerformanceStageView`)의 ▶ 슬로모션도 같은 순서로.

**Tech Stack:** Godot 4.7.2, GDScript, GUT 9.7.1

**Spec:** `docs/superpowers/specs/2026-12-07-hitstop-freeze-design.md`

## Global Constraints
- 공통값 기본 `hitstop_freeze = 0.0` → 기존 연출 동작은 그대로
- 카드별 `hitstop_freeze = -1.0` (0 미만 = 공통값)
- 치명타·처치 강조는 정지 시간에도 같은 배율 (`crit_hitstop_boost`, `kill_boost`)
- 홍연 공격: `hitstop_freeze` 0.08, `hitstop_time` 0.25 (`hitstop_speed` 는 공통값)
- 테스트는 프로젝트 복사본(`../Void_test`)에서. 씬(.tscn) 저장은 에디터를 끈 상태에서 헤드리스 `--editor` 로
- 모든 스크립트 변경에 한국어 `##` 주석

## Review Focus
- 정지 중에 같은 대상에 두 번째 hit 가 겹침 → 두 번째 히트스톱은 배속을 바꾸지 않고, 둘 다 끝나야 1배속 (기존 겹침 규칙 유지)
- 정지 중 연출 씬이 지워짐(연출 끝) → 정지 뒤 배속 바꾸기에서 오류 없음 (`is_instance_valid`)
- `hitstop_time` 0 + `hitstop_freeze` > 0 → 정지만 하고 1배속으로
- 연출 화면 독: 정지 중 ▶ 를 멈추거나 씬을 바꿈 → `release_slowmo` 가 원래 배속으로 되돌림

---

### Task 1: 전투 화면 히트스톱 정지 단계

**Files:**
- Modify: `Scripts/performances/card_performance.gd` (export 그룹 "카드별 변경")
- Modify: `Scripts/ui/battle_screen.gd` (`hitstop_*` export 근처, `_on_hit`, `_emphasize`, `_hitstop`)
- Test: `tests/ui/test_battle_screen_performance.gd`

**Interfaces:**
- Produces: `BattleScreen.hitstop_freeze: float` (기본 0.0), `CardPerformance.hitstop_freeze: float` (기본 -1.0),
  `BattleScreen._hitstop(perf, targets, time: float, speed := 0.0, freeze := 0.0) -> void`

- [ ] **Step 1: 실패하는 테스트**
  - `test_hitstop_freeze_stops_then_slows`: `s.hitstop_freeze = 0.15`, `s.hitstop_time = 0.4`, `s.hitstop_speed = 0.2` → hit 직후 연출 AnimationPlayer·적 그림 `speed_scale == 0.0` → `wait_seconds(0.25)` 뒤 둘 다 `0.2` → 넉넉히 기다린 뒤 적 그림 `1.0`
  - `test_card_override_hitstop_freeze`: 연출 씬 `hitstop_freeze = 0.15` (공통값 0) → hit 직후 `0.0`
  - `test_hitstop_freeze_only`: `hitstop_freeze = 0.1`, `hitstop_time = 0.0` → hit 직후 `0.0`, 0.2초 뒤 `1.0`
  - `test_hitstop_freeze_default_zero`: 씬 기본 `hitstop_freeze == 0.0`
- [ ] **Step 2: 복사본에서 실행 → 실패 확인** (`hitstop_freeze` 없음)
- [ ] **Step 3: 구현** — `_hitstop`: `_hold` 로 처음 멈춘 노드만 배속을 정함. `freeze > 0` 이면 0배속 → `await freeze` → (아직 이 히트스톱이 정한 노드이고 유효하면) `speed` 배속 → `await time` → `_release`. `_on_hit` 은 카드별/공통값 `freeze` 를 넘기고, `_emphasize` 는 `freeze * kill_boost` / `freeze * crit_hitstop_boost`
- [ ] **Step 4: 복사본에서 `tests/ui/test_battle_screen_performance.gd` 전체 통과 확인**

### Task 2: 연출 화면 독 정지 단계

**Files:**
- Modify: `addons/performance_stage_view/stage_view.gd` (`REACTION_KEYS`, `OVERRIDE_KEYS`, `_start_slowmo`, `sync`, `_on_play_hit`, `_on_play_crit`)
- Test: `tests/performances/test_performance_stage_view.gd`

**Interfaces:**
- Consumes: `BattleScreen.hitstop_freeze`, `CardPerformance.hitstop_freeze` (Task 1)
- Produces: `_start_slowmo(ap: AnimationPlayer, time: float, speed: float, freeze := 0.0) -> void`

- [ ] **Step 1: 실패하는 테스트** `test_playing_through_hit_freezes_then_slows`: 원본 `hitstop_freeze = 0.1`, `hitstop_time = 0.3`, `hitstop_speed = 0.2` → hit 를 지나 sync → `ap.speed_scale == 0.0` → `wait_seconds(0.15)` 뒤 sync → `0.2`
- [ ] **Step 2: 실행 → 실패 확인**
- [ ] **Step 3: 구현** — 정지 끝 시각을 기억해 두고 `sync` 에서 지나면 슬로모션 배속으로. 끝 시각 = 정지 + 슬로모션. `release_slowmo` 는 그대로 원래 배속 복구
- [ ] **Step 4: 통과 확인**

### Task 3: 홍연 공격 값 + 기록

**Files:**
- Modify: `Scenes/performances/hongyeon_attack.tscn` (루트 `hitstop_freeze` 0.08, `hitstop_time` 0.25 — 에디터 끈 상태에서 헤드리스 저장)
- Modify: `tests/performances/test_hongyeon_attack.gd` (`test_punch_feel_like_stone_fist`: `hitstop_freeze == 0.08`, `hitstop_time == 0.25`)
- Modify: `docs/progress.md`, `CLAUDE.md` (연출 규칙에 한 줄)

- [ ] **Step 1: 테스트 값 바꾸기 → 실패 확인**
- [ ] **Step 2: 복사본에서 헤드리스로 씬 저장 → uid 유지 확인 → 에디터가 꺼져 있으면 실제 프로젝트로 복사**
- [ ] **Step 3: 복사본 전체 테스트 통과** (이미 불안정한 `test_looping_perform_still_finishes` 제외)
- [ ] **Step 4: 커밋** (사용자가 요청할 때)
