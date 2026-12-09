# 카드 드로우 연출 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 차례 시작·카드 효과로 뽑힌 카드가 왼쪽 아래 덱 뭉치에서 뒷면으로 날아와 손패 자리에서 뒤집히고, 손패가 늘고 줄 때 카드가 부드럽게 미끄러진다.

**Architecture:** 손패 줄(`%Hand`)을 HBoxContainer 에서 일반 Control 로 바꾸고, 배치·짝짓기 계산은 순수 로직 `HandLayout`(static) 으로 뺀다. `BattleScreen._draw_hand` 는 카드 노드를 지우지 않고 새 손패와 짝지어 남기고, 새 카드는 Tween 으로 날린다. 씬 변경은 에디터가 꺼져 있으면 헤드리스 `--editor` + 원래 PackedScene 에 pack (메모리 void-headless-scene-save).

**Tech Stack:** Godot 4.7.2 GDScript, GUT 9.7.1

**Spec:** `docs/superpowers/specs/2026-12-09-card-draw-animation-design.md`

## Global Constraints

- 손패 영역은 지금과 같게 (380,740 ~ 1540,1060), 카드 간격 8px, 가운데 정렬.
- `%Hand` 의 자식 순서 = 손패 순서 (날아오는 카드 포함, 그리는 즉시 노드 생성).
- `BattleScreen` 인스펙터 값 시작값: `draw_interval` 0.07, `draw_fly_time` 0.25, `draw_flip_time` 0.1, `draw_start_scale` 0.5, `draw_start_rotation` −15, `draw_sound` (AudioStream) 비어 있음.
- 5장 드로우 ≤ 1초. 도착해 뒤집힌 카드는 바로 끌어 쓸 수 있음. 날아오는·뒤집히는 카드는 마우스로 못 고름 (`select_card()` 는 그대로).
- 덱 뭉치 장수 글자 = 실제 덱 장수 + 아직 출발 안 한 장 수. 덱이 0 이면 뒷면 숨김.
- 손패 주인이 바뀌면 기존 노드는 바로 지우고 새 손패는 모두 날아옴. 쓴·버린 카드는 바로 사라짐.
- 씬(.tscn)은 손으로 쓰지 않는다. 쓰기 직전마다 `tasklist | grep -i godot` 로 에디터가 꺼져 있는지 확인. 테스트는 복사본(`scratchpad/run_tests.sh`).
- 모든 새 스크립트·공개 함수·@export 에 한국어 `##` 주석.

## Review Focus

- 날아오는 중에 카드를 써서 손패가 줄어듦 → 날아오는 카드는 새 자리로 계속 날아가고, 노드 순서 = 손패 순서 유지 (Task 3 테스트).
- 같은 카드 2장(타격 ×2) 중 하나를 씀 → 남은 한 장은 날아오지 않고 그대로 (Task 2 짝짓기 테스트).
- 손패가 손패 폭보다 넓음 (10장 이상) → 카드가 겹치되 영역 밖으로 안 나감 (Task 2 배치 테스트).
- 날아오는 중 전투 끝·화면 닫힘 → 오류 없음 (Tween 은 카드 노드에 묶어 노드와 함께 사라지게, Task 3).
- 연출 씬 재생 중 뽑은 카드 → 연출이 끝나고 다시 그릴 때 날아옴 (기존 다시 그리기 규칙 그대로, 확인만).

---

### Task 1: 씬 — 손패 Control·카드 뒷면·덱 뭉치

**Files:**
- Modify: `Scenes/ui/battle_screen/battle_screen.tscn` (헤드리스 스크립트로), `Scenes/ui/card_view/card_view.tscn`, `Scripts/ui/card_view.gd`
- Create (scratchpad, 커밋 안 함): 씬 고치는 헤드리스 스크립트
- Test: `tests/ui/test_card_view.gd`

**Interfaces:**
- Produces: `CardView.set_face_down(on: bool) -> void`, `CardView.is_face_down() -> bool`; 씬 노드 `%Back`(CardView, Panel, 전체 덮음, 기본 숨김), `%Hand`(Control), `%DeckPile`(Control, 왼쪽 아래 — BottomLeft 위쪽), `%DeckPile` 안 뒷면 Panel 3장(조금씩 어긋남, 이름 `Back0..2`) + 기존 `%DeckLabel` 을 DeckPile 안으로 옮김.

- [ ] **Step 1: 실패하는 테스트** — `test_face_down_toggles_back`: 새 CardView 는 `is_face_down()` false·`%Back` 숨김, `set_face_down(true)` 후 둘 다 true/보임, false 로 되돌림.
- [ ] **Step 2: 실행해서 실패 확인** — `GDIR=-gdir=res://tests/ui bash run_tests.sh -gselect=test_card_view` → `set_face_down` 없음으로 실패.
- [ ] **Step 3: 에디터 꺼짐 확인 후 헤드리스 스크립트로 씬 수정** — 백업을 scratchpad 에 복사. `Hand` 를 같은 이름·offset·`mouse_filter 2`·`unique_name_in_owner` 의 Control 로 교체(`replace_by`). DeckPile·Back 노드 추가(임시 뒷면: StyleBoxFlat 짙은 보라 바탕 + 밝은 테두리 + 가운데 "◆" Label). 백업과 diff 해 의도한 것만 바뀌었는지 확인 (uid 유지).
- [ ] **Step 4: `set_face_down`·`is_face_down` 구현** (`%Back.visible` 토글).
- [ ] **Step 5: 테스트 통과 확인** + 전체 테스트에서 HBoxContainer 타입에 기대던 곳(`@onready var _hand: HBoxContainer`)을 Control 로 바꿈.
- [ ] **Step 6: 커밋** `feat: card back, deck pile and free-layout hand node`

### Task 2: HandLayout — 배치·짝짓기 계산

**Files:**
- Create: `Scripts/ui/hand_layout.gd`
- Test: `tests/ui/test_hand_layout.gd`

**Interfaces:**
- Produces:
  - `HandLayout.xs(count: int, card_w: float, width: float, gap: float) -> Array[float]` — 카드 왼쪽 x 목록. 전체 폭 `count*card_w + (count-1)*gap` 이 width 이하면 가운데 정렬·간격 gap, 넘으면 간격을 `(width - card_w)/(count-1) - card_w` 로 줄여(음수 = 겹침) 0 ~ width 에 딱 맞춤.
  - `HandLayout.match(old: Array, new: Array) -> Array[int]` — new 의 각 칸에 짝지은 old 번호(없으면 −1). old 를 앞에서부터 한 번만 훑음: new[i] 마다 지금 위치부터 같은 값을 찾으면 짝, 찾은 다음 칸으로 이동, 못 찾으면 −1 (위치 그대로).

- [ ] **Step 1: 실패하는 테스트**
  - `test_xs_centered_with_gap`: `xs(3, 100, 1160, 8)` == `[422.0, 530.0, 638.0]`
  - `test_xs_overlap_when_too_wide`: `xs(12, 200, 1160, 8)` 첫 값 0, 마지막 값 960, 간격 일정
  - `test_xs_single_and_empty`: `xs(1, 200, 1160, 8)` == `[480.0]`, `xs(0, …)` == `[]`
  - `test_match_keeps_order_and_duplicates`: old `[a, b, a]`, new `[a, a, c]` → `[0, 2, -1]`
  - `test_match_removed_card`: old `[a, b, c]`, new `[a, c]` → `[0, 2]`
  - `test_match_all_new`: old `[]`, new `[a, b]` → `[-1, -1]`
- [ ] **Step 2: 실행해서 실패 확인** (`HandLayout` 없음)
- [ ] **Step 3: 구현** (static, RefCounted)
- [ ] **Step 4: 통과 확인**
- [ ] **Step 5: 커밋** `feat: hand layout and card matching helpers`

### Task 3: BattleScreen — 짝지어 다시 그리기·미끄러짐·드로우 비행

**Files:**
- Modify: `Scripts/ui/battle_screen.gd` (`_draw_hand`, `_update_hand_lift`, `_hand_index_under`, `_on_card_input`, 덱 장수 표시, @export 6개)
- Test: `tests/ui/test_battle_screen_draw.gd` (새), 기존 손패 테스트가 날아오는 중 카드에 걸리면 그 파일의 `_screen` 도우미에서 `draw_fly_time = 0.0`

**Interfaces:**
- Consumes: `HandLayout.xs`, `HandLayout.match`, `CardView.set_face_down`
- Produces: `BattleScreen.is_card_flying(i: int) -> bool` (날아오거나 뒤집히는 중), `BattleScreen.deck_count_shown() -> int`. `draw_fly_time <= 0` 이면 비행 없이 바로 제자리·앞면 (테스트·끄기용).

- [ ] **Step 1: 실패하는 테스트** (`draw_fly_time` 기본값으로)
  - `test_turn_start_cards_fly_face_down`: 화면을 열자마자 손패 노드 수 = 손패 장수, 마지막 카드는 `is_card_flying` true·`is_face_down` true.
  - `test_cards_land_face_up_within_a_second`: `await wait_seconds(1.0)` 뒤 모든 카드 날지 않음·앞면, 각 카드 x = `HandLayout.xs` 값(오차 1).
  - `test_flying_card_ignores_mouse`: 날아오는 카드 위 좌표로 `_hand_index_under` → −1.
  - `test_deck_count_counts_unlaunched`: 열자마자 `deck_count_shown()` > 실제 덱 장수, 1초 뒤 같음.
  - `test_playing_a_card_keeps_other_nodes`: 1초 뒤 카드 노드들 기억 → 한 장 사용 → 남은 노드는 같은 객체(순서 유지), 새로 날아오는 것 없음.
  - `test_duplicate_card_play_keeps_twin`: 같은 CardData 2장 중 하나 사용 → 남은 한 장 노드 그대로, 날지 않음.
  - `test_new_owner_replaces_all_nodes`: 차례 끝 → 다음 아군 차례면 이전 노드는 모두 사라지고 새 노드는 날아옴.
  - `test_closing_while_flying_is_safe`: 연 직후 `queue_free` → 프레임 몇 개 기다려도 오류 없음.
- [ ] **Step 2: 실행해서 실패 확인**
- [ ] **Step 3: 구현**
  - 노드마다 손패 원래 카드(`CardData`)를 기억(메타 또는 Dictionary) → `HandLayout.match` 로 짝지음; 짝 없는 옛 노드는 바로 free, 새 카드는 노드 생성 + 비행 등록; 짝지은 노드는 `set_card`·`show_amount`·`set_dimmed` 만 다시. 노드 순서를 손패 순서로 `move_child`. 손패 주인이 바뀌면 옛 노드 전부 free.
  - 카드 입력은 번호 대신 노드로 묶고 누를 때 `get_index()` 로 번호를 얻음.
  - `_update_hand_lift`: 날지 않는 카드만 x 를 `xs` 목표로, y 는 기존 규칙으로 부드럽게 (`hand_rise_speed`).
  - 비행: 출발 시각 = 이번에 그린 새 카드 순서 × `draw_interval`. 출발 전엔 숨김, 출발 때 덱 뭉치 가운데에서 `draw_start_scale`·`draw_start_rotation`·뒷면으로 보이고 `draw_sound` 재생·덱 장수 −1 → `draw_fly_time` ease out 으로 지금 목표 자리(매 프레임 다시 계산 — 도중에 자리가 바뀌어도 따라감)·배율 1·0도 → `draw_flip_time` 동안 가로 배율 1→0, 앞면으로, 0→1. Tween 은 카드 노드의 `create_tween()` 으로 (노드와 함께 사라짐).
  - 덱 뭉치 글자 `"덱 %d"` = 실제 덱 + 미출발 장 수, 0 이면 뒷면 Panel 숨김.
- [ ] **Step 4: 새 테스트 + 전체 테스트 통과 확인**, 기존 손패 테스트 실패는 그 파일 `_screen` 에 `draw_fly_time = 0.0` 로만 고침 (테스트 의미를 바꾸지 않음).
- [ ] **Step 5: 직접 실행 확인** — 복사본에서 전투 화면을 열어 스크린샷 몇 장(헤드리스가 아닌 창 모드 짧게) 또는 사용자에게 F6 확인 요청.
- [ ] **Step 6: 문서** — `docs/progress.md` 한 줄, `CLAUDE.md` 카드 절에 드로우 연출 한 줄. 커밋 `feat: draw animation - cards fly from the deck pile and flip in hand`
