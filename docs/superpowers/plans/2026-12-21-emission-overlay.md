# 발광 겹침 그림 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 유닛의 발광 그림을 조명 무시로 본체 위에 겹쳐 그려, 어두운 전투에서도 홍연의 머리 줄기·넥타이·소매·금장식이 원래 색으로 보이게 한다.

**Architecture:** 본체 AnimatedSprite2D 의 자식 `EmissionOverlay` 가 매 프레임 부모의 동작·프레임·반전·기준점을 복사하고, `UnitData.battle_emission_frames` 의 그림을 UNSHADED·MIX 재질로 그린다. 유닛 박스·카드 연출·에디터 미리보기 세 곳에 붙인다.

**Tech Stack:** Godot 4.7.2, GDScript, GUT 9.7.1

**Spec:** `docs/superpowers/specs/2026-12-21-emission-overlay-design.md`

## Global Constraints
- 에디터 우선: `.tscn`/`.tres` 는 손으로 쓰지 않는다. 에디터(Godot AI MCP) 또는 headless Godot 스크립트(`ResourceSaver`/`PackedScene.pack`)로 저장. headless 저장 뒤 파일 맨 위 uid 가 빠지면 `ResourceSaver.set_uid` 로 원래 uid 복구
- 모든 스크립트에 한국어 주석 (클래스 맨 위 `##` 포함)
- 테스트: `Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit` (새 png 뒤엔 먼저 `--headless --path . --import`)
- 재질: `CanvasItemMaterial` light_mode = `LIGHT_MODE_UNSHADED`, blend_mode = `BLEND_MODE_MIX`, `use_parent_material = false`
- 커밋은 사용자가 요청할 때만

## Review Focus
- 발광 묶음에 없는 동작(hit 등)으로 바뀌면 → 발광 숨김, 에러 없음 (Task 1 테스트)
- 발광 묶음이 없는 유닛(브람·적) → 겹침 숨김, 기존 동작 그대로 (Task 3 테스트)
- 본체가 frame 을 바꾼 같은 프레임에 발광도 같은 장 (그리기 전 복사: `_process` + `frame_changed` 신호) (Task 1 테스트)
- 좌우 반전된 아군/적 쪽 → flip_h 따라감 (Task 1 테스트)
- 본체가 숨겨지거나 죽어 흐려질 때 → 자식이라 같이 숨김·흐려짐 (자식 배치로 보장, Task 3 테스트에서 visible 확인)

---

### Task 1: EmissionOverlay 노드

**Files:**
- Create: `Scripts/ui/emission_overlay.gd`, `Scenes/ui/battle_screen/emission_overlay.tscn`
- Test: `tests/ui/test_emission_overlay.gd`

**Interfaces:**
- Produces: `class_name EmissionOverlay extends AnimatedSprite2D`
  - `@export_range(0,1) var strength: float = 1.0` (self_modulate.a)
  - `func set_frames(frames: SpriteFrames) -> void` — 넣고 바로 sync
  - `func sync() -> void` — 부모(AnimatedSprite2D)의 animation·frame·frame_progress·flip_h·flip_v·offset·centered 복사, 동작이 없거나 frames null 이면 `visible = false`
  - 씬 루트 = EmissionOverlay, material = 위 CanvasItemMaterial, texture_filter = PARENT_NODE

- [ ] **Step 1: 실패하는 테스트** — 부모 AnimatedSprite2D(묶음 idle 2장·hit 1장) 아래에 씬 instantiate
  - `test_follows_parent_frame`: 부모 idle frame=1 → `sync()` → overlay.animation == &"idle", frame == 1
  - `test_follows_flip_and_offset`: 부모 flip_h=true, offset=(3,-5) → 같음
  - `test_hidden_when_anim_missing`: 발광 묶음에 hit 없음, 부모 hit → visible == false; 다시 idle → true
  - `test_hidden_without_frames`: `set_frames(null)` → visible == false
  - `test_material_unshaded_mix`: material.light_mode == UNSHADED, blend_mode == MIX, use_parent_material == false
  - `test_strength_sets_alpha`: strength = 0.5 → self_modulate.a == 0.5
  - `test_syncs_on_parent_frame_changed`: 부모 frame 을 바꾸면 sync 호출 없이도 overlay.frame 같음 (frame_changed 연결)
- [ ] **Step 2:** 실행 → 실패 (스크립트 없음)
- [ ] **Step 3:** 스크립트 구현 (`_ready` 에서 부모 `frame_changed`·`animation_changed` 연결, `_process` 에서 `sync()`), 씬은 headless 스크립트로 저장
- [ ] **Step 4:** 실행 → 통과

### Task 2: 데이터 칸과 홍연 발광 그림

**Files:**
- Modify: `Scripts/battle/unit_data.gd` (battle_pixel_art 아래)
- Create: `Art/characters/hongyeon/idle/hongyeon_idle_emission.png` (512×128 — Aseprite `hongyeon_idle.aseprite` 의 `Emission` 그룹 4장 시트를 nearest 2배), `entities/units/hongyeon_emission_frames.tres`
- Modify: `entities/units/hongyeon.tres` (battle_emission_frames 지정 — 스크립트 리소스라 headless 스크립트로 load·set·save)
- Test: `tests/data/test_hongyeon_lit_frames.gd` 에 추가

**Interfaces:**
- Produces: `UnitData.battle_emission_frames: SpriteFrames` (`@export`, 기본 null, 주석: 동작 이름·장 수는 battle_frames 와 같게)

- [ ] **Step 1: 실패하는 테스트**
  - `test_emission_frames_match_body`: hongyeon.battle_emission_frames != null, 애니메이션 이름 집합이 battle_frames 와 같고, 동작마다 장 수·속도·loop·장별 duration 같음
  - `test_emission_idle_regions`: idle i 장 region == Rect2((i/2)*128,0,128,128), 텍스처 경로 ends_with `hongyeon_idle_emission.png`, 크기 512×128
  - attack·harqui·mark 장은 region Rect2(0,0,128,128)
- [ ] **Step 2:** 실행 → 실패
- [ ] **Step 3:** png 만들기 → import → headless 스크립트로 frames 만들기(hongyeon_frames 구조를 그대로 복제하며 아틀라스만 발광 png) → hongyeon.tres 지정
- [ ] **Step 4:** 실행 → 통과, 전체 테스트 통과

### Task 3: 유닛 박스에 붙이기

**Files:**
- Modify: `Scenes/ui/battle_screen/unit_token.tscn` (`Sprite` 자식으로 EmissionOverlay 인스턴스, unique name `%Emission`)
- Modify: `Scripts/ui/unit_token.gd` `_setup_sprite()` — `_emission.set_frames(unit.data.battle_emission_frames if frames else null)`
- Test: `tests/ui/` 의 기존 unit_token 테스트 파일(없으면 `tests/ui/test_unit_token_emission.gd`)

- [ ] **Step 1: 실패하는 테스트**
  - 홍연 유닛 토큰: `%Emission` visible, sprite_frames == hongyeon emission frames, 본체 idle 장과 같은 frame
  - 브람(발광 없음): `%Emission` visible == false
  - 홍연이 hit 동작 재생(발광 묶음에 hit 없음) → 숨김, 에러 없음
- [ ] **Step 2:** 실패 확인 → **Step 3:** 구현 → **Step 4:** 통과

### Task 4: 카드 연출에 붙이기

**Files:**
- Modify: `Scripts/performances/card_performance.gd` — `play(frames: SpriteFrames, emission_frames: SpriteFrames = null)`; Actor 의 자식 EmissionOverlay 를 찾아(`_actor.find_children("*", "EmissionOverlay", false, false)` 또는 이름 `Emission`) 있으면 `set_frames(emission_frames)`
- Modify: `Scripts/ui/performance_queue.gd:114` — 행위자 `battle_emission_frames` 같이 넘김
- Modify: `Scenes/performances/hongyeon_attack.tscn`, `hongyeon_harqui.tscn`, `hongyeon_mark.tscn` — Actor 자식으로 EmissionOverlay 인스턴스 `Emission` (headless 스크립트로 저장, uid 확인)
- Test: `tests/performances/test_hongyeon_attack.gd` 등 기존 파일에 추가

- [ ] **Step 1: 실패하는 테스트**
  - 세 씬 각각: Actor 아래 `Emission`(EmissionOverlay) 있음
  - `play(hong.battle_frames, hong.battle_emission_frames)` 뒤 Emission.sprite_frames == 발광 묶음, animation == Actor.animation
  - `play(frames)` 인자 하나(기존 호출) → Emission 숨김, 에러 없음
- [ ] **Step 2:** 실패 확인 → **Step 3:** 구현 → **Step 4:** 전체 테스트 통과

### Task 5: 에디터 연출 미리보기

**Files:**
- Modify: `addons/performance_stage_view/stage_view.gd` — `_ally_frames` 옆에 `_ally_emission` 배열; `_add_unit` 의 Sprite 와 미러 Actor 에 발광 묶음 지정 (미러 Actor 는 씬에서 복제된 `Emission` 자식이 있으면 set_frames)
- Test: `tests/performances/test_performance_stage_view.gd` 에 추가

- [ ] **Step 1: 실패하는 테스트** — 홍연 아군 슬롯 미리보기: 유닛 Sprite 아래 EmissionOverlay 의 sprite_frames == 발광 묶음; 미러 Actor 의 Emission 도 같음
- [ ] **Step 2:** 실패 확인 → **Step 3:** 구현(`_add_unit` 틀 Sprite 에 EmissionOverlay 가 없으면 씬 instantiate — 데이터 개수만큼 만드는 예외에 해당) → **Step 4:** 통과

### Task 6: 문서

**Files:**
- Modify: `CLAUDE.md` — "캐릭터 전투 그림" 줄 근처에 한 줄: 발광 = `UnitData.battle_emission_frames` + `EmissionOverlay`(UNSHADED·MIX), 홍연 그림 2026-12-21 교체(64px 2배, attack·harqui·mark 는 idle 첫 장 자리표시), 설계 문서 경로

- [ ] **Step 1:** 추가 → **Step 2:** 전체 테스트 한 번 더 통과 확인
