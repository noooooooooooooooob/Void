# 적 행동 예고 (인텐트) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 라운드 시작에 적의 카드를 미리 정해 머리 위 아이콘으로 띄우고, 호버하면 카드 정보와 지금 대상을 보여 주며, 차례에는 그 카드를 지금 대상에게 쓴다 (없으면 취소).

**Architecture:** 전투 로직(`RefCounted`)에 예고 칸 `BattleUnit.intents: Array[EnemyIntent]` 를 두고, `Battle.start_round` 가 채우고, `EnemyAI.run_turn` 이 꺼내 쓴다. 대상은 `Battle.intent_origin` 이 볼 때마다 계산한다 (근접 = 지금 규칙, 원거리 = 기억한 대상이 무효면 그 자리에서 다시 고름). 화면은 `UnitToken` 의 아이콘 줄과 전투 화면의 카드 정보 창으로 이것을 읽기만 한다.

**Tech Stack:** Godot 4.7.2, GDScript, GUT 9.7.1

**Spec:** `docs/superpowers/specs/2026-12-08-enemy-intent-design.md`

## Global Constraints
- 게임 스크립트는 `Scripts/<기능>/`, 씬은 `Scenes/<기능>/`, 그림은 `Art/`. 파일·폴더 snake_case, 노드 PascalCase.
- 테스트 외 모든 스크립트에 한국어 주석 (클래스 맨 위 `##`, 공개 함수·`@export`·시그널 위 `##`).
- 노드는 씬(.tscn)으로. 스크립트에서 `new()`/`add_child()` 조립 금지 — 예고 개수만큼 반복 생성하는 아이콘만 틀 씬을 instantiate.
- 에디터가 켜져 있으면 바깥에서 `res://` 의 `.tscn`/`.tres`/폴더를 쓰지 않는다 — Godot AI MCP 로 씬 편집, 안 되면 에디터 끈 상태에서 Godot 이 저장.
- 테스트는 프로젝트 **복사본**에서 (MCP 플러그인 `godot_ai`·autoload `_mcp_game_helper` 끄고, `--log-file` 따로):
  `Godot_v4.7.2-stable_win64_console.exe --headless --path <복사본> --import` 후
  `... --headless --path <복사본> -s res://addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit`
- "못 쓰면 한 장 더 뽑기" 규칙은 없앤다. 예고 카드에는 카드 대체를 적용하지 않는다. `CARD_DRAWN` 은 라운드 시작에 덱에서 꺼낼 때만.

## Review Focus
1. 일반 적의 덱이 비었을 때 라운드 시작 예고 — 버린 더미를 섞어 채운다 (드로우 페이즈 규칙). → Task 1 테스트
2. 행동 횟수 2 인 적 — 예고 2개, 첫 차례에 첫 예고, 둘째 차례에 둘째 예고. → Task 2 테스트
3. 원거리 예고 대상이 은신·죽음으로 무효 → 다른 아군을 다시 고르고, 대상이 유효한 동안엔 몇 번 물어도 같은 대상. → Task 2 테스트
4. 적이 자기 차례 전에 죽음 — 남은 예고가 사라져 화면에서 아이콘이 없어짐. → Task 1 테스트
5. 근접 예고인데 같은 행 아군이 모두 빠짐 → 행동 취소, 다른 카드를 뽑지 않음. → Task 2 테스트

---

### Task 1: 예고 데이터와 라운드 시작 예고 만들기

**Files:**
- Create: `Scripts/battle/enemy_intent.gd`
- Modify: `Scripts/battle/battle_unit.gd` (변수 추가), `Scripts/battle/battle_deck.gd` (`take_card`), `Scripts/battle/enemy_ai.gd` (`make_intents`), `Scripts/battle/battle.gd` (`start_round`, `_on_unit_died`)
- Test: `tests/battle/test_enemy_intent.gd`

**Interfaces:**
- Produces:
  - `class_name EnemyIntent extends RefCounted` — `var card: CardData`, `var target: BattleUnit` (원거리만 기억, 그 밖엔 null)
  - `BattleUnit.intents: Array[EnemyIntent]` (맨 앞 = 다음 차례에 쓸 예고)
  - `BattleDeck.take_card(u: BattleUnit) -> CardData` — 일반 적: 덱 맨 앞 1장을 꺼냄(덱이 비면 버린 더미를 섞어 채움, 개전 규칙 포함), 보스: 순서상 다음 카드(`boss_index` 증가). 손패에 넣지 않음. 꺼냈으면 `CARD_DRAWN` 발행. 없으면 null
  - `EnemyAI.make_intents(u: BattleUnit) -> void` — 남은 예고 카드를 버린 더미로 보낸 뒤 `u.speed_rolls.size()` 개를 새로 만든다. 원거리 카드면 `pick_ranged_target(u)` 를 `target` 에
  - `Battle.discard_intents(u: BattleUnit) -> void` — 남은 예고 카드를 버린 더미로, `intents` 비움

- [ ] **Step 1: 실패하는 테스트** (`tests/battle/test_enemy_intent.gd`, 픽스처는 `tests/battle/test_enemy_ai.gd` 의 `_card`·`_setup` 방식 복사)
  - `test_round_start_makes_one_intent_per_action`: `start_battle()` 뒤 `foe.intents.size() == foe.speed_rolls.size()`, `foe.hand.is_empty()`
  - `test_intent_card_leaves_deck`: 덱 2장 → 예고 후 `foe.deck.size() == 1`, 예고 카드는 deck·hand·discard 어디에도 없음
  - `test_intent_draw_reshuffles_empty_deck`: `foe.deck` 비우고 `foe.discard` 에 1장 → `battle.start_round()` 뒤 예고 1개, discard 비어 있음
  - `test_boss_intent_follows_order`: 보스 덱 [A, B] → 첫 예고 A, `boss_index == 1`
  - `test_ranged_intent_remembers_target`: 원거리 카드 → `foe.intents[0].target == hero`; 근접 카드 → `target == null`
  - `test_card_drawn_emitted_on_intent`: `CARD_DRAWN` 구독 → 예고 1개당 1번
  - `test_leftover_intents_discarded_on_new_round`: 차례를 안 쓰고 `battle.start_round()` 다시 → 이전 예고 카드가 discard 에
  - `test_intents_cleared_on_death`: 적 HP 를 0 으로 만드는 피해 → `foe.intents.is_empty()`
  - `test_allies_have_no_intents`: `hero.intents.is_empty()`

- [ ] **Step 2: 실행해 실패 확인** — Expected: `EnemyIntent`/`intents` 없음 에러

- [ ] **Step 3: 구현**
  - `Battle.start_round`: `turn_order.start_round(...)` 뒤, `ROUND_START` 발행 **전**에 살아 있는 적 편 유닛마다 `enemy_ai.make_intents(u)`.
  - `_on_unit_died`: `discard_intents(u)`.
  - `BattleDeck.draw` 의 섞기 부분을 `take_card` 와 같이 쓰도록 한 함수로 뽑아도 됨 (중복 금지).
  - `enemy_ai.gd` 맨 위 규칙 주석을 새 규칙으로 고친다 (예고, 한 장 더 없음).

- [ ] **Step 4: 실행해 통과 확인** — 새 테스트 PASS. (기존 `test_enemy_ai.gd` 는 Task 2 에서 고치므로 여기서 깨져도 됨 — 깨진 이름을 기록)

- [ ] **Step 5: Commit** — `feat: enemy intents drawn at round start`

---

### Task 2: 지금 대상 계산과 예고대로 행동하기

**Files:**
- Modify: `Scripts/battle/battle.gd` (`intent_origin`, `intent_targets`, `begin_turn`), `Scripts/battle/enemy_ai.gd` (`run_turn`, `_try_play` 정리), `Scripts/battle/battle_card_play.gd` (`effective_card`), `tests/battle/test_enemy_ai.gd`, `CLAUDE.md` ("적 행동" 줄)
- Test: `tests/battle/test_enemy_intent.gd`, `tests/battle/test_enemy_ai.gd`

**Interfaces:**
- Consumes: Task 1 의 `EnemyIntent`, `BattleUnit.intents`, `discard_intents`
- Produces:
  - `Battle.intent_origin(u: BattleUnit, intent: EnemyIntent) -> BattleUnit` — 근접: `melee_target(u)` / 원거리: `intent.target` 이 살아 있고 `ranged_candidates(아군 편)` 에 있으면 그대로, 아니면 `enemy_ai.pick_ranged_target(u)` 로 다시 골라 `intent.target` 에 저장하고 반환 / 아군·자신: `u`. 대상이 없으면 null
  - `Battle.intent_targets(u: BattleUnit, intent: EnemyIntent) -> Array[BattleUnit]` — origin 이 null 이면 빈 배열, 아니면 `area_targets(origin, intent.card.area)`

- [ ] **Step 1: 실패하는 테스트**
  - `test_intent.gd`:
    - `test_ranged_target_stays_while_valid`: 아군 2명, `intent_origin` 10번 호출 → 모두 같은 유닛
    - `test_ranged_target_repicked_when_stealthed`: 기억한 대상에 은신 상태 부여 → `intent_origin` 이 다른 아군, `intent.target` 도 그 아군
    - `test_ranged_target_repicked_when_dead`: 기억한 대상 사망 → 살아 있는 다른 아군
    - `test_melee_origin_is_live`: 예고 뒤 맨 앞 아군을 다른 행으로 `force_move` → `intent_origin` 이 새 맨 앞 (행이 비면 null)
    - `test_intent_targets_include_area`: 원거리 + `area = [Vector2i(0,0), Vector2i(0,1)]` → 대상과 아래 칸 아군 둘
  - `test_enemy_ai.gd` (새 규칙으로 교체):
    - `test_enemy_plays_drawn_card` 유지 (예고 카드를 씀, 차례 뒤 hand 비고 discard 에 그 카드)
    - `test_enemy_draws_one_more_when_unplayable` → `test_enemy_cancels_when_no_target`: 근접 예고, 같은 행에 아군 없음 → `played == []`, 덱 장수 그대로(더 뽑지 않음), 그 카드는 discard
    - `test_enemy_skips_when_extra_card_also_unplayable`·`test_enemy_extra_draw_does_not_reshuffle` 삭제 (규칙 없어짐)
    - `test_enemy_uses_intents_in_order`: 행동 횟수 2, 예고 [A, B] → 첫 `run_enemy_turn` 에 A, 둘째에 B
    - `test_ranged_hits_repicked_target`: 기억한 대상 사망 후 차례 → 남은 아군이 맞음
    - `test_enemy_ignores_card_replacement`: 대체 상태(`replacements`)를 가진 적 → 원래 카드가 쓰임

- [ ] **Step 2: 실행해 실패 확인**

- [ ] **Step 3: 구현**
  - `Battle.begin_turn`: 적 편이면 드로우 대신 `intents` 맨 앞을 꺼내 손패에 넣는다 (이벤트 없음). 예고가 없으면 손패 비움 그대로. 아군은 지금과 같음. `draw_boss_card` 는 이제 쓰는 곳이 없으면 지운다.
  - `EnemyAI.run_turn`: `begin_turn` **전에** `intents[0]` 을 잡아 두고, 차례 시작 뒤 `battle.intent_origin(u, intent)` 로 대상 → `can_play == ""` 면 `play_card`, 아니면 아무것도 안 함. `end_turn` 은 그대로 (손패의 못 쓴 카드는 거기서 버려짐).
  - `BattleCardPlay.effective_card`: 적 편 유닛이면 `card` 그대로 반환 (설계: 예고 카드엔 대체 없음).
  - CLAUDE.md "스탯" 절의 "적 행동: 뽑은 카드를 못 쓰면 한 장 더…" 줄을 새 규칙 한 줄로 바꾼다 (예고·실시간 대상·취소, 2026-12-08, 설계 경로).

- [ ] **Step 4: 전체 테스트 실행** — Expected: 모두 PASS (`tests/battle/test_turn_flow.gd`·`test_battle_session.gd` 등 적 드로우를 가정한 테스트가 깨지면 새 규칙에 맞게 고친다)

- [ ] **Step 5: Commit** — `feat: enemies act on their intents with live targets`

---

### Task 3: 아이콘 종류 판별

**Files:**
- Modify: `Scripts/battle/enemy_intent.gd`
- Test: `tests/battle/test_enemy_intent.gd`

**Interfaces:**
- Produces: `enum Kind { ATTACK, DEFEND, MOVE, OTHER }`, `static func kind_of(card: CardData) -> Kind` (EnemyIntent 안)

- [ ] **Step 1: 실패하는 테스트**
  - `DamageEffect` 있음 → ATTACK (방어도와 같이 있어도 ATTACK)
  - `RepeatEffect`/`ConditionalEffect` 의 `effects` 안의 `DamageEffect` → ATTACK
  - `BlockEffect` 만 → DEFEND
  - `PullEffect` 만 → MOVE
  - `HealEffect` 만 / 효과 없음 → OTHER

- [ ] **Step 2: 실패 확인 → Step 3: 구현** (판별 순서 ATTACK > DEFEND > MOVE > OTHER, 묶음 효과는 `effects` 를 재귀로 펼침) **→ Step 4: 통과 확인**

- [ ] **Step 5: Commit** — `feat: intent icon kind from card effects`

---

### Task 4: 머리 위 아이콘과 호버 카드 정보·대상 강조

**Files:**
- Create: `Art/ui/intent/intent_attack.png`, `intent_defend.png`, `intent_move.png`, `intent_other.png` (임시 16×16 픽셀 그림, Aseprite MCP 등으로), `Scenes/ui/battle_screen/intent_icon.tscn` + `Scripts/ui/intent_icon.gd`
- Modify: `Scenes/ui/battle_screen/unit_token.tscn` (머리 위 `IntentRow` HBoxContainer, 그림 위 가운데), `Scripts/ui/unit_token.gd`, `Scenes/ui/battle_screen/battle_screen.tscn` (호버 카드 정보용 `IntentCard` — `card_view.tscn` 인스턴스, `top_level`, 처음엔 숨김, 마우스 무시), `Scripts/ui/battle_screen.gd`, `Scripts/battle/battle_session.gd`

**Interfaces:**
- Consumes: `BattleUnit.intents`, `Battle.intent_origin`/`intent_targets`, `EnemyIntent.kind_of`, `CardView.set_card`/`show_amount`
- Produces:
  - `IntentIcon` (Control): `@export var icons: Array[Texture2D]` (Kind 순서), `func set_intent(unit: BattleUnit, intent: EnemyIntent) -> void`, 시그널 `hovered(unit: BattleUnit, intent: EnemyIntent)`, `unhovered()`
  - `UnitToken`: `signal intent_hovered(unit, intent)`, `signal intent_unhovered()`; `refresh()` 가 `unit.intents` 개수만큼 아이콘을 맞춘다 (모자라면 instantiate, 남으면 지움)
  - `BattleSession.card_preview_for(who: BattleUnit, card: CardData) -> int` — 지금 `card_preview` 의 몸통을 옮기고, `card_preview` 는 이것을 부름

- [ ] **Step 1: 아이콘 그림 4장과 `intent_icon.tscn`** (TextureRect, Nearest 필터, `mouse_filter` STOP)
- [ ] **Step 2: `unit_token.tscn` 에 `IntentRow`, `UnitToken.refresh` 에서 아이콘 맞추기** — 아군·죽은 유닛은 비움. 연출 중(`show_state`)엔 건드리지 않음
- [ ] **Step 3: 전투 화면 호버**: `intent_hovered` → `IntentCard.set_card(intent.card)`, `show_amount(session.card_preview_for(unit, intent.card))`, 위치 = 마우스 오른쪽(화면 밖이면 왼쪽으로), 보이기 + `intent_targets` 의 토큰 `set_highlight(true)`·`_draw_marks(그 목록, null)`. `intent_unhovered` → 숨기고 강조를 지금 카드 조준 상태로 되돌림(`_refresh` 다시 부름). 화면이 `changed` 로 다시 그릴 때 호버 중이면 대상도 다시 계산
- [ ] **Step 4: F6 로 전투 씬 실행 확인**
  - 적 머리 위에 아이콘, 행동 2회 적은 2개
  - 호버 → 마우스 오른쪽에 카드, 대상 강조. 떼면 사라짐
  - 아군을 옮기면 근접 예고 호버 대상이 바뀜
  - 적 차례가 지나면 그 아이콘이 빠짐, 새 라운드에 다시 채워짐
- [ ] **Step 5: `docs/progress.md` 완료 표에 한 줄 + 마지막 갱신 날짜, CLAUDE.md "카드" 절에 예고 화면 한 줄 (설계 경로)**
- [ ] **Step 6: 전체 테스트 다시 실행 (PASS) 후 Commit** — `feat: enemy intent icons with hover card and targets`
