# 전투 날씨 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 전투마다 의뢰의 날씨 목록에서 하나를 뽑아 모든 유닛에게 실제 효과를 걸고, 게시판·공허 지도·전투 화면에 보여 준다.

**Architecture:** 날씨는 `WeatherData`(편마다 걸 상태 묶음)다. `StageGenerator` 가 지도를 다 섞은 뒤 전투 칸마다 하나를 뽑아 `StageNode.weather` 에 두고, `Battle` 이 시작할 때 상태로 건다. 화면은 `WEATHER_CHANGED` 이벤트로 아이콘과 비 세기를 바꾼다.

**Tech Stack:** Godot 4.7.2, GDScript, GUT 9.7.1

**Spec:** `docs/superpowers/specs/2026-12-27-battle-weather-design.md`

## Global Constraints
- 효과(시험값): 비 공격력 −10% / 안개 치명 확률 −10 / 강풍 속도 −1 / 폭염 받는 회복 −20% / 맑음 없음. 모든 유닛에게
- 날씨는 한 번에 하나. 바뀐 날씨는 그 전투에서만
- 날씨 목록이 빈 의뢰와 첫 원정은 전투 결과가 지금과 같다. 같은 시드의 칸 배치도 지금과 같다
- 날씨 상태는 `PASSIVE`·`uses_stacks` 끔·`hidden` 켬
- 열거형 새 값은 맨 뒤에. 스크립트에는 한국어 주석, 화면 글은 `i18n/ui.csv` 키 (ko·en)
- `.tscn`·`.tres` 는 Godot 이 저장하게 한다 (손으로 쓰지 않음). 쓰기 직전에 에디터가 꺼졌는지 매번 따로 확인한다
- 테스트는 프로젝트 복사본에서: `godot_ai` 플러그인과 `_mcp_game_helper` 끄기, `config/custom_user_dir_name="VoidTestCopy"`, `--log-file` 분리
- 커밋은 사용자가 승인한 뒤에 한다

**테스트 실행** (복사본에서, `-gselect` 로 파일 하나):
`Godot_v4.7.2-stable_win64_console.exe --headless --path . --import` 후
`... --headless --path . -s res://addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gselect=<파일> -gexit`

## Review Focus
1. 쓰러진 유닛이 있을 때 날씨가 바뀐다 → 쓰러진 유닛에는 걸지 않고 오류도 없다 (Task 1)
2. 면역이 있는 유닛에게 날씨가 걸린다 → 막히지 않고 면역 수치도 그대로다 (Task 1)
3. 같은 파티로 다음 전투를 한다 → 앞 전투에서 바뀐 날씨가 남지 않는다 (Task 1)
4. 아직 무엇인지 모르는 칸에 마우스를 올린다 → 날씨가 새어 나오지 않는다 (Task 3)
5. 카드 연출 도중 날씨가 바뀐다 → 아이콘과 비는 그 연출 단계의 결과와 함께 바뀐다 (Task 4)

---

### Task 1: 날씨 데이터와 전투 규칙

**Files:**
- Create: `Scripts/battle/weather_data.gd`, `weather/{clear,rain,fog,wind,heat}.tres`, `statuses/data/weather_{rain,fog,wind,heat}.tres`
- Modify: `Scripts/battle/battle_types.gd` (Event 맨 뒤), `Scripts/battle/battle.gd` (`start_battle`, 새 함수)
- Test: `tests/battle/test_weather.gd`

**Interfaces:**
- Produces:
  - `WeatherData extends Resource`: `id: String`, `name_loc`·`description_loc: Dictionary[String, String]`, `icon: Texture2D`, `ally_statuses`·`enemy_statuses: Array[StatusData]`, `rain: float`(0~1), `loc_name()`·`loc_description() -> String`, `statuses_for(side: int) -> Array[StatusData]`
  - `Battle.base_weather: WeatherData`(전투 전에 넣는다, null = 없음), `Battle.weather: WeatherData`(지금 날씨), `Battle.set_weather(next: WeatherData) -> void`
  - `BattleTypes.Event.WEATHER_CHANGED` (source = 새 `WeatherData`, actor·target 없음)

- [ ] **Step 1: 실패하는 테스트** — `test_field_statuses.gd` 처럼 `test_battle.tres` 로 세션을 만들고 `base_weather` 를 넣는다
  - `test_each_weather_affects_both_sides`: 아군·적 각각 비 = `floori(기본 공격 × 0.9)`, 안개 = 치명 확률 −10, 폭염 = `status_sum(&"heal_received_percent") == -20.0`. 강풍 = SPEED 보정이 −1 이고 굴린 속도는 1 이상
  - `test_clear_and_none_change_nothing`: `clear` 와 null 모두 날씨 상태가 0개
  - `test_set_weather_replaces_previous`: 비 → 안개면 `weather_rain` 없음·`weather_fog` 있음, `WEATHER_CHANGED` 1번. 같은 날씨를 다시 넣으면 0번
  - `test_base_weather_survives_change`: 바꾼 뒤에도 `base_weather` 는 비
  - `test_dead_unit_is_skipped`: 하나를 쓰러뜨리고 바꾸면 그 유닛에는 새 상태가 없다
  - `test_immunity_does_not_block_or_spend`: `immune` 2 인 유닛에게 비를 걸면 걸리고 수치는 2 그대로
  - `test_next_battle_starts_from_base`: 비로 시작 → 안개로 바꿈 → `start_battle()` 다시 → 비만 있다
- [ ] **Step 2: 실패 확인** — `-gselect=test_weather.gd`, `WeatherData` 가 없어 실패
- [ ] **Step 3: 스크립트** — 위 인터페이스대로. `start_battle` 은 `field_statuses` 를 건 다음, `BATTLE_START` 전에 `weather = base_weather` 로 두고 상태를 건다 (이때는 `WEATHER_CHANGED` 없음). 상태를 거는 유닛은 자신을 건 유닛으로 (`field_statuses` 와 같음)
- [ ] **Step 4: 데이터** — 복사본에서 헤드리스 스크립트(`_process` 3번째 프레임)로 저장. 이름과 설명:

| id | ko / en | ko 설명 | en 설명 |
|---|---|---|---|
| clear | 맑음 / Clear | 효과 없음 | No effect |
| rain | 비 / Rain | 모든 유닛 공격력 −10% | All units: Attack −10% |
| fog | 안개 / Fog | 모든 유닛 치명 확률 −10 | All units: Crit Rate −10 |
| wind | 강풍 / Gale | 모든 유닛 속도 −1 | All units: Speed −1 |
| heat | 폭염 / Heat Wave | 모든 유닛 받는 회복 −20% | All units: Healing received −20% |

  `rain.tres` 만 `rain = 0.3`. 저장한 파일 첫 줄에 uid 가 있는지 본다
- [ ] **Step 5: 통과 확인** — `test_weather.gd` 와 `test_field_statuses.gd` 전부 PASS

### Task 2: 의뢰 목록과 칸마다 뽑기

**Files:**
- Modify: `Scripts/requests/request_data.gd` (`rain` 삭제, `weathers` 추가), `Scripts/stage/stage_node.gd`, `Scripts/stage/stage_generator.gd`, `Scripts/stage/stage_run.gd`, `requests/*.tres`, `Scripts/ui/battle_screen.gd` (비 세기 읽는 줄)
- Test: `tests/stage/test_stage_generator.gd`, `tests/stage/test_stage_run.gd`, `tests/ui/test_battle_screen_stage.gd`

**Interfaces:**
- Consumes: Task 1 의 `WeatherData`, `Battle.base_weather`
- Produces: `RequestData.weathers: Array[WeatherData]`, `StageNode.weather: WeatherData`, `StageGenerator.generate(weathers: Array[WeatherData] = []) -> Array[StageNode]`, `StageRun.start_run(seed_value := 0, weathers: Array[WeatherData] = [])`, `StageRun.battle_weather() -> WeatherData`(들어가 있는 칸의 날씨, 없으면 null)

- [ ] **Step 1: 실패하는 테스트**
  - 생성기: 전투 칸(`is_battle()`)은 모두 목록 안의 날씨, 나머지 칸은 null / 같은 시드면 날씨도 같다 / 시드 1~20 에서 목록이 있을 때와 없을 때 `kind`·`gives_lamp` 배열이 같다 / 시드 1~20 을 합치면 목록의 날씨가 모두 나온다
  - `StageRun`: `start_request` 뒤 전투 칸에 날씨가 있다 / 물러났다 다시 들어가도 `battle_weather()` 가 같다 / 첫 원정은 null
  - 의뢰 데이터: 코드별 id 목록이 스펙 표와 같다 — 0205 `clear,rain,fog` · 0315 `clear,wind,heat` · 0312 `clear,rain,fog` · 0298 `clear,rain,wind` · 0510 `clear,wind,fog` · 0400 `clear,fog` · 0301 `clear,fog` · 0330 빈 목록
  - `req.rain`·`battle_rain()` 을 보던 테스트 4개는 날씨 기준으로 고친다: `test_stage_battle_uses_request_rain` = 산 신사 배경에서 비면 `Rain.amount` 0.3, 맑음이면 0. `test_rainy_requests_have_rain_part` 는 지운다 (비 부품이 없는 배경에도 비 효과를 허용)
- [ ] **Step 2: 실패 확인**
- [ ] **Step 3: 구현** — 날씨는 `generate` 맨 끝에서 같은 `_rng` 로 뽑는다. `battle_rain()` 은 지운다. 전투 화면은 `_start` 에서 `base_weather = StageRun.battle_weather()` 를 넣고, 의뢰 전투의 비 세기는 그 날씨의 `rain`(날씨가 없으면 0)으로 한다
- [ ] **Step 4: 의뢰 데이터** — 헤드리스로 의뢰 7개에 `weathers` 를 넣어 저장한다. 저장 전후를 비교해 날씨와 `rain` 말고 바뀐 것이 없는지 본다
- [ ] **Step 5: 통과 확인** — `tests/stage`·`tests/requests`·`test_battle_screen_stage.gd` PASS

### Task 3: 게시판과 공허 지도 표시

**Files:**
- Create: `Scripts/ui/weather_icon.gd`, `Scenes/ui/battle_screen/weather_icon.tscn`
- Modify: `Scenes/ui/office_screen/requests_board.tscn`, `Scripts/ui/requests_board.gd`, `Scenes/ui/stage_map/stage_node_view.tscn`, `Scripts/ui/stage_node_view.gd`, `Scripts/ui/stage_map.gd`, `i18n/ui.csv`
- Test: `tests/ui/test_weather_icon.gd`, 게시판·공허 지도의 기존 테스트 파일

**Interfaces:**
- Consumes: `RequestData.weathers`, `StageNode.weather`
- Produces: `WeatherIcon extends Control`: `set_weather(data: WeatherData) -> void`(null 이면 숨김), `weather: WeatherData`. 그림이 없으면 색 네모와 이름 첫 글자, 툴팁은 `status_tooltip.tscn` 에 이름과 설명

- [ ] **Step 1: 실패하는 테스트**
  - 아이콘: 비를 넣으면 보이고 글자 "비", null 이면 숨김, 툴팁 제목 "비"·본문 "모든 유닛 공격력 −10%"
  - 게시판: 산 신사를 고르면 `%Weather.text == "맑음 · 비 · 안개"`, 보라색 방이면 날씨 줄(이름·값·밑줄)이 숨는다
  - 지도: 아는 전투 칸은 아이콘이 보이고, 모르는 칸·맑음·끝낸 칸은 안 보인다. 아는 칸의 `%Hint` 에는 `비: 모든 유닛 공격력 −10%` 가 붙고, 모르는 칸에는 날씨 이름이 없다. 싸울지 묻는 창의 본문에도 같은 줄이 있다 (맑음은 `맑음: 효과 없음`)
- [ ] **Step 2: 실패 확인**
- [ ] **Step 3: 글** — `UI_BOARD_WEATHER`(날씨 / Weather), `UI_WEATHER_LINE`(`{name}: {effect}`). 목록은 ` · ` 로 잇는다
- [ ] **Step 4: 씬과 스크립트** — 게시판은 적 정보 밑에 같은 모양의 줄을 더한다: `WeatherKey` (282, 352), `%Weather` (380~712, 350), `WeatherLine` y 374. 지도 칸은 `StageNodeView` 바로 아래, 오른쪽 위에 `%Weather` 아이콘을 둔다
- [ ] **Step 5: 통과 확인** — 위 테스트와 `tests/i18n` PASS

### Task 4: 전투 화면 표시와 비 연출

**Files:**
- Modify: `Scenes/ui/battle_screen/battle_screen.tscn`, `Scripts/ui/battle_screen.gd`, `i18n/ui.csv`
- Test: `tests/ui/test_battle_screen_weather.gd`

**Interfaces:**
- Consumes: `WeatherIcon.set_weather`, `Battle.set_weather`, `WEATHER_CHANGED`, `StageRun.battle_weather()`
- Produces: `BattleScreen.test_weather: WeatherData`(인스펙터, F6 시험 전투용), `%WeatherIcon`

- [ ] **Step 1: 실패하는 테스트**
  - 의뢰 전투의 칸 날씨가 비면 `%WeatherIcon` 이 비. 날씨가 없으면 숨김
  - `test_weather` 를 넣은 시험 전투는 그 날씨로 시작한다. 비우면 배경에 저장된 비 세기가 그대로다
  - 산 신사에서 비 → 맑음으로 바꾸고 연출 대기열이 비면: 아이콘 맑음, `Rain.amount` 0, 기록에 `날씨가 바뀌었다: 맑음`
  - 유닛 상태 칸(`UnitStatusRow`)에는 날씨 상태가 보이지 않는다
  - `restart()` 하면 처음 날씨의 아이콘과 비 세기로 돌아온다
- [ ] **Step 2: 실패 확인**
- [ ] **Step 3: 구현** — `%WeatherIcon` 은 `UiLayer` 의 라운드 글 왼쪽 (352, 26), 40×40. 아이콘과 비 세기는 `_show_weather(w: WeatherData)` 한 함수에서만 바꾸고, `_start` 와 `_show_event` 의 `WEATHER_CHANGED` 가 부른다. 글은 `UI_BATTLE_LOG_WEATHER`(`날씨가 바뀌었다: %s` / `The weather changed: %s`). 씬을 저장한 뒤 `IntentCard` 에 생긴 스타일 덮어쓰기가 있으면 지운다
- [ ] **Step 4: 통과 확인** — 새 테스트와 `tests/ui` PASS

### Task 5: 전체 확인과 기록

**Files:**
- Modify: `docs/progress.md`, `CLAUDE.md` (전투 날씨 규칙, `RequestData.rain` 을 말하는 줄)

- [ ] **Step 1: 전체 테스트** — 새로 생긴 실패 0. 고치기 전 `main` 의 결과와 비교한다
- [ ] **Step 2: 화면 확인** — 복사본에서 실제로 띄워 캡처한다: 게시판(산 신사, ko·en), 공허 지도(이웃 칸 아이콘, 싸울지 묻는 창), 산 신사 전투(비·맑음), 다른 배경 전투(강풍)와 아이콘 툴팁. 글 잘림과 겹침이 없어야 한다
- [ ] **Step 3: 문서 갱신**
- [ ] **Step 4: 원본에 반영** — 에디터가 꺼졌는지 확인하고 복사본의 바뀐 파일만 옮긴다. `git diff --stat` 으로 관계없는 파일이 없는지 본다
- [ ] **Step 5: 커밋** — 사용자가 승인하면 `feat: 전투 날씨` 로 커밋한다
