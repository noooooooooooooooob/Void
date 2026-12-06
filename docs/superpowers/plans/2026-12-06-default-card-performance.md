# 캐릭터별 기본 카드 연출 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 카드에 연출 씬이 없으면 행위자의 분류별 기본 연출(attack/skill/special)을 재생하고, 홍연 attack 연출을 만든다.

**Architecture:** `UnitData` 에 분류별 `PackedScene` 칸 3개, 고르는 곳은 `CardPerformance.scene_for(card, actor_data)` 하나. `PerformanceQueue`·`BattleScreen` 은 `card.performance` 대신 이 함수 결과를 쓴다.

**Tech Stack:** Godot 4.7.2, GDScript, GUT 9.7.1

**Spec:** `docs/superpowers/specs/2026-12-06-default-card-performance-design.md`

## Global Constraints
- 게임 스크립트 한국어 주석 충실히 (`##` 로 export·공개 함수 설명)
- 에디터가 켜져 있음: `.tscn` 은 Godot AI MCP 로 에디터 안에서 만든다. `hongyeon.tres`(스크립트 리소스)는 MCP 로 못 고침 → 인스펙터 안내 또는 에디터 끈 상태에서
- 테스트는 프로젝트 복사본에서 (godot_ai 플러그인·`_mcp_game_helper` 끄고, `--log-file` 따로)

## Review Focus
- 카드 전용 연출이 있는 카드(돌주먹)는 기본 연출보다 먼저 → Task 1 테스트
- 분류 `enemy` 카드·기본 연출 없는 캐릭터 → null (제자리 동작 그대로) → Task 1 테스트
- 행위자 data 가 null (안전) → null → Task 1 테스트
- 기본 연출로 재생된 카드도 `_emphasize`·맞는 동작 처리가 연출 있는 카드처럼 → Task 2 (battle_screen 두 곳이 같은 함수 사용)
- 대체 카드(손패에서 바뀐 카드)는 `step.card` 의 분류로 → 별도 처리 없음

---

### Task 1: 분류별 기본 연출 칸과 고르는 함수

**Files:**
- Modify: `Scripts/battle/unit_data.gd` ("전투 그림" 그룹)
- Modify: `Scripts/performances/card_performance.gd`
- Test: `tests/performances/test_card_performance.gd` (끝에 추가)

**Interfaces:**
- Produces: `UnitData.attack_performance / skill_performance / special_performance: PackedScene`, `static func CardPerformance.scene_for(card: CardData, actor: UnitData) -> PackedScene`

- [ ] **Step 1: 실패하는 테스트**
  - `test_scene_for_prefers_card_performance`: card.performance = A, actor.attack_performance = B → A
  - `test_scene_for_uses_actor_by_category`: category attack/skill/special → 각각 칸의 씬
  - `test_scene_for_none`: category "enemy" → null, 칸 비어 있으면 null, actor null 이면 card.performance(없으면 null)
  (씬은 `PackedScene.new()` 세 개로 구분)
- [ ] **Step 2: 실행해 실패 확인** (`-gtest=res://tests/performances/test_card_performance.gd`)
- [ ] **Step 3: 칸 3개와 `scene_for` 구현** (match category)
- [ ] **Step 4: 통과 확인**

### Task 2: 대기열·전투 화면이 `scene_for` 를 쓰게

**Files:**
- Modify: `Scripts/ui/performance_queue.gd:64,75` — `step.card.performance` → `CardPerformance.scene_for(step.card, step.actor.data)`
- Modify: `Scripts/ui/battle_screen.gd:684,699` — 같은 값을 한 번 구해 두 곳에 씀

- [ ] **Step 1: 전체 테스트 실행 — 기존 테스트 깨지지 않음 확인**

### Task 3: 홍연 attack 연출 씬

**Files:**
- Create (MCP): `Scenes/performances/hongyeon_attack.tscn` — 루트 `HongyeonAttack`(card_performance.gd), Home·Target(+Preview)·%Actor(hongyeon_frames, idle, 픽셀 아트 Nearest)·Camera(enabled 끔)·%AnimationPlayer(`perform`)
- Test: `tests/performances/test_hongyeon_attack.gd`

**perform 타임라인 (길이 1.3초, 시작값 — 에디터에서 조정):**
- `Actor:animation` (discrete): 0 → `attack`, 1.3 → `idle`
- `Actor:position`: 0 → (0,0), 0.9 → 대상 앞 (Target.x − 60, 0), 1.3 → (0,0) (마지막 복귀는 return_time 공통값에 맡겨도 됨)
- method `hit` 0.9, `show_results` 0.9
- Camera zoom x/y bezier: 0 → 1, 0.9 → 1.15, 1.3 → 1

- [ ] **Step 1: 테스트** — 규약 노드 존재, `Actor:animation` 트랙에 `attack`, hit·show_results 가 0.9초, play 하면 hit→results→done 순서 (bram 테스트 본뜸, frames = hongyeon_frames)
- [ ] **Step 2: MCP 로 씬 생성·저장, 테스트 통과 확인**

### Task 4: 홍연에 연결·문서·커밋

- [ ] **Step 1:** `entities/units/hongyeon.tres` 의 `attack_performance` = `hongyeon_attack.tscn` (인스펙터 안내 또는 에디터 끈 뒤 헤드리스). 테스트: `test_hongyeon_attack.gd` 에 `test_hongyeon_uses_attack_performance`
- [ ] **Step 2:** 전체 테스트 통과, F6 전투에서 홍연 타격 눈으로 확인 (사용자)
- [ ] **Step 3:** CLAUDE.md "카드" 절에 규칙 한 줄, `docs/progress.md` 갱신
- [ ] **Step 4:** 커밋 (기존 attack 프레임 작업 포함)
