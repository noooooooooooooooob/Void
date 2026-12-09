# 피격 찌그러짐 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** hit 때 맞은 대상 그림이 발밑 기준으로 가로 1.15·세로 0.85 배가 됐다가 탄성 있게 돌아온다.

**Architecture:** 모양 계산은 순수 static 함수 `BattleScreen.squash_at` 하나 — 게임(`_squash`, tween_method)과 연출 화면 독(`_draw_hit_reaction`)이 같이 써서 곡선이 같다. 원래 scale 은 `_knockback` 처럼 메타에 기억해 겹쳐도 원래대로.

**Tech Stack:** Godot 4.7.2 GDScript, GUT 9.7.1

**Spec:** `docs/superpowers/specs/2026-12-09-hit-squash-design.md`

## Global Constraints
- 공통값 `squash := Vector2(1.15, 0.85)`, `squash_return := 0.25`
- 카드별 `CardPerformance.squash` 기본 `Vector2.ZERO`(x 또는 y ≤ 0 = 공통값), `squash_return` 기본 −1.0(음수 = 공통값)
- 행위자 자신은 안 찌그러짐. `squash == Vector2.ONE` 이면 아무것도 안 함. 히트스톱 영향 없음
- 한국어 주석 (CLAUDE.md), 테스트는 프로젝트 복사본에서

## Review Focus
- 연달아 두 번 맞음 → 끝나면 정확히 원래 scale (`test_squash_overlap_returns_home`)
- 연출 중 유닛이 지워짐 → tween 이 그림에 묶여 있어 오류 없음 (sprite.create_tween)
- 독: 막대를 hit 이후 squash_return 넘어 끌면 원래 scale

---

### Task 1: squash_at + 게임 적용

**Files:**
- Modify: `Scripts/ui/battle_screen.gd` (export 2개, `squash_at`, `_squash`, `_on_hit`)
- Modify: `Scripts/performances/card_performance.gd` (export 2개)
- Test: `tests/ui/test_battle_screen_performance.gd`, `tests/performances/test_card_performance.gd`

**Interfaces:**
- Produces: `static func squash_at(s: Vector2, dt: float, back: float) -> Vector2` — dt=0 이면 s, dt≥back 이면 ONE, 사이는 elastic out(`pow(2,-10p)*sin((10p-0.75)*TAU/3)+1`, p=dt/back)로 s→ONE.

- [ ] 테스트: `test_squash_at_shape` — `squash_at(Vector2(1.15,0.85),0,0.25)==Vector2(1.15,0.85)`, `dt=0.25 → ONE`, `back=0 → ONE`. `test_hit_squashes_target` — 기본 화면, hit 직후 적 sprite `scale.x > home.x` 이고 `scale.y < home.y`, 0.5초 뒤 `== home`. `test_squash_overlap_returns_home` — `_squash` 두 번 연달아 → 0.5초 뒤 home. card_performance 기본값 테스트에 `squash == Vector2.ZERO`, `squash_return == -1.0`.
- [ ] 실패 확인 → 구현 → 통과 → 커밋

### Task 2: 연출 화면 독

**Files:**
- Modify: `addons/performance_stage_view/stage_view.gd` (`REACTION_KEYS`·`OVERRIDE_KEYS` 에 squash·squash_return, `_reaction` 의 Vector2 override 판정, `_draw_hit_reaction` 에 찌그러짐)
- Test: `tests/performances/test_performance_stage_view.gd`

- [ ] 테스트: `test_squash_then_returns` — HIT+0.01 에서 적 sprite scale.x > 기본, HIT+0.3 에서 기본.
- [ ] 실패 확인 → 구현 → 통과 → 커밋, progress.md·CLAUDE.md 갱신
