# 상태 아이콘 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 전투 상태 패널의 상태 글자 줄을 아이콘 칸(그림 또는 임시 색 네모+첫 글자, 오른쪽 아래 수치) + 마우스 올리면 뜨는 설명 툴팁으로 바꾼다.

**Architecture:** 아이콘 한 칸 = `status_icon.tscn`(Control, `_make_custom_tooltip` 으로 `status_tooltip.tscn` 을 그 순간 만들어 돌려줌). 툴팁 내용 = 데이터 설명 + 그 유닛의 지금 상태 인스턴스 `notes`. 행(`unit_status_row`)은 상태 수만큼 아이콘 씬을 instantiate 해 HFlowContainer 에 넣는다.

**Tech Stack:** Godot 4.7.2, GDScript, GUT 9.7.1, Godot AI MCP

**Spec:** `docs/superpowers/specs/2026-12-02-status-icons-design.md`

## Global Constraints

- 브랜치 `feat/buff-statuses` 에서 이어서 (사용자: 버프 상태 브랜치에서).
- 씬(.tscn)은 Godot 이 저장: 에디터가 켜져 있으면 **Godot AI MCP** 로 노드를 만들고, 꺼져 있으면 프로젝트 복사본에서 헤드리스(`--editor`) 스크립트로 만든 뒤 옮긴다. 손으로 .tscn 을 쓰지 않는다. 에디터가 켜져 있을 때 바깥에서 `res://` 의 .tscn/.tres 를 쓰지 않는다.
- 스크립트 `Scripts/ui/`, 씬 `Scenes/ui/battle_screen/`, 테스트 `tests/ui/`. 비테스트 스크립트에 한국어 `##` 주석.
- 임시 색 (분류): 버프 `Color(0.27, 0.47, 0.85)`, 디버프 `Color(0.8, 0.27, 0.27)`, 패시브 `Color(0.45, 0.45, 0.5)`. 칸 크기 32×32.
- 툴팁 모양 = 카드 키워드 툴팁(`card_view.tscn` 의 `StyleBoxFlat_xf3ra`: 흰 바탕, 테두리 `Color(0.863,0.851,0.89)`, 모서리 8, 여백 10 / 제목 `Color(0.69,0.4,0.102)` 13pt / 본문 `Color(0.114,0.106,0.141)` 12pt, 최소 폭 200, autowrap).
- 테스트: 복사본에서 GUT (`<scratchpad>/run_tests.sh res://tests/ui/<file>.gd`, 전체는 `full_check.sh` — 기존 `test_shrine_garden.gd` 실패 3개는 원래 있던 것).
- 커밋 끝: `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. 연출 중 `show_state` 스냅숏에 있는 상태가 이미 유닛에서 사라졌을 때 마우스를 올려도 오류 없이 데이터 설명만 나온다 → Task 1 `test_tooltip_without_live_instance`.
2. 상태가 자주 바뀌어 `refresh` 가 반복돼도 아이콘이 쌓이지 않는다 (지난 칸 정리) → Task 2 `test_row_rebuilds_icons_without_leftovers`.
3. 수치를 쓰지 않는 상태는 숫자가 없다, 수치 0 패시브는 칸이 없다 → Task 2 `test_status_row_hides_empty_passive`, Task 1 `test_stack_number_hidden_without_stacks`.
4. 설명이 비어 있는 상태(예: 탈진 데이터가 생기면)도 제목만으로 툴팁이 뜬다 → Task 1 `test_tooltip_with_empty_description`.
5. 이름이 빈 상태는 첫 글자 자리에 id 첫 글자 → Task 1 `test_fallback_letter_uses_id_when_name_empty`.

---

### Task 1: 아이콘 칸·툴팁 씬과 데이터 칸

**Files:**
- Modify: `Scripts/statuses/status_data.gd` (`@export_group("표시")` + `icon: Texture2D`, 전투 이펙트 그룹 앞)
- Modify: `Scripts/battle/status_instance.gd` (`notes: PackedStringArray` — 추가 설명 줄, 예: 혈안의 고른 본능)
- Create: `Scripts/ui/status_icon.gd` (`class_name StatusIcon extends Control`), `Scenes/ui/battle_screen/status_icon.tscn`
- Create: `Scenes/ui/battle_screen/status_tooltip.tscn` (스크립트 없음)
- Test: `tests/ui/test_status_icon.gd`

**Interfaces:**
- Produces:
  - `StatusIcon.set_status(data: StatusData, stacks: int, owner: BattleUnit = null) -> void`
  - `StatusIcon._make_custom_tooltip(_for_text: String) -> Object` — 그 순간 `status_tooltip.tscn` 을 만들어 `%Title` = `"이름 수치"`(수치를 안 쓰면 이름만), `%Body` = description(비면 숨김), `%Notes` = owner 의 지금 인스턴스(`owner.get_status(data.id)`)의 notes 를 줄바꿈으로(없으면 숨김)
  - `StatusIcon.fallback_color(tag: int) -> Color` (static)
- 씬 노드 (unique name): status_icon.tscn 루트 Control(32×32, `mouse_filter` STOP, `tooltip_text` 은 set_status 가 이름으로 채움 — 비면 Godot 이 툴팁을 안 띄움) → `%Fallback` ColorRect(전체) / `%Letter` Label(가운데, 16pt) / `%Picture` TextureRect(전체, expand, keep aspect, texture_filter Nearest) / `%Stacks` Label(오른쪽 아래, 12pt, 외곽선 검정 4). 자식은 전부 `mouse_filter` IGNORE.
  status_tooltip.tscn 루트 PanelContainer(위 스타일) → VBoxContainer → `%Title`, `%Body`, `%Notes` Label

- [ ] **Step 1: 실패 테스트** `tests/ui/test_status_icon.gd` (씬을 instantiate 해 `add_child_autofree`)

```gdscript
func test_icon_shows_texture_when_set():          # data.icon = PlaceholderTexture2D → %Picture.visible, not %Fallback.visible
func test_fallback_color_and_letter():             # icon 없음, DEBUFF, "취약" → %Fallback.visible, %Fallback.color == fallback_color(DEBUFF) == Color(0.8,0.27,0.27), %Letter.text == "취"
func test_fallback_letter_uses_id_when_name_empty(): # display_name "" id "weak" → %Letter.text == "W"
func test_stack_number_hidden_without_stacks():    # uses_stacks false → not %Stacks.visible; uses_stacks true, 3 → %Stacks.text == "3"
func test_tooltip_built_on_hover_with_notes():     # owner 에 상태 붙이고 set_status 뒤 inst.notes.append("본능: 송곳니") → _make_custom_tooltip("") 의 %Title == "출혈 3", %Body == 설명, %Notes 에 "본능: 송곳니"
func test_tooltip_without_live_instance():         # owner 에 그 상태가 없음 → 툴팁 생성, %Notes 숨김
func test_tooltip_with_empty_description():        # description "" → %Body 숨김, %Title 있음
```

- [ ] **Step 2: 복사본에서 FAIL 확인** (씬·클래스 없음)
- [ ] **Step 3: 스크립트 구현** (`status_data.gd`, `status_instance.gd`, `status_icon.gd`) — 툴팁 씬은 `preload` 하지 않고 `load` (씬이 Step 4 에 생김)
- [ ] **Step 4: 씬 두 개를 Godot 이 저장** (MCP 또는 헤드리스 — Global Constraints). `status_icon.tscn` 루트에 `status_icon.gd` 연결
- [ ] **Step 5: `test_status_icon.gd` → PASS**
- [ ] **Step 6: 커밋** `feat: status icon and tooltip scenes; StatusData.icon, StatusInstance.notes`

---

### Task 2: 상태 줄을 아이콘 묶음으로

**Files:**
- Modify: `Scenes/ui/battle_screen/unit_status_row.tscn` — `%Statuses` Label 을 지우고 같은 자리에 `%StatusIcons` HFlowContainer(가로·세로 간격 4) (Godot 이 저장)
- Modify: `Scripts/ui/unit_status_row.gd` — `_render` 가 `%StatusIcons` 의 자식을 모두 지우고(`queue_free` 전에 `remove_child`) 보일 상태마다 `status_icon.tscn` instantiate → `set_status(data, stacks, unit)`
- Test: `tests/ui/test_battle_parts.gd` (기존 두 테스트를 아이콘 기준으로 고침 + 새 테스트)

**Interfaces:**
- Consumes: `StatusIcon.set_status` (Task 1)
- Produces: `%StatusIcons` (HFlowContainer), 자식 = `StatusIcon`

- [ ] **Step 1: 실패 테스트** (test_battle_parts.gd)

```gdscript
func test_status_row_shows_hp_and_statuses():        # 기존: 출혈 3 → %StatusIcons 자식 1개, StatusIcon, %Stacks.text == "3"
func test_status_row_hides_empty_passive():           # 기존: 핏방울 0 패시브 → %StatusIcons 자식 0개
func test_row_rebuilds_icons_without_leftovers():     # 상태 2개로 refresh 3번 → 자식 정확히 2개
func test_row_show_state_uses_snapshot():             # show_state({hp, block, stamina, statuses: [[출혈 data, 5]], alive}) → 아이콘 1개, %Stacks "5"
```

- [ ] **Step 2: FAIL 확인**
- [ ] **Step 3: 씬 수정 (Godot 저장) + 스크립트 수정**
- [ ] **Step 4: `test_battle_parts.gd` → PASS, 그다음 `full_check.sh` → 기존 3개 외 통과**
- [ ] **Step 5: 실행 확인** — F6 시험 전투(또는 `project_run`)에서 상태가 아이콘으로 보이고 마우스를 올리면 설명이 뜨는지 스크린샷 (에디터가 켜져 있으면 MCP `editor_screenshot`/`game_manage`)
- [ ] **Step 6: `docs/progress.md` 한 줄 + 커밋** `feat: status row shows status icons with hover descriptions`
