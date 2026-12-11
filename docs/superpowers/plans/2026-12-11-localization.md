# 게임 전체 번역 (2부) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 타이틀 설정 창에서 English 를 고르면 게임의 모든 플레이어용 글(데이터 글·화면 글자)이 영어로, 영어가 없는 글은 한국어로 보이게 하고, 영어 화면에서 글이 넘치지 않게 손본다.

**Architecture:** 데이터 글은 리소스 안의 `Dictionary[String, String]` 묶음 칸(`*_loc`)과 `Loc.pick` 으로 지금 언어를 고른다. 화면 글자는 Godot 번역 키(`i18n/ui.csv`, `tr`). 기존 `_ko`/`_en`·단일 글 칸은 "새 칸 추가 → Godot 로 옮겨 담기 → 옛 칸 삭제" 세 단계로 바꿔 데이터를 잃지 않는다.

**Tech Stack:** Godot 4.7.2, GDScript, GUT 9.7.1, Godot 번역(CSV)

**Spec:** `docs/superpowers/specs/2026-12-11-localization-design.md` (1부 `2026-12-11-cutscene-dialogue-design.md` 구현이 끝난 상태에서 시작)

## Global Constraints
- 1부 계획(`2026-12-11-cutscene-dialogue.md`)의 Global Constraints 전부 (폴더 규칙, 씬은 MCP, 스크립트 리소스 .tres 는 에디터 끈 상태에서 Godot 저장, 테스트는 복사본, 한국어 `##` 주석)
- 묶음 칸 이름은 `<옛 이름>_loc` 이 아니라 **`name_loc`·`description_loc` 등 `_loc` 로 끝나는 새 이름** (옛 칸과 타입이 달라 같은 이름을 쓸 수 없음 — 스펙의 `name`/`description` 을 이렇게 정함). 화면 코드는 칸을 직접 읽지 않고 `loc_name()`·`loc_description()` 같은 함수로
- 언어 코드: `ko`, `en`. fallback `ko`. `Loc.pick` 은 locale 전체(`en_US`) → 앞 2글자(`en`) → `ko` → `""`
- 화면 글자 키: `UI_<화면>_<무엇>` 대문자. 숫자 자리 하나는 `%d`/`%s`, 둘 이상이면 `{name}` + `String.format`
- 번역하지 않음: `push_warning`/`push_error`, `##` 주석, `@export_enum` 이름, 에디터 독·플러그인 글
- 영어가 없는 데이터(상태·본능·유닛·의뢰)에 실제 영어를 넣지 않는다. 화면 글자(`ui.csv`)의 `en` 은 이 작업에서 채운다 (화면 글자는 우리가 쓰는 글이라 — 사용자 확인 대상, 아래 Handoff)
- 웹 카드 에디터는 바꾸지 않는다. zip 모양 `{"ko":…, "en":…}` 유지. 왕복 보장은 카드·키워드·장비

## Review Focus
1. 변환 전후로 글이 사라짐 (특히 빈 `name_en`, 여러 줄 설명, 의뢰 목표 목록) → 변환 스크립트가 파일별 ko/en 글을 비교해 하나라도 다르면 저장하지 않음 (Task 3 `test_migration_preserves_text` + 실행 로그 대조)
2. zip 에 `en` 키가 아예 없거나 `ko`/`en` 외 언어가 있음 → 가져오기가 있는 것만 담고 다른 언어도 그대로 (Task 4 `test_import_keeps_extra_locale`, `test_import_missing_en`)
3. 코드가 `tr("UI_…")` 로 쓰는 키가 `ui.csv` 에 없음 → 화면에 키가 보임 (Task 5 `test_all_used_keys_exist` 스캔 테스트, 모든 화면 Task 에서 계속 통과)
4. 숫자 자리가 든 번역에서 `en` 쪽 자리 표시가 빠짐/개수 다름 → `%` 오류로 멈춤 (Task 5 `test_placeholders_match`)
5. 정렬 기준이 이름인 곳(의뢰 제목 순)이 영어에서 한국어 순서로 정렬됨 → 지금 언어 글로 정렬 (Task 3 `test_title_sort_uses_locale`)

---

### Task 1: Loc 도우미

**Files:** Create `Scripts/util/loc.gd`; Test `tests/util/test_loc.gd`

**Interfaces:**
- Produces: `class_name Loc extends RefCounted`
  - `static func pick(texts: Dictionary) -> String`
  - `static func pick_list(items: Array) -> PackedStringArray` (각 원소가 묶음인 목록 → 지금 언어 글 목록)
  - `static func make(ko: String, en: String = "") -> Dictionary` (빈 칸은 넣지 않음 — `{"ko": ko}` 또는 둘 다)
  - `static var pseudo := false` — 켜면 지금 locale 이 `ko` 가 아니고 그 언어 글이 없을 때 한국어 대신 `"⟦" + "Lorem ipsum…"(한국어 글자 수 × 2 길이) + "⟧"` 를 돌려준다 (Task 9 넘침 확인용. 실행 인자 `--loc-pseudo` 가 있으면 `GameSettings._ready` 가 켬)

- [ ] **Step 1: 실패하는 테스트**: `test_pick_current_locale` (en → "Defend"), `test_pick_region_locale` (`en_US` → "Defend"), `test_pick_falls_back_to_ko` (`{"ko":"방어"}` + en → "방어"), `test_pick_blank_counts_as_missing` (`{"ko":"방어","en":""}` → "방어"), `test_pick_empty` (`{}` → ""), `test_make_skips_blank`, `test_pseudo_fills_missing` (pseudo + en + `{"ko":"방어"}` → "⟦" 로 시작, 길이 ≥ 4), `test_pseudo_off_in_ko`. 각 테스트 끝에 `TranslationServer.set_locale("ko")`, `Loc.pseudo = false`
- [ ] **Step 2: FAIL** → **Step 3: 구현** → **Step 4: PASS**
- [ ] **Step 5: 커밋** `feat: Loc helper for per-language text`

### Task 2: 데이터 스크립트에 묶음 칸 추가 (옛 칸 유지)

**Files:** Modify `Scripts/cards/card_data.gd`, `Scripts/cards/keyword_data.gd`, `Scripts/statuses/equipment_data.gd`, `Scripts/items/consumable_data.gd`, `Scripts/statuses/status_data.gd`, `Scripts/instincts/instinct_data.gd`, `Scripts/battle/unit_data.gd`, `Scripts/requests/request_data.gd`, `Scripts/cards/effects/level_step.gd` (+ 빌더가 찾은 플레이어용 글 칸: `shop_data.gd` 등); Test `tests/data/test_loc_fields.gd`

**Interfaces:**
- Produces (모두 `@export var …: Dictionary[String, String] = {}`, 목록은 `Array[Dictionary]`):
  - Card/Keyword/Equipment/Consumable/Status/Instinct: `name_loc`, `description_loc` + `loc_name() -> String`, `loc_description() -> String`
  - UnitData: `name_loc` + `loc_name()`
  - RequestData: `title_loc`, `client_loc`, `quote_loc`, `rank_loc`, `region_loc`, `enemies_loc`, `reward_text_loc`, `objectives_loc: Array[Dictionary]` + `loc_title()`, `loc_client()`, `loc_quote()`, `loc_rank()`, `loc_region()`, `loc_enemies()`, `loc_reward_text()`, `loc_objectives() -> PackedStringArray`
  - LevelStep: `line_loc` + `loc_line()`
- 이 Task 에서는 옛 칸을 지우지 않는다. 함수는 새 칸만 본다

- [ ] **Step 1: 실패하는 테스트**: 리소스 종류마다 `new()` 후 묶음을 넣고 ko/en 에서 함수 결과 확인 (예 `test_card_loc_name`, `test_request_loc_objectives`)
- [ ] **Step 2: FAIL** → **Step 3: 구현** → **Step 4: PASS** (기존 테스트도 그대로 통과)
- [ ] **Step 5: 커밋** `feat: per-language text fields on data resources`

### Task 3: 옛 칸 → 묶음 칸 옮겨 담기

**Files:** Create `addons/card_importer/tools/migrate_loc.gd` (한 번짜리 `SceneTree` 스크립트, 실행 뒤 Task 4 에서 지움); 대상 `.tres` 전부 (`cards/`, `statuses/`, `items/`, `instincts/`, `entities/units/`, `requests/`); Test `tests/data/test_loc_migration.gd`

**Interfaces:**
- Produces: `static func migrate(res: Resource) -> bool` (옮겨 담을 게 있었으면 true) — 옮기는 표:
  - Card/Keyword: `name_ko`+`name_en` → `name_loc`, `description_ko`+`description_en` → `description_loc`
  - Equipment/Consumable: `display_name`+`name_en` → `name_loc`, `description_ko`+`description_en` → `description_loc`
  - Status/Instinct: `display_name` → `name_loc.ko`, `description` → `description_loc.ko`
  - Unit: `display_name` → `name_loc.ko`
  - Request: `title`·`quote`·`rank`·`region`·`enemies`·`reward_text` → `*_loc.ko`, `client_ko`+`client_en` → `client_loc`, `objectives[i]` → `objectives_loc[i] = {"ko": …}`
  - LevelStep(서브 리소스 포함 — LevelUpEffect.steps 안): `line` → `line_loc.ko`
  - 빈 글은 넣지 않음 (`Loc.make`)
- 실행: 에디터를 끈 상태, 먼저 복사본에서 → 파일별 로그(경로, 옮긴 칸 수) → `_process` 3번째 프레임에 `ResourceSaver.save` → 다시 읽어 옛 칸과 새 칸 글이 같은지 비교, 다르면 실패 출력 → 같으면 원본 프로젝트에서 같은 실행

- [ ] **Step 1: 실패하는 테스트**: `test_migration_preserves_text` (옛 칸을 채운 Card·Request·Status·LevelStep 을 만들어 migrate → 새 칸 글이 옛 칸과 같음, 빈 en 은 키 없음), `test_migrate_twice_is_noop`, `test_title_sort_uses_locale` (requests_board 의 제목 정렬이 `loc_title()` 기준 — en 에서 영어 제목 순)
- [ ] **Step 2: FAIL** → **Step 3: 구현** (requests_board 정렬도 `loc_title()` 로)
- [ ] **Step 4: PASS** → 복사본에서 실행·비교 로그 확인 → 원본에서 실행 → `git diff --stat` 로 대상 `.tres` 만 바뀐 것 확인
- [ ] **Step 5: 커밋** `chore: migrate data text into per-language fields`

### Task 4: 옛 칸 지우기 + 화면·가져오기·내보내기를 새 칸으로

**Files:** Modify Task 2 의 데이터 스크립트(옛 칸 삭제), 옛 칸을 읽는 모든 곳 (`Scripts/ui/*.gd` 의 card_view·card_gallery·instinct_card·item_slot·shop_screen·status_icon·turn_portrait·unit_status_row·battle_screen·request_card·requests_board 등, `Scripts/performances/performance_preview.gd`, `Scripts/battle/status_instance.gd` notes), `addons/card_importer/card_importer.gd`·`equipment_importer.gd`·`consumable_importer.gd`·`card_exporter.gd`, 관련 테스트(옛 칸 참조 약 186곳); Delete `addons/card_importer/tools/migrate_loc.gd`; 저장된 `.tres` 를 에디터 끈 상태에서 다시 저장해 옛 칸 줄 제거; Test `tests/cards/test_card_importer.gd`·`test_card_exporter.gd`·`test_equipment_importer.gd`·`test_consumable_importer.gd`

**Interfaces:**
- Consumes: Task 2 의 `loc_*()` 함수, `Loc.make`
- Produces: 가져오기 = zip 의 `name`/`description` 사전을 **그대로** `name_loc`/`description_loc` 에 (문자열이 아닌 값·빈 값은 뺌, `ko`·`en` 외 언어도 유지). 내보내기 = 묶음을 `{"ko": …, "en": …}` 로 (없는 언어는 `""` — 웹 에디터가 받는 모양)

- [ ] **Step 1: 실패하는 테스트**: `test_import_fills_loc` (zip name `{"ko":"방어","en":"Defend"}` → `name_loc`), `test_import_keeps_extra_locale` (`"ja"` 유지), `test_import_missing_en` (`{"ko":"방어"}` → en 키 없음), `test_round_trip_keeps_en` (가져오기 → 내보내기 JSON 의 en 같음, 카드·키워드·장비), 기존 테스트의 옛 칸 참조를 새 칸으로
- [ ] **Step 2: FAIL** → **Step 3: 구현** (화면 코드의 `c.name_ko` → `c.loc_name()` 등, `"이름 없음"` 같은 대체 글은 Task 5 이후 키로)
- [ ] **Step 4: PASS** (전체 테스트) + `grep -rn "name_ko\|name_en\|description_ko\|description_en\|client_ko\|client_en" Scripts addons/card_importer tests` 결과 0 (웹 zip 키 문자열 `"ko"`/`"en"` 은 제외)
- [ ] **Step 5: 실행 확인**: 타이틀 → English → 카드 갤러리·전투 손패의 카드 이름이 영어(있는 카드), 상태 툴팁은 한국어. **커밋** `refactor: data text read through Loc, importer keeps locales`

### Task 5: 화면 글자 표 + 키 검사 테스트

**Files:** Create `i18n/ui.csv` (`keys,_memo,ko,en`), `project.godot` 번역 목록에 등록; Test `tests/i18n/test_ui_keys.gd`

**Interfaces:**
- Produces: 키 검사 테스트 (이후 Task 6~8 이 키를 늘릴 때마다 통과해야 함)
  - `test_all_used_keys_exist`: `Scripts/` 의 `tr("UI_…")`·`tr(&"UI_…")` 와 `Scenes/` .tscn 의 `text = "UI_…"`·`tooltip_text`·`placeholder_text` 키를 정규식으로 모아 → 전부 `ui.csv` 에 있음
  - `test_ko_never_blank`: 모든 줄의 `ko` 가 비어 있지 않음
  - `test_placeholders_match`: 줄마다 `ko`·`en`(비어 있지 않으면)의 `%d`/`%s`/`{이름}` 자리 개수·종류가 같음
  - `test_no_hangul_in_player_text(dir)`: 지정 폴더의 .gd 에서 따옴표 안 한글 리터럴 중 `push_warning`/`push_error`/`##`/`#` 줄이 아닌 것 → 화면 Task 가 끝난 파일 목록(`DONE_FILES` 상수)에 대해서만 0 이어야 함 (Task 6~8 이 목록에 파일을 더함)
- [ ] **Step 1: 테스트 작성 (빈 표에서 PASS — 아직 키를 쓰는 곳이 없음)** → `ui.csv` 머리글만 → **Step 2: PASS 확인** → **Step 3: 커밋** `test: ui translation key checks`

### Task 6: 화면 글자 — 타이틀·설정·사무소·의뢰 게시판·공허 지도

**Files:** Scenes `title_screen`, `main_menu_item`, `settings_panel`, `office_screen`, `office_panel`, `rail_menu_item`, `requests_board`, `request_card`, `void_map` (.tscn 글 → 키, MCP); Scripts 같은 이름 .gd (+ `request_data.gd` 의 정렬·종류 이름 상수 → 키); `i18n/ui.csv` 에 줄 추가 (`ko` = 지금 글 그대로, `en` = 영어); `DONE_FILES` 에 이 .gd 들
- 규칙: 씬의 고정 글 = 키를 `text` 에 (Control 자동 번역). 코드가 만드는 글 = `tr("UI_…")`, 숫자 있으면 `tr(…) % n`. 설정 창 언어 이름("한국어"/"English")은 번역하지 않음 (1부)
- [ ] **Step 1**: 화면별로 키로 바꾸고 표에 줄 추가 → **Step 2**: Task 5 테스트 + 해당 화면 기존 테스트(test_title_screen·test_settings_panel·test_office_screen·test_requests_board·test_void_map) PASS (테스트가 한국어 글을 비교하던 곳은 `tr(키)` 비교로) → **Step 3**: 실행해서 ko/en 둘 다 확인 → **Step 4: 커밋** `feat: translate title, office and request screens`

### Task 7: 화면 글자 — 스테이지 지도·상점·방·카드 갤러리·가방·컷신 밖 공용 UI

**Files:** `stage_map`, `stage_node_view`, `shop_screen`, `shop_card_offer`, `shop_item_offer`, `room_screen`, `card_gallery`, `card_view`, `bag_panel`, `item_slot`, `notice_label`, `consumable_line.gd`(효과 줄 글), `stage_run.gd`·`shop_data.gd` 의 플레이어용 글, 카드 분류 이름(공격/스킬/특수/적 전용)
- Task 6 과 같은 규칙·단계. 테스트: test_stage_map·test_shop_screen·test_room_screen·test_card_gallery·test_card_view·test_bag_panel·test_consumable_data
- [ ] **Step 1~3** (Task 6 과 같음) → **Step 4: 커밋** `feat: translate map, shop, room, gallery and bag`

### Task 8: 화면 글자 — 전투 화면

**Files:** `battle_screen.tscn`·`.gd` (결과 창·보상 줄·차례 끝내기·알림·본능 고르기·묘지·덱 뭉치 등), `status_icon`, `status_tooltip`, `turn_portrait`, `unit_status_row`, `instinct_card`, `unit_token`(예고), 전투 로직의 플레이어용 글(`battle.gd`·`battle_card_play.gd` 의 사용 불가 이유 등 화면에 나오는 것)
- Task 6 과 같은 규칙·단계. 테스트: test_battle_screen*·test_status_icon·test_instinct_pick_overlay·test_enemy_intent_view
- [ ] **Step 1~3** → **Step 4: 커밋** `feat: translate battle screen`

### Task 9: 영어 화면 넘침 손보기

**Files:** 넘치는 곳이 나온 씬들 (MCP), 필요하면 테마(`office_theme.tres`·`void_theme.tres`)에 영어 글꼴 대체; 스크린샷 `docs/superpowers/screenshots/2026-12-11-localization/<화면>_{before,after}.png`
- 방법: `--loc-pseudo` 인자로 실행 + English → 데이터 글이 없는 곳도 긴 임시 글이 보임. 스펙의 화면 목록(타이틀·사무소·의뢰 게시판·공허 지도·스테이지 지도·전투(손패·카드·상태 툴팁·가방·보상·결과·본능 고르기)·상점·방·카드 갤러리·설정 창·컷신 말풍선)을 차례로 띄워 넘침·잘림을 찾고, 자동 줄바꿈·`text_overrun_behavior`·글자 크기 자동 축소·칸 크기로 고친다. 한국어 화면이 깨지지 않았는지도 같이 확인
- [ ] **Step 1**: 화면별 before 스크린샷 + 넘침 목록 → **Step 2**: 고치기 → **Step 3**: after 스크린샷(en·ko) + 전체 테스트 PASS → **Step 4: 커밋** `fix: english text fits on all screens`

### Task 10: 문서

**Files:** `docs/progress.md`, `CLAUDE.md` (데이터 글 = `*_loc` 묶음 + `loc_*()`, 화면 글자 = `ui.csv` 키 규칙, 카드 가져오기가 언어를 그대로 담음, 새 화면 글은 키로 쓸 것, `--loc-pseudo`)
- [ ] **Step 1: 갱신** → **Step 2: 커밋** `docs: localization`

## Handoff 메모
- 화면 글자 영어(`ui.csv` 의 `en`)는 구현하면서 채운다 — 사용자가 검토할 대상
