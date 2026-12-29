# 먹과 양피지 UI 구현 계획

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 승인된 시안(`6_보상과본능`)대로 게임 전체 UI 를 Godot 씬·테마로 다시 만든다.

**Architecture:** 화면마다 `.tscn` 노드로 배치하고 색·글꼴·버튼은 `Scenes/ui/ink_theme.tres` 하나, 공허의 먹은 `Scripts/ui/ink.gdshader` 하나로 그린다. 스크립트는 값을 채우고 누름을 처리하기만 한다. 규칙 코드(`Battle`, `BattleReward`, `StageRun`, `Shop`)는 바꾸지 않는다 (급 거르기만 더함).

**Tech Stack:** Godot 4.7.2 · GDScript · GUT 9.7.1 · 그림은 Python(Pillow) 스크립트로 만들어 `Art_src/ui/` 에 원본과 함께 둠

**Spec:** `docs/superpowers/specs/2026-12-30-ink-and-parchment-ui-design.md`

## Global Constraints

- 자리·크기는 3의 배수 (1920×1080 좌표, 도트 하나 = 3). UI 그림은 3배로 키운 PNG, Texture Filter = Nearest
- 글 크기는 24·30·36·45·54·78·102·198 만. 글꼴은 Galmuri7·Galmuri9·Galmuri11 Bold·Hahmlet Black
- 노드를 스크립트로 조립하지 않는다. 개수만큼 늘어나는 것만 씬을 instantiate
- 색·글꼴은 테마에. 스크립트가 바꿔야 하는 색은 `UiInk` 상수만
- 화면 글은 `i18n/ui.csv` 의 `UI_…` 키 (ko·en 둘 다 채움), 데이터 글은 `loc_*()`
- 모든 스크립트에 한국어 주석 (클래스·`@export`·공개 함수·시그널 `##`)
- 전투 장면(배경·칸·유닛·연출)과 칸 지도(`Scenes/ui/stage_map/`)의 모습은 바꾸지 않는다
- 씬·리소스는 Godot 이 저장한다 (손으로 텍스트 작성 금지). 원래 uid 유지
- `project.godot` 은 시험용으로 고친 줄(사용자 폴더 이름, MCP)을 빼고 커밋한다

## Review Focus

1. 아군 4명에 상태가 10개 넘게 걸림 → 줄이 `+N` 으로 접히고 격자 첫 행을 가리지 않는다 (Task 4)
2. 긴 이름·영어·가짜 긴 글 → 버튼과 줄 밖으로 나가지 않고 줄바꿈·줄임표 (Task 4·6·11, 마지막 Task 18 에서 전 화면)
3. 16:9 가 아닌 창(1920×1200, 2560×1080) → 먹과 나무판이 화면 끝까지 닿는다 (Task 1·5·10)
4. 화면 전환 중에 또 누름 → 두 번째 요청은 무시되고 장면은 한 번만 바뀐다 (Task 2)
5. 먹 움직임을 끔, 헤드리스, 일시정지 중 설정창 → 열리고 닫히는 동작이 그대로 끝난다 (Task 2·9)

---

### Task 1: 공통 부품 — 글꼴·색·테마·먹·그림

**Files:** Create `Art/fonts/galmuri/{galmuri7,galmuri9,galmuri11_bold}.ttf`+`OFL.txt`, `Art/fonts/hahmlet/{hahmlet_variable.ttf,hahmlet_black.tres,OFL.txt}`, `Scenes/ui/ink_theme.tres`, `Scripts/ui/ui_ink.gd`, `Scripts/ui/ink.gdshader`, `Art/ui/ink/**.png`, `Art_src/ui/**` · Modify `project.godot`(`shader_globals/ink_motion`, `gui/theme/custom`), 옛 모습을 유지하는 씬에 옛 테마 지정 · Test `tests/ui/test_ink_theme.gd`

**Interfaces — Produces:**
- `UiInk` 상수: `INK WHITE GREY TEXT2 LINE LAMP LAMP_LIGHT LAMP_DARK RED BLUE GREEN VIOLET GOOD BAD PAPER PAPER_TEXT ALLY_BACK ENEMY_BACK ATTACK SKILL SPECIAL`
- 테마 변형: `LampButton QuietButton SmallButton SegButton PaperButton` / `Small Strong Title45 Title54 Title78 Title102 Title198 PaperText PaperSmall PaperStrong PaperTitle45 PaperTitle54` / `AllyHpBar EnemyHpBar StaminaBar`
- 셰이더 값: `margin hole hole_b spread big small grain side_weight top_shape bottom_shape ink_color`, 전역 `ink_motion`

- [ ] 테스트: 테마에 위 변형이 모두 있고 글꼴 크기가 정해진 8가지 안에 있다 / 글꼴 4개의 `oversampling` 이 1/3, 안티앨리어싱 없음 / `UiInk` 색 = 테마 색 / 먹 셰이더가 정해진 값을 다 가진다
- [ ] 실패 확인 → 글꼴·그림·테마·셰이더를 만들고 통과
- [ ] 옛 테마가 필요한 씬(칸 지도는 이미 지정됨, 첫 원정 `story`·`village`, 연출 미리보기, 카드 갤러리)에 옛 테마를 직접 지정하고 전후 그림 비교
- [ ] 커밋

### Task 2: 화면 전환과 "먹 움직임"

**Files:** Create `Scenes/ui/screen_transition/screen_transition.tscn`, `Scripts/ui/screen_transition.gd` · Modify `Scripts/settings/game_settings.gd`, `Scripts/stage/stage_run.gd`, `Scripts/stage/expedition_story.gd`, `Scripts/cutscenes/cutscene.gd`, `Scripts/ui/title_screen.gd`, `Scripts/ui/office_screen.gd`, `project.godot`(autoload `ScreenTransition`) · Test `tests/ui/test_screen_transition.gd`, `tests/settings/`

**Interfaces — Produces:** `ScreenTransition.go(scene: PackedScene) -> void`, `go_file(path: String) -> void`, `busy: bool`, `instant: bool`(헤드리스면 처음부터 true), 시그널 `closed`·`opened` / `GameSettings.ink_motion: bool`, `set_ink_motion(on: bool)`

- [ ] 테스트: `instant` 면 `go` 뒤 바로 장면이 바뀜 / `busy` 동안 두 번째 `go` 는 무시 / 닫힘 → 바뀜 → 열림 순서 / `ink_motion` 저장·읽기·기본값 true, 끄면 전역 셰이더 값 0
- [ ] 구현: 닫힘 0.23초·열림 0.29초 애니메이션은 씬의 AnimationPlayer(`close open close_plain open_plain`). 입력은 전환 중 막음
- [ ] 통과 확인, 커밋

### Task 3: 상태 기호와 설명

**Files:** Modify `Scripts/statuses/status_data.gd`(+`icon_color`), `statuses/data/*.tres`(기호), `Scenes/ui/battle_screen/{status_icon,status_tooltip}.tscn` 과 스크립트 · Create `Art/ui/ink/status/*.png` · Test `tests/ui/test_status_icon.gd`

**Interfaces — Produces:** `StatusData.icon_color: Color`, `StatusIcon.set_status(data, count, owner)` 그대로, 밑줄 색 = `tag`(버프 `GOOD`/디버프 `BAD`/패시브 없음)

- [ ] 테스트: 그림 있는 상태는 그림+색, 없는 상태는 첫 글자 / 밑줄 색 / 칸에 보이는 모든 상태 데이터(`hidden` 제외)에 그림이 있다
- [ ] 구현·통과·커밋

### Task 4: 양옆 유닛 줄

**Files:** Modify `Scenes/ui/battle_screen/unit_status_row.tscn`·`Scripts/ui/unit_status_row.gd` · Create `Scenes/ui/battle_screen/unit_status_row_enemy.tscn`, `Scripts/ui/status_column.gd` · Test `tests/ui/test_status_column.gd`, `test_battle_parts.gd`

**Interfaces — Produces:** `StatusColumn.fold(needed: PackedInt32Array, line_height: int, base_height: int, gap: int, limit: int) -> PackedInt32Array`(가장 긴 줄부터 하나씩, 최소 1) · `UnitStatusRow.max_lines: int`, `opened: bool`, `needed_lines() -> int`, `preview(hp_after: int, stamina_after: int, block_gain: int)`, `clear_preview()`, `is_active: bool`

- [ ] 테스트: 3명 상태 0~5 → 안 접힘 / 4명 각 12개 → 합 ≤ limit, 각 줄 ≥ 1, `+N` = 안 보이는 수 / `+N` 에 올리면 그 줄만 펼침 / 방어도 0 이면 방패 숨김 / 미리 보기 숫자·색 / 쓰러진 아군은 남고 쓰러진 적 줄은 사라짐
- [ ] 구현·통과·커밋

### Task 5: 전투 화면의 위·아래·가장자리

**Files:** Modify `Scenes/ui/battle_screen/{battle_screen,turn_portrait,intent_icon,weather_icon,bag_panel,item_slot}.tscn`·`Scripts/ui/battle_screen.gd`·`garden_style.gd`·`village_style.gd` · Create `Scenes/ui/battle_screen/field_icon.tscn`+`Scripts/ui/field_icon.gd` · Test `tests/ui/test_battle_screen*.gd`, `test_shrine_garden.gd`

**Interfaces — Produces:** `FieldIcon.set_status(data: StatusData, count: int)`; 노드 `%FieldIcons %InkFrame %ActivePortrait %ActiveName %SpFlames`; `BattleScreen.field_status_list() -> Array[StatusData]`

- [ ] 테스트: 결정·잠식·날씨는 위에만, 유닛 줄에는 없음 / 먹 두께가 잠식에 따라 늘되 격자 첫·끝 행 칸 사각형과 겹치지 않음(배경 8개 전부) / `차례 종료` 는 쓸 카드가 없을 때 등불색 / 스타일 스크립트가 테마를 덮어쓰지 않음(`add_theme_*` 호출 없음)
- [ ] 구현: `garden_style`/`village_style` 은 유닛 그림·초상화·토큰만 남김
- [ ] 통과, 시안 01·02·04~10 과 나란히 비교, 커밋

### Task 6: 카드 시험판과 손패

**Files:** Modify `Scenes/ui/card_view/card_view.tscn`·`Scripts/ui/card_view.gd`, `battle_screen.gd`(손패 자리·올림) · Test `tests/ui/test_card_view.gd`

**Interfaces — Produces:** `CardView.compact: bool`(손패 = 이름과 큰 수치만, 올리면 전체), 기존 `set_card/show_amount/set_dimmed/set_face_down` 유지

- [ ] 테스트: 비용 불꽃 = `sp` / 종류 색 / 큰 수치 = 결과값 / 접힌 모습에서 설명 숨김 / 긴 설명은 카드가 위로 길어짐
- [ ] 구현·비교(01·04·25)·커밋

### Task 7: 본능 고르기

**Files:** Modify `instinct_card.tscn`·`.gd`, `battle_screen.tscn`·`.gd` · Test 기존 본능 테스트

- [ ] 테스트: 고르는 동안 행위자는 자기 칸 그대로, 먹 구멍 가운데 = 행위자 그림 가운데(칸 12곳) / 제목 아래 "혈안 N단계" 줄과 이미 깨운 본능 목록
- [ ] 구현·비교(11~14)·커밋

### Task 8: 보상

**Files:** Create `Scenes/ui/battle_screen/reward_panel.tscn`+`Scripts/ui/reward_panel.gd`, `reward_row.tscn`+`reward_row.gd` · Modify `battle_screen.tscn`·`.gd` · Test `tests/ui/test_reward_panel.gd`, 기존 보상 테스트

**Interfaces — Produces:** `RewardPanel.open(reward: BattleReward, won: bool)`, 시그널 `closed` `card_claimed(card, owner)`; 규칙은 `BattleReward` 의 `claim_*`·`swap_item`

- [ ] 테스트: 열리자마자 아무것도 안 받음 / 줄 클릭으로만 받음 / 카드 줄 → 3장 → 고름 → 줄 사라짐, 넘어가면 남음 / 가방 가득 → 바꾸기 / 줄 8개 → 굴림 / `계속` 은 언제든
- [ ] 구현·비교(15~21)·커밋

### Task 9: 시작화면과 설정

**Files:** Modify `Scenes/ui/title_screen/*`, `Scenes/ui/settings_panel/settings_panel.tscn` 과 스크립트 · Test `test_title_screen.gd`, `test_settings_panel.gd`

- [ ] 테스트: 음량 줄이 씬 노드(`%MusicVolume %EffectsVolume`)이고 값이 저장됨 / `%InkMotion` / 전투 일시정지 중 열고 닫기 / 언어 줄은 타이틀에만
- [ ] 구현·비교(28·29)·커밋

### Task 10: 사무소 방과 보드 틀

**Files:** Modify `office_screen.tscn`·`office_room.tscn`·`office_panel.tscn`·`office_prop` 과 스크립트 · Test `test_office_screen.gd`, `test_first_expedition.gd`

- [ ] 테스트: 물건 이름표·첫 원정 버튼·직원이 씬 노드 / 패널 열고 닫기·숫자키 그대로 / 보드가 화면 비율에 맞게 끝까지
- [ ] 구현·비교(30)·커밋

### Task 11: 의뢰 게시판

**Files:** Modify `requests_board.tscn`·`request_card.tscn` 과 스크립트 · Test `test_requests_board.gd`

- [ ] 테스트: 고르기·수락 도장·잠긴 의뢰는 못 고름·탭/보기/정렬·쪽 넘김 / 긴 제목 줄바꿈
- [ ] 구현·비교(31·32)·커밋

### Task 12: 공허 지도

**Files:** Modify `void_map.tscn`·`.gd` · Test `test_void_map.gd`

- [ ] 테스트: 수락한 의뢰만 핀 / 근교·수도 탭 / 진입 버튼은 고른 뒤에만
- [ ] 구현(코드로 만들던 버튼을 씬으로)·비교(33)·커밋

### Task 13: 급·사원 명부·덱 보기

**Files:** Modify `unit_data.gd`, `card_data.gd`, 카드·유닛 `.tres`(임시값), `battle_screen.gd`·`shop.gd`(거르기) · Create `Scripts/battle/unit_grade.gd`, `Scenes/ui/office_screen/{roster,roster_photo,deck_view,deck_card,locked_card}.tscn`과 스크립트, `entities/roster.tres`(명부에 나올 사람) · Test `tests/data/test_unit_grade.gd`, `tests/ui/test_roster.gd`, `test_deck_view.gd`

**Interfaces — Produces:** `UnitGrade.Rank{TRAINEE,FIFTH,FOURTH,THIRD,SECOND,FIRST,KNIGHT}`, `UnitGrade.loc_name(rank) -> String`, `UnitData.grade`, `CardData.unlock_grade`, `UnitGrade.is_open(card, unit) -> bool`, `RosterData.units: Array[UnitData]`

- [ ] 테스트: 보상·상점 후보에 안 열린 카드가 없음 / 급 0 카드는 늘 열림 / 카드 가져오기가 `unlock_grade` 를 덮지 않음 / 명부 26명 쪽 넘김·급 거르기 / 덱 보기 = 시작 덱(장수)·사용 가능·잠김
- [ ] 구현·비교(22~26)·커밋

### Task 14: 일지

**Files:** Modify `story_list.tscn`·`story_row.tscn` 과 스크립트 · Create `Scripts/ui/swipe_row.gd` · Test `tests/ui/test_swipe_row.gd`

**Interfaces — Produces:** `SwipeRow`(좌우 끌기·휠·화살표, `page_changed`)

- [ ] 테스트: 끌어 놓으면 가까운 칸에 멈춤 / 처음·끝에서 더 안 감 / 끌다가 놓은 것은 클릭이 아님
- [ ] 구현·비교(27)·커밋

### Task 15: 이벤트·짐·휴식·정화

**Files:** Modify `room_screen.tscn`·`.gd` · Test `tests/ui`·`tests/stage` 의 방 테스트

- [ ] 구현(종류마다 장면·먹 구멍을 씬 노드로)·비교(35·36·39)·커밋

### Task 16: 상점과 카드 강화

**Files:** Modify `Scenes/ui/shop_screen/*`·`shop_screen.gd` · Test `test_shop_screen.gd`

- [ ] 테스트: 모자란 조각이면 값이 빨갛고 못 누름 / 산 자리는 빈 고리 / 강화 = 고르기 → 전후 비교 → 확정
- [ ] 구현·비교(37·38)·커밋

### Task 17: 대화와 컷신 버튼

**Files:** Modify `speech_bubble.tscn`, `cutscene_controls.tscn`, `cutscene_theme.tres` · Test `test_speech_bubble.gd`, `test_cutscene.gd`

- [ ] 구현·비교(40)·커밋

### Task 18: 마무리

- [ ] 안 쓰는 그림·스타일·키 지우기 (참조 0 확인한 것만)
- [ ] 전 화면을 1920×1080·1600×900·1280×720·1920×1200·2560×1080 과 가짜 긴 글로 찍어 확인
- [ ] 전체 테스트, 에디터에서 씬 열어 확인
- [ ] `docs/progress.md`·`CLAUDE.md` 갱신, 코드 리뷰, 커밋
