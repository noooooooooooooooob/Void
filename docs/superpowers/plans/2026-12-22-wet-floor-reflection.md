# 젖은 바닥 반사 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. 체크박스로 진행 표시.

**Goal:** 산 신사 웅덩이에 배경과 유닛이 실시간으로 비치고, 젖음 값을 올리면 돌바닥에도 비친다.
**Architecture:** `WetFloor`(TextureRect)가 Terrace 바로 뒤에서 그때까지 그려진 화면을 마스크의 기준선으로 뒤집어 읽는다. `UnitReflection`(Sprite2D)은 유닛 그림의 자식으로 지금 장을 복사해 뒤집고, 그룹으로 찾은 `WetFloor` 의 마스크 안에서만 그린다.
**Tech Stack:** Godot 4.7.2, GDScript, canvas_item 셰이더, GUT, Python(Pillow·numpy·scipy)
**Spec:** `docs/superpowers/specs/2026-12-22-wet-floor-reflection-design.md` (사용자 승인)
**진행 방식:** 사용자가 계획 뒤 바로 만들기를 승인 → 이 세션에서 직접 구현

## Global Constraints
- 웅덩이는 늘 비침. 돌바닥은 `wetness`(0~1, 기본 0)만큼만
- 시작값: 배경 웅덩이 0.8·돌 0.18, 유닛 웅덩이 0.6·돌 0.25. 반사 일렁임 없음
- 640×360 칸 가운데로 읽음, Nearest. `WetFloor` 없는 배경은 그대로
- 테스트·헤드리스는 프로젝트 복사본, 원본에 쓰기 직전 에디터가 꺼졌는지 확인
- 다른 세션이 배경 6곳(`battle-backgrounds-640`)을 작업 중 → 그 씬·그림은 건드리지 않음

## Review Focus
- 화면 비율이 16:9 가 아님 → 마스크가 테라스와 어긋나지 않음 (Task 2 `mask_rect` 테스트)
- World 가 줌·흔들림 중 → 유닛 반사 마스크도 같이 커지고 움직임 (Task 2)
- 유닛 그림이 없거나 동작이 없음 → 오류 없이 숨김 (Task 3)
- 임팩트 프레임 → 원래 색 반사가 검은 판 위에 안 뜸 (Task 3)
- 배경이 바뀌어 `WetFloor` 가 지워짐 → 반사도 숨김 (Task 3)

### Task 1: 바닥 마스크
**Files:** Create `Art_src/backgrounds/mountain_shrine/make_wet_mask.py`, `Art/backgrounds/battle/mountain_shrine/mountain_shrine_4_terrace_wet.png` · Test `tests/backgrounds/test_wet_floor.gd`
**Produces:** 640×360 불투명 PNG. R=웅덩이 0/255, G=돌 0/255 (R 과 안 겹침), B=기준선 y (값 그대로: 185·214·205, 돌 197)
- [x] 테스트 `test_mask_matches_terrace`: 크기 640×360, 웅덩이 칸 (120,211)·(600,275)·(150,322) 은 R=255 이고 B=185·214·205, y<195 는 R·G 모두 0
- [x] 실패 확인 → 스크립트로 그림 생성 → 확대해 눈으로 확인 → 통과

### Task 2: WetFloor
**Files:** Create `Scripts/backgrounds/wet_floor.gd`, `Scenes/backgrounds/parts/wet_floor.gdshader`·`wet_floor.tscn` · Modify `Scenes/backgrounds/mountain_shrine.tscn` (Terrace 바로 뒤) · Test 같은 파일
**Produces:** `class_name WetFloor extends TextureRect` (@tool), `GROUP := &"wet_floor"`, `@export wetness=0.0, puddle_strength=0.8, stone_strength=0.18, stone_darken=0.18, unit_puddle_strength=0.6, unit_stone_strength=0.25`, `mask_rect() -> Rect2` (마스크 전체가 놓인 전역 자리, 가려 잘린 부분 포함), `static cover_rect(size: Vector2, tex: Vector2) -> Rect2`
- [x] 테스트: `cover_rect((1920,1080),(640,360))` = (0,0,1920,1080), `cover_rect((1920,1200),…)` 은 높이 1200·가로 가운데 맞춤, 부모가 2배면 `mask_rect` 도 2배, 기본 `wetness` 0, 값이 셰이더에 들어감, 산 신사 씬에서 Terrace 바로 다음 순서
- [x] 실패 확인 → 구현 → 통과
셰이더: `unshaded` (읽은 화면은 이미 어두워져 있음). 뒤집을 칸 = 2×기준선 − y. 화면 자리는 UV 와 SCREEN_UV 의 미분 비율로 구함. 돌의 어두워짐은 알파 섞기로: a = 1 − d(1−s), 색 = 반사×s/a

### Task 3: UnitReflection
**Files:** Create `Scripts/backgrounds/unit_reflection.gd`, `Scenes/backgrounds/parts/unit_reflection.gdshader`·`unit_reflection.tscn` · Modify `Scenes/ui/battle_screen/unit_token.tscn` (Sprite 의 첫 자식 = 그림자보다 뒤), `Scripts/ui/performance_queue.gd` (Actor 에 붙임) · Test `tests/backgrounds/test_unit_reflection.gd`
**Consumes:** `WetFloor.GROUP`, `mask_rect()`, 세기 값, `texture`(마스크)
**Produces:** `class_name UnitReflection extends Sprite2D`, `sync() -> void` (그리기 직전 `frame_pre_draw` 에 불림)
- [x] 테스트: 동작·장·offset·flip_h 복사, `transform.y == (0,-1)`, `WetFloor` 없으면·지워지면·그림 없으면·임팩트 실루엣이면 `visible == false`, 유닛 박스에 하나, 연출 Actor 에 하나
- [x] 실패 확인 → 구현 → 통과

### Task 4: 화면 확인·기록
- [x] 전체 테스트를 원본 상태와 비교해 새 실패 0
- [x] 1920×1080 전투 캡처: 낮 10시·밤 22시 × 반사 끔/젖음 0/젖음 1, 유닛이 웅덩이 위, 공격 연출 중
- [x] `docs/progress.md`·`CLAUDE.md` 에 기록
