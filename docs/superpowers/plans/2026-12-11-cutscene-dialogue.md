# 말풍선 컷신·대사 다국어 (1부) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 게임 화면 안에서 캐릭터가 움직이고 머리 위 말풍선으로 대사가 나오는 컷신(씬 1 고아원)을 만들고, 대사를 CSV + Godot 번역으로 한국어/영어로 보여 준다.

**Architecture:** 컷신 = 씬 하나 (`Cutscene` 루트 + AnimationPlayer `play`). 타임라인 Call Method 키 `say(key)` 가 `DialogueTable`(원본 CSV 의 `_speaker`·`_expression` 읽기)과 `SpeakerData`(이름 키·일러스트)로 `SpeechBubble` 을 띄우고 AnimationPlayer 를 멈춘다. 대사·이름 글은 `tr(key)` (Godot CSV 번역). 언어는 `GameSettings.locale` + 타이틀 설정 창의 언어 줄.

**Tech Stack:** Godot 4.7.2, GDScript, GUT 9.7.1, Godot 번역(CSV 가져오기)

**Spec:** `docs/superpowers/specs/2026-12-11-cutscene-dialogue-design.md`

## Global Constraints
- 게임 스크립트는 `Scripts/<기능>/`, 씬은 `Scenes/<기능>/`, 데이터 `.tres` 는 기능 폴더 (`dialogue/`). 파일 이름 snake_case
- 노드·UI 는 씬(.tscn)에서 만든다. 스크립트에서 노드 조립 금지 (말풍선은 씬 하나를 instantiate). 테스트 코드는 예외
- 에디터가 켜져 있으면 바깥에서 `res://` 의 .tscn/.tres 를 쓰지 않는다. 씬은 Godot AI MCP 로, 스크립트 리소스 .tres(`SpeakerData`)는 에디터를 끈 상태에서 Godot 헤드리스로 저장 (`_process` 3번째 프레임에 저장 — uid 유지)
- 테스트는 프로젝트 **복사본**에서 실행 (godot_ai 플러그인·`_mcp_game_helper` autoload 끄고 `--log-file` 따로):
  `Godot_v4.7.2-stable_win64_console.exe --headless --path <복사본> --import` → `... -s res://addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit`
- 모든 스크립트(테스트 제외)에 한국어 `##` 주석 (클래스·export·공개 함수·시그널)
- 대사 CSV 형식: 첫 열 `keys`, 연출 열 `_speaker`·`_expression`·`_memo`, 언어 열 `ko`·`en`. UTF-8. 이름 키 표 `dialogue/names.csv` (`keys | ko | en`)
- 프로젝트 기본 언어 `ko`, fallback `ko`. 언어 목록: `ko` "한국어", `en` "English"
- 언어 줄은 **타이틀에서 연 설정 창에만** 보인다. 컷신 도중에는 설정 창 없음
- 스킵·자동 진행·로그·선택지 없음. 걷기 그림 없음 → idle 로 위치만 이동

## Review Focus
1. 대사에 쉼표·따옴표·줄바꿈이 든 CSV 줄 → 글이 잘리지 않고 그대로 (Task 3 테스트 `test_quoted_comma_and_newline`)
2. 표에 없는 키로 `say` → 컷신이 멈춰 버리지 않고 경고 후 다음으로 진행 가능 (Task 6 `test_unknown_key_warns_and_continues`)
3. 지금 언어 칸이 빈 줄 → 한국어가 보이고 경고 (Task 3 `test_is_blank`, Task 6 `test_blank_locale_warns`)
4. 글자가 찍히는 중 클릭 연타 → 줄 끝 보기와 다음 줄이 한 번의 클릭에 같이 일어나지 않음 (Task 5 `test_skip_then_advance_needs_two_inputs`)
5. 화자가 화면 가장자리에 있음 → 말풍선이 화면 밖으로 나가지 않음 (Task 5 `test_clamp_into_screen`)

---

### Task 1: 언어 설정 (GameSettings.locale)

**Files:**
- Modify: `Scripts/settings/game_settings.gd`
- Test: `tests/settings/test_game_settings.gd`

**Interfaces:**
- Produces: `GameSettings.locale: String` (기본 `""` = 저장된 값 없음, 프로젝트 기본 사용), `GameSettings.set_locale(code: String) -> void` (적용 `TranslationServer.set_locale` → 저장 → `locale_changed`), `signal locale_changed`, `const LANGUAGES := [["ko", "한국어"], ["en", "English"]]`. cfg 섹션 `"language"`, 키 `"locale"`

- [ ] **Step 1: 실패하는 테스트**
```gdscript
func test_set_locale_saves_and_applies():
	var g := _settings()
	g.set_locale("en")
	var cfg := ConfigFile.new()
	assert_eq(cfg.load(PATH), OK)
	assert_eq(cfg.get_value("language", "locale"), "en")
	assert_eq(TranslationServer.get_locale().substr(0, 2), "en")
	TranslationServer.set_locale("ko")

func test_load_settings_reads_locale():
	_settings().set_locale("en")
	var g := _settings()
	assert_true(g.load_settings())
	assert_eq(g.locale, "en")
	TranslationServer.set_locale("ko")

func test_locale_kept_when_display_saved():
	var g := _settings()
	g.set_locale("en")
	g.set_mode(DisplaySettings.Mode.FULLSCREEN)
	var cfg := ConfigFile.new(); cfg.load(PATH)
	assert_eq(cfg.get_value("language", "locale"), "en")
	TranslationServer.set_locale("ko")

func test_locale_changed_emitted():
	var g := _settings()
	watch_signals(g)
	g.set_locale("en")
	assert_signal_emitted(g, "locale_changed")
	TranslationServer.set_locale("ko")
```
- [ ] **Step 2: 실행 → FAIL** (`set_locale` 없음)
- [ ] **Step 3: 구현.** `load_settings` 가 `language/locale` 도 읽고, `_ready` 에서 `locale` 이 비어 있지 않으면 `TranslationServer.set_locale(locale)` (창 적용 `apply()` 의 에디터·헤드리스 건너뛰기와 무관하게 항상). `save_settings` 가 섹션을 같이 쓴다
- [ ] **Step 4: 실행 → PASS** (기존 test_game_settings 전부 포함)
- [ ] **Step 5: 커밋** `feat: language setting in GameSettings`

### Task 2: 타이틀 설정 창의 언어 줄

**Files:**
- Modify: `Scenes/ui/settings_panel/settings_panel.tscn` (MCP: 기존 줄과 같은 모양의 `LanguageRow` HBox + Label "언어" + OptionButton `%LanguageOption`)
- Modify: `Scripts/ui/settings_panel.gd`
- Modify: `Scenes/ui/title_screen/title_screen.tscn` (SettingsPanel 인스턴스의 `show_language = true`, MCP)
- Test: `tests/ui/test_settings_panel.gd`

**Interfaces:**
- Consumes: `GameSettings.LANGUAGES`, `GameSettings.set_locale`, `GameSettings.locale`
- Produces: `SettingsPanel.show_language: bool` (@export, 기본 false). false 면 `%LanguageRow` 숨김

- [ ] **Step 1: 실패하는 테스트**
```gdscript
func test_language_row_hidden_by_default():
	var p := _panel()   # 기존 헬퍼, show_language 기본
	p.open()
	assert_false(p.get_node("%LanguageRow").visible)

func test_language_row_lists_languages_when_enabled():
	var p := _panel(); p.show_language = true
	p.open()
	var opt: OptionButton = p.get_node("%LanguageOption")
	assert_true(p.get_node("%LanguageRow").visible)
	assert_eq(opt.item_count, 2)
	assert_eq(opt.get_item_text(1), "English")
```
(언어를 고르면 `GameSettings.set_locale` 를 부르는지는 테스트 GameSettings 경로를 바꿔 확인: `opt.item_selected.emit(1)` → `GameSettings.locale == "en"`, 끝나면 `ko` 로 되돌림)
- [ ] **Step 2: FAIL 확인**
- [ ] **Step 3: 구현.** `_refresh` 에서 목록을 채우고 지금 locale(앞 2글자)에 맞는 줄 선택. 줄 이름은 각 언어 자기 이름 그대로 (번역하지 않음)
- [ ] **Step 4: PASS 확인** + 기존 settings_panel·title_screen 테스트
- [ ] **Step 5: 커밋** `feat: language option on the title settings panel`

### Task 3: 대사 표 읽기 (DialogueTable) + 프로젝트 번역 설정

**Files:**
- Create: `Scripts/cutscenes/dialogue_table.gd`
- Create: `dialogue/names.csv` (`keys,ko,en` — `NAME_HERO,주인공,Hero` / `NAME_KID_A,아이 A,Kid A` / `NAME_KID_B,아이 B,Kid B`)
- Modify: `project.godot` (에디터 끈 상태: `internationalization/locale/fallback="ko"`, `internationalization/locale/translations` 에 names 의 `.translation` 들 등록 — 프로젝트 설정 → 현지화 화면으로 해도 됨), `export_presets.cfg` 가 있으면 include_filter 에 `*.csv`
- Test: `tests/cutscenes/test_dialogue_table.gd`

**Interfaces:**
- Produces: `class_name DialogueTable extends RefCounted`
  - `static func load_csv(path: String) -> DialogueTable` (못 읽으면 `push_warning` + 빈 표)
  - `has_line(key: String) -> bool`, `speaker_of(key) -> String`, `expression_of(key) -> String` (없으면 `""`)
  - `is_blank(key: String, locale: String) -> bool` — 그 언어 열(locale 앞 2글자로도 찾음)이 없거나 빈 칸이면 true
- 열 위치는 첫 줄 머리글로 찾는다 (`FileAccess.get_csv_line`, 순서 무관). 첫 열 = 키

- [ ] **Step 1: 실패하는 테스트** (테스트가 `user://test_dialogue.csv` 를 써서 읽음 — res:// 에 테스트 CSV 를 두면 번역으로 가져와지므로)
```gdscript
const CSV := "keys,_speaker,_expression,_memo,ko,en\nS01_001,kid_a,,,안녕,Hi\nS01_002,hero,smile,,\"그래, \"\"좋아\"\"\n둘째 줄\",\nS01_003,hero,,,,\n"
func test_reads_speaker_and_expression():
	var t := _table(CSV)
	assert_eq(t.speaker_of("S01_001"), "kid_a")
	assert_eq(t.expression_of("S01_002"), "smile")
func test_quoted_comma_and_newline():
	var t := _table(CSV)
	assert_true(t.has_line("S01_003"))   # 앞 줄의 따옴표·줄바꿈이 줄을 깨지 않음
func test_is_blank():
	var t := _table(CSV)
	assert_false(t.is_blank("S01_001", "en"))
	assert_true(t.is_blank("S01_002", "en_US"))
	assert_true(t.is_blank("S01_003", "ko"))
func test_column_order_free():
	var t := _table("ko,keys,_speaker\n가,K1,hero\n")   # "keys" 머리글이 첫 열이 아니어도 그 열을 키로
	assert_eq(t.speaker_of("K1"), "hero")
func test_missing_file_is_empty():
	var t := DialogueTable.load_csv("user://nope.csv")
	assert_false(t.has_line("S01_001"))
```
- [ ] **Step 2: FAIL 확인**
- [ ] **Step 3: 구현** (`keys` 머리글이 없으면 첫 열을 키로)
- [ ] **Step 4: PASS 확인.** 그리고 복사본에서 `--import` 뒤 `names.ko.translation`·`names.en.translation` 이 생기는지, `TranslationServer.set_locale("en"); tr("NAME_HERO") == "Hero"`, `set_locale("ja")` 면 `"주인공"`(fallback) 인지 테스트 `test_names_translation` 로 확인
- [ ] **Step 5: 커밋** `feat: dialogue CSV table and translation setup`

### Task 4: 화자 (SpeakerData)

**Files:**
- Create: `Scripts/cutscenes/speaker_data.gd`
- Create (에디터 끈 상태, Godot 헤드리스 저장): `dialogue/speakers/hero.tres` (id `hero`, name_key `NAME_HERO`, portraits `{"": protagonist_illust.png}`), `kid_a.tres`, `kid_b.tres` (portraits 비움)
- Test: `tests/cutscenes/test_speaker_data.gd`

**Interfaces:**
- Produces: `class_name SpeakerData extends Resource` — `@export id: String`, `@export name_key: String`, `@export portraits: Dictionary[String, Texture2D]`
  - `has_portrait() -> bool` (portraits 가 비어 있지 않음)
  - `portrait_for(expression: String) -> Texture2D` (없는 표정 → `""` 키 → 그것도 없으면 아무 첫 그림 → 없으면 null)
  - `static func find(dir: String, id: String) -> SpeakerData` (`ResDir.tres_paths` 로 훑어 id 비교, 없으면 null)
  - 상수 `SpeakerData.DIR := "res://dialogue/speakers/"`

- [ ] **Step 1: 실패하는 테스트**: `test_no_portraits_means_plain`, `test_portrait_falls_back_to_default` (`{"": A, "smile": B}` → `portrait_for("angry") == A`, `portrait_for("smile") == B`), `test_find_by_id` (`find(DIR, "hero").name_key == "NAME_HERO"`, `find(DIR, "nobody") == null`)
- [ ] **Step 2: FAIL** → **Step 3: 구현 + .tres 3개 저장** → **Step 4: PASS**
- [ ] **Step 5: 커밋** `feat: SpeakerData with portraits`

### Task 5: 말풍선 (SpeechBubble)

**Files:**
- Create: `Scenes/ui/speech_bubble/speech_bubble.tscn` (MCP, 루트 Control `SpeechBubble`): 조연형 `%Plain`(이름표 `%PlainName` 상자 밖 왼쪽 위, 검은 상자 PanelContainer `%PlainBox` + Label `%PlainText` 자동 줄바꿈·최대 폭, 꼬리 TextureRect `%Tail`), 일러스트형 `%Portrait`(반투명 검은 띠 `%PortraitBox` + `%PortraitText`, TextureRect `%PortraitArt` 한쪽 끝, 이름표 `%PortraitName` 반대쪽 위), ▼ `%NextMark`(노란색). 글꼴 = 기존 테마 글꼴, Nearest
- Create: `Scripts/ui/speech_bubble.gd`
- Test: `tests/ui/test_speech_bubble.gd`

**Interfaces:**
- Produces: `class_name SpeechBubble extends Control`
  - `@export chars_per_second := 30.0`, `@export portrait_lead := 0.15` (일러스트가 먼저 뜨고 상자가 나오기까지 초), `@export screen_margin := 16.0`
  - `show_line(speaker_name: String, text: String, portrait: Texture2D, anchor: Vector2) -> void` — anchor = 화자 머리 위 화면 좌표. portrait 가 null 이면 조연형. 일러스트를 왼쪽에 둘지 = `anchor.x < 화면 폭 / 2`
  - `is_typing() -> bool`, `finish_typing() -> void` (줄 끝까지 바로 보여 줌, ▼ 표시)
  - `signal typing_finished`
  - `static func clamp_into(rect: Rect2, screen: Rect2, margin: float) -> Rect2` — rect 를 screen 안으로 민다
- 입력은 받지 않는다 (Cutscene 이 처리). 한 줄이 끝나면 숨기는 건 `hide()`

- [ ] **Step 1: 실패하는 테스트**
```gdscript
func test_plain_when_no_portrait():
	var b := _bubble(); b.show_line("아이 A", "안녕", null, Vector2(500, 300))
	assert_true(b.get_node("%Plain").visible); assert_false(b.get_node("%Portrait").visible)
func test_portrait_when_texture():
	var b := _bubble(); b.show_line("주인공", "안녕", _tex(), Vector2(500, 300))
	assert_true(b.get_node("%Portrait").visible)
func test_types_over_time():
	var b := _bubble(); b.chars_per_second = 10.0; b.show_line("A", "0123456789", null, Vector2(500, 300))
	await wait_seconds(0.35)
	assert_true(b.is_typing())
	assert_lt(b.get_node("%PlainText").visible_characters, 10)
func test_finish_typing_shows_all_and_mark():
	var b := _bubble(); b.show_line("A", "0123456789", null, Vector2(500, 300))
	b.finish_typing()
	assert_false(b.is_typing()); assert_true(b.get_node("%NextMark").visible)
func test_skip_then_advance_needs_two_inputs():
	# finish_typing 은 typing_finished 를 한 번만 보낸다 (Cutscene 이 이 신호로 "다음" 입력을 받기 시작)
	var b := _bubble(); watch_signals(b); b.show_line("A", "0123456789", null, Vector2(500, 300))
	b.finish_typing(); b.finish_typing()
	assert_signal_emit_count(b, "typing_finished", 1)
func test_clamp_into_screen():
	var r := SpeechBubble.clamp_into(Rect2(1900, -20, 200, 80), Rect2(0, 0, 1920, 1080), 16.0)
	assert_eq(r.position, Vector2(1704, 16))
```
- [ ] **Step 2: FAIL** → **Step 3: 씬(MCP) + 스크립트** → **Step 4: PASS**
- [ ] **Step 5: 커밋** `feat: speech bubble (plain and portrait)`

### Task 6: 컷신 재생기 (Cutscene, CutsceneActor)

**Files:**
- Create: `Scripts/cutscenes/cutscene.gd`, `Scripts/cutscenes/cutscene_actor.gd`
- Test: `tests/cutscenes/test_cutscene.gd` (테스트가 Cutscene·AnimationPlayer·Actor 노드를 코드로 조립 — 테스트 예외. 테스트용 CSV 는 `user://`)

**Interfaces:**
- Consumes: `DialogueTable`, `SpeakerData.find`, `SpeechBubble`
- Produces:
  - `class_name CutsceneActor extends Node2D` — `@export speaker_id: String`, `@export bubble_offset := Vector2(0, -150)` (발밑 → 머리 위, 화면 px), `head_screen_position() -> Vector2` (`get_global_transform_with_canvas() * bubble_offset`)
  - `class_name Cutscene extends Node2D` — `@export_file("*.csv") dialogue_csv: String`, `@export_file("*.tscn") next_scene: String`, `@export bubble_scene: PackedScene` (기본 speech_bubble.tscn), `@export speakers_dir := SpeakerData.DIR`, `const ANIM := &"play"`
  - `say(key: String) -> void` (타임라인 Call Method 키), `advance() -> void` (입력 하나 = 찍는 중이면 `finish_typing`, 다 찍혔으면 말풍선 닫고 재개), `is_waiting() -> bool`, `signal finished`
  - `_ready`: 표 읽기 → `%AnimationPlayer.play(ANIM)`. `_unhandled_input`: `ui_accept`·마우스 왼쪽 클릭 → `advance()` (말풍선이 있을 때만). 애니메이션 끝 → `finished` → `next_scene` 이 있으면 `change_scene_to_file`
  - 말풍선은 CanvasLayer 자식 `%BubbleLayer` 에 instantiate (한 번에 하나)
- 규칙: 표에 없는 키 → `push_warning` + 말풍선 없이 재생 계속. 화자 배우가 없음 → 경고 + 화면 위 가운데. 지금 언어 칸이 빈 줄 → `push_warning` (글은 `tr` 이 fallback 한국어). 화자 `SpeakerData` 없음 → 이름표 = 화자 id, 조연형

- [ ] **Step 1: 실패하는 테스트**: `test_say_pauses_animation` (say 뒤 `%AnimationPlayer.is_playing() == false`, `is_waiting()`), `test_advance_while_typing_finishes_line` (첫 advance → 여전히 waiting, 말풍선 `is_typing() == false`), `test_second_advance_resumes` (→ 재생 중, 말풍선 없음), `test_unknown_key_warns_and_continues` (재생 중 유지, 말풍선 없음), `test_bubble_uses_speaker_actor` (말풍선 anchor ≈ 그 배우의 head_screen_position), `test_portrait_speaker_gets_portrait_bubble` (`hero` → `%Portrait` 보임), `test_blank_locale_warns` (locale en + en 빈 줄 → 경고 1개; GUT 의 경고 확인이 어려우면 `Cutscene.last_warning` 문자열로), `test_finished_when_animation_ends` (짧은 애니메이션 → `finished` 신호)
- [ ] **Step 2: FAIL** → **Step 3: 구현** → **Step 4: PASS**
- [ ] **Step 5: 커밋** `feat: cutscene player with say keys`

### Task 7: 씬 1 고아원 컷신

**Files:**
- Create: `dialogue/scene_01.csv` — 노션 「씬 1 - 고아원」 대사 25줄을 순서대로 `S01_001`~`S01_025`, `_speaker` = `hero`/`kid_a`/`kid_b` (대본의 주인공/A/B), `ko` = 대본 그대로, `en` = 비움. `project.godot` 번역 목록에 등록
- Create: `Scenes/cutscenes/scene_01_orphanage.tscn` (MCP): 루트 `Cutscene`(dialogue_csv, next_scene = 사무소 씬), 배경 임시 판(어두운 침실 색 + 침대 3개 사각형 정도), 배우 3개 `CutsceneActor` + AnimatedSprite2D (주인공 = `entities/units/protagonist_frames.tres` 또는 시트, A·B = 다른 캐릭터 frames 임시, Nearest, 배율 = 전투와 같게), 일러스트 컷 `TextureRect`(임시: 어두운 밤 창문 그림이 없으므로 단색 + 창문 사각형), 암전 `ColorRect`, `%AnimationPlayer` 애니메이션 `play`
- 타임라인 (스펙 순서): 0~2초 일러스트 컷 → 페이드 → 침실, 셋이 모여 있음 → `say S01_001`~`S01_025` (말할 때 화자 쪽으로 flip_h 돌리기 정도) → 셋이 각자 침대 쪽으로 위치 이동(idle 그대로) → 주인공 남고 암전 → 끝
- Test: `tests/cutscenes/test_scene_01.gd` — 씬이 열리고, `S01_001`~`S01_025` 키가 타임라인 `say` 키에 모두 있고 표에도 모두 있음, 모든 `_speaker` 에 배우와 `SpeakerData` 가 있음

- [ ] **Step 1: 테스트 작성 → FAIL**
- [ ] **Step 2: CSV + 씬 만들기 (MCP)**
- [ ] **Step 3: PASS 확인**
- [ ] **Step 4: 실제 실행 확인** — F6 로 끝까지 재생 (클릭 진행, 찍는 중 클릭, 암전, 사무소로 이동). 타이틀에서 English 로 바꾼 뒤 다시: 이름표 영어, 대사는 한국어(en 비어 있음) + 경고. 스크린샷 남김
- [ ] **Step 5: 커밋** `feat: scene 1 orphanage cutscene`

### Task 8: 문서

**Files:** `docs/progress.md`, `CLAUDE.md` ("확정된 게임 규칙" 에 컷신·대사·언어 절: CSV 형식, say 키, SpeakerData, 언어 줄은 타이틀에만, fallback ko)
- [ ] **Step 1: 갱신** → **Step 2: 커밋** `docs: cutscene dialogue`
