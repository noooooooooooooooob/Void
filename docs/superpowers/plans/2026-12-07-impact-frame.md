# 임팩트 프레임(실루엣) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 연출 타임라인 `impact(time)` 키로 time 초 동안 배경을 검게 덮고 행위자·맞은 대상을 흰 실루엣으로 (전투 화면 + 연출 화면 독).

**Architecture:** hit·zoom 과 같은 키 → 시그널 → 대기열 → 전투 화면 경로. 실루엣은 셰이더 material 을 잠깐 바꿔 끼우고 원래 객체로 되돌린다. 독은 막대 시각으로 계산.

**Tech Stack:** Godot 4.7.2, GDScript, GUT 9.7.1

**Spec:** `docs/superpowers/specs/2026-12-07-impact-frame-design.md`

## Global Constraints
- 실루엣 색 기본 흰색 (`BattleScreen.impact_color`), 검은 판 색은 노드 `ImpactBack.color` (기본 검정)
- 검은 판은 씬 노드 (`World/ImpactBack` — 배경 바로 위·격자 아래 / 독은 `World/Background` 바로 위), 평소 숨김, 빛 안 받음 (CanvasItemMaterial unshaded)
- 원래 material 객체를 그대로 되돌림 (Smear material 보존)
- 씬 저장은 에디터 끈 상태에서 헤드리스 `--editor`, 테스트는 복사본에서
- 한국어 `##` 주석

## Review Focus
- 임팩트 중에 연출이 끝나 연출 씬이 지워짐 → 대상 그림은 원래대로 돌아옴, 오류 없음
- 임팩트 두 번 겹침 → 원래 material·modulate 를 덮어쓰지 않고 마지막 끝 시각에 한 번 복구
- 임팩트 중 대상이 쓰러져 토큰이 지워짐 → 오류 없음
- 흰 번쩍임(modulate)이 임팩트와 같은 순간 → 임팩트 끝난 뒤 번쩍임 tween 이 망가지지 않음 (다른 유닛 modulate 만 검게, 대상은 material 만)
- 독: 막대를 임팩트 구간 밖으로 끌면 바로 원래 모양

---

### Task 1: 타임라인 키 `impact` 전달
**Files:** `Scripts/performances/card_performance.gd`, `Scripts/ui/performance_queue.gd`; Test `tests/performances/test_card_performance.gd`, `tests/ui/test_battle_screen_performance.gd`
**Produces:** `CardPerformance.impact(time: float)`, `signal impact_requested(time: float)`; `PerformanceQueue.signal impact(step: PerformanceStep, time: float)`
- [ ] 테스트 `test_impact_key_emits_time`: 키 `[0.05, "impact", [0.08]]` → `impact_requested` 0.08
- [ ] 실패 확인 → 구현 → 통과

### Task 2: 전투 화면 실루엣
**Files:** Create `Scripts/performances/impact_silhouette.gdshader` (uniform `vec4 color`, unshaded, 알파 = 그림 알파 × color.a); Modify `Scripts/ui/battle_screen.gd` (`impact_color`, `_on_impact(step, time)`, `is_impact_active() -> bool`), `Scenes/ui/battle_screen/battle_screen.tscn` (`World/ImpactBack`, unique name)
**Consumes:** Task 1 `PerformanceQueue.impact`
- [ ] 테스트 (연출 키 `impact`):
  - `test_impact_shows_back_and_silhouettes`: 키 직후 `%ImpactBack.visible`, 연출 Actor·적A 그림 `material.shader == impact_silhouette`, 다른 적(적B) 그림 `modulate == Color.BLACK`
  - `test_impact_restores_after_time`: time 뒤 `ImpactBack` 숨김, 적A material 이 원래 객체, 적B modulate 원래 값
  - `test_impact_overlap_restores_once`: 두 번 연속 → 끝나면 원래 material
  - `test_impact_back_hidden_by_default`
- [ ] 실패 확인 → 셰이더·노드(헤드리스 저장)·코드 → 통과

### Task 3: 연출 화면 독
**Files:** `addons/performance_stage_view/stage_view.gd`, `addons/performance_stage_view/stage_view.tscn` (`World/ImpactBack`, unique name)
- [ ] 테스트 `test_impact_window_silhouettes_in_view`: 키 0.05 time 0.1 인 연출 → 막대 0.1 에서 `ImpactBack` 보임·복제 Actor 와 적 그림 실루엣, 0.2 에서 원래대로
- [ ] 실패 확인 → 구현 (`static func impact_window(anim, t) -> bool` 은 method 키 `impact` 와 첫 인자) → 통과

### Task 4: 홍연 공격 키 + 기록
- [ ] `test_hongyeon_attack.gd`: `impact` 키 0.45, 인자 0.08
- [ ] 헤드리스로 `hongyeon_attack.tscn` 에 method 키 추가, 복사본 전체 테스트, CLAUDE.md·progress.md
