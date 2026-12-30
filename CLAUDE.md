# Void — CLAUDE.md (Godot)

## Project Overview
**공허(Void)** 의 힘을 다루는 인물들이 등장하는 **턴제 카드 덱빌딩 로그라이트**. 2인 팀 프로젝트.

- **핵심 루프**: 탑다운 사무소를 걸어 다니며 의뢰 선택 → 의뢰 안의 큰 칸 공허 지도 탐사(전투/이벤트/상점/휴식/결정 정화/공허핵) → 보상(카드·아이템) → 파티/덱 편집 → 다음 의뢰
- **전투**: 파티(여러 캐릭터) vs 적, 격자 위 배치. 드로우 → 대기 → 카드 행동 → 엔드 페이즈. 카드는 SP 소모
- 기획 원본은 Notion **🌀 Project Void** (아래 Reference). 코드와 기획이 충돌하면 Notion의 "구현 확정" 섹션이 우선, 애매하면 질문할 것

## Tech Stack
- Engine: Godot 4.7.2 (Forward+, Jolt Physics)
- Language: GDScript
- Platform: Windows (d3d12)
- 실행 파일: `C:\Users\User\Desktop\Godot_v4.7.2-stable_win64.exe`
- MCP: **Godot AI v4.6.1** (`addons/godot_ai`, 2026-11-26 GoPeak 대신, uv 필요) — 서버 127.0.0.1:8000/9500, 클라이언트는 독의 Configure 가 만든 `godot-ai attach` (stdio). 씬·노드 편집은 에디터 undo 로 들어가고 인스턴스 override·여러 번 나눈 호출도 안전(복사본에서 확인). **스크립트 리소스(`CardData`·`UnitData` 등 .tres) 수정은 못 함**(`set_properties` 는 엔진 기본 리소스만). GoPeak 애드온(`godot_mcp_editor`·`godot_mcp_runtime`)은 폴더만 남기고 꺼 둠
- 테스트: GUT 9.7.1 (`addons/gut`). 실행:
  `Godot_v4.7.2-stable_win64_console.exe --headless --path . --import` 후
  `... --headless --path . -s res://addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit`
- 카드 데이터: 웹 카드 에디터 → 내보내기 zip → Godot **프로젝트 → 도구 → 카드 가져오기...** (`addons/card_importer`). `cards/data/` 의 `.tres` 는 웹 에디터 칸만(이름·설명은 `name_loc`·`description_loc` 언어 묶음 — zip 의 언어를 그대로 담음, 아래 "다국어") 덮어쓰고 effects/costs/conditions 는 유지. 파일 이름 = 카드 이름(겹치면 `_<id>`), 찾을 때는 파일 안의 id 기준
- 장비 데이터 (2026-11-10): 웹 에디터 **장비** 탭(이름·설명·그림·종류 무기/방어구/장신구·등급 노말/레어/유니크/유물·스탯 줄·키워드) → 같은 zip → **카드 가져오기**가 `statuses/equipment/<종류>/<이름>.tres` 로 만든다. 웹 칸만 덮어쓰고 `statuses`(특별한 버프·특수 효과)는 Godot 담당이라 유지. id 없는 장비 파일은 건드리지 않고, 유닛이 착용 중인 장비는 웹에서 지워도 남김. 장비 스탯(`EquipmentData.stats`)은 착용 중 항상 적용, 빼면 바로 빠짐
- 소비 아이템 데이터 (2026-11-16, 2026-11-17 갱신): 웹 에디터 **소비 아이템** 탭(이름·설명·그림·키워드·**사용 대상** 아군/적/둘 다·**범위** 5×5·효과 줄 `heal_hp`/`heal_sp`/`buff`, 수치 음수 가능) → zip `cards.json` 의 `consumables` → **카드 가져오기**가 `items/consumables/<이름>.tres`(`ConsumableData`, 그림 `items/consumables/art/`)로 만든다 (`addons/card_importer/consumable_importer.gd`). 웹 칸만 덮어쓰고 `effects`(특수 효과)는 Godot 담당이라 유지, id 없는 파일은 건드리지 않음. **스탯 버프(`buff`) 줄은 Godot 에 아직 없어 빼고 가져오고** 확인 창에 경고 (설계 `docs/superpowers/specs/2026-11-17-consumable-targets-design.md`)
- 적 그림 (2026-11-25): `Art/enemies/<배경>/<이름>/<이름>_<동작>.png` (idle 반복, hit·attack 등은 한 번, 여러 장이면 `_<번호>`) → **프로젝트 → 도구 → 적 그림 가져오기...** 가 `entities/units/enemies/<배경>/<이름>/` 에 `<이름>_frames.tres`(매번 다시 채움, uid 유지)와 `<이름>.tres`(없을 때만, 시험용 적 A 의 스탯·덱 복사)를 만든다 (`addons/card_importer/enemy_frames_builder.gd`). 이미 있는 유닛의 이름·스탯·덱은 건드리지 않음
- 반대 방향: Godot **프로젝트 → 도구 → 카드 내보내기...** → 같은 형식의 zip → 웹 카드 에디터의 **가져오기** 버튼. 추가·변경만 하고 삭제하지 않음. effects/costs/conditions 는 웹 에디터에 없어서 나가지 않음

## 확정된 게임 규칙 (Notion "구현 확정", 2026-10-11)

### 의뢰 스테이지 (1층)
- 월드맵의 모든 노드는 **의뢰**. 진입 시 큰 칸 공허 지도 진행
- **탑다운 사무소** (2026-12-15 확정, 2026-12-30 새 모습): `Scenes/ui/office_screen/office_room.tscn`(방 그림 `Art/expedition/office.png` 에 맞춘 13×8칸, 한 칸 126px)을 WASD·방향키로 한 칸씩 걷고, 바라보는 물건(`OfficeProp.panel_index`, 이름표 = 자식 `Tag`)을 E·스페이스·엔터로 쓰거나 이름표를 누르면 보드(`OfficePanel`, 화면 가득)가 열림. 숫자키 1~7 도 됨. 보드가 없을 때 ESC 는 설정 창. 보드·설정 창이 열려 있으면 못 걸음. 직원(`OfficePerson`, 말은 `line_key`)은 마우스로 누르면 말풍선. 게시판 이름표의 붉은 수 = 아직 수락하지 않은 의뢰 수. 걷기는 콩 뛰기 (걷는 그림은 아직)
- **의뢰 게시판** (사무소 01, 2026-11-24, 설계 `docs/superpowers/specs/2026-11-24-request-board-design.md`): 의뢰 데이터 `requests/*.tres`(`RequestData`). 종류 탭(전체/본편/사이드/반복)·수락 보기(모두/수락함/미수락)·정렬(기본/난이도/번호/제목), 보드에 꽂힌 쪽지(아홉 장이 넘으면 아래로 굴림)와 오른쪽 의뢰서 (사진 `photo`·`note_photo`, `Art_src/ui/make_photos.py`). **"의뢰 수락" = 수락 표시만** (`StageRun.accepted_codes`, 수락한 의뢰가 맨 앞, 2026-12-03). 시작은 **공허 지도**(사무소 02 보드, `VoidMap`: 수락하지 않은 곳은 먹에 잠겨 보이고, 끝낸 곳은 색이 돌아옴)에서 수락한 의뢰 → "공허로 들어간다" → `StageRun.start_request` → 스테이지 지도. 성공하면 수락에서 빠지고 "끝냄" 도장 (`StageRun.finished_codes`, 저장이 없어 게임을 켠 동안만). 잠긴 의뢰(`locked`)는 고를 수 없음. 지금은 어떤 의뢰든 같은 공허 지도 규칙, 전투 배경과 적만 의뢰마다 다름(`RequestData.background`, 비면 전투 데이터의 배경 — 예시 의뢰 8개 = 배경 8개에 하나씩, 2026-12-04. 적은 `RequestData.battle`(일반·엘리트)·`boss_battle` → `battles/requests/<적 폴더>[_boss].tres`, 배경의 적 3마리. 신사 정원은 산 신사 적, 보스는 지금 같은 3마리에 조각 50. 비면 시험 전투). 파티도 의뢰마다 `RequestData.party`(BattleSlot 목록, 비면 시험 전투 아군 — 2026-12-05): 성 = 홍연·브람, 광산 = 주인공·카스퍼·웨스·이네스(첫 사무소, 이 의뢰에만), 나머지는 홍연·브람·세리안·주인공을 섞음. 공허 지도 핀은 `map_position` 에 흩어져 놓임. 등급·지역·보상·목표는 글만
- **큰 칸 공허 지도** (2026-12-15 사용자 결정. 슬더스식 5열×8층 지도를 대체, 같은 설계 문서): 육각 25칸 (`Scripts/stage/stage_generator.gd` 의 `LAYOUT`). 입구·결정 3개·공허핵(보스) 자리는 고정, 나머지는 판마다 섞음 (핵 둘레 6칸은 전투·엘리트끼리만). 전투 6·엘리트 2·이벤트 3·상점 2·휴식 3·버려진 짐 4
  - 끝낸 칸은 지나갈 수 있고 안 끝낸 칸에서 멈춤. 이웃 칸만 무엇인지 보임 (결정·핵은 처음부터)
  - **등불** 7, 한 칸에 1 (정화한 구역은 공짜). 0 이면 대신 **잠식** +1 → 적이 주는 피해 +5%씩
  - **결정**: 수호자(일반 전투와 같은 데이터·보상)를 이기면 정화 가능, 미뤄도 됨. 정화 = 효과 꺼짐 + 등불 3 + 구역의 남은 전투·엘리트(와 보상) 사라짐. 효과: 철벽(서) 적 라운드마다 방어도 5 / 침묵(북) 아군 드로우 −1 / 분노(동) 적이 주는 피해 +30%
  - 결정·잠식은 전투 시작 때 상태로 걸림: `StageRun.field_statuses()` → `Battle.field_statuses` (상태 `statuses/data/crystal_*.tres`·`erosion.tres`)
  - 전투 칸은 싸우기 전에 한 칸 물러날 수 있음 (등불은 안 돌아옴)
  - 이벤트: 전원 HP −6(1 은 남음)·조각 +30 / 등불 +2. 휴식: 살아 있는 전원 최대 HP 30% 회복. 짐: 등불 +2 또는 조각 +15. **숫자는 전부 시험값** — `stage/explore_data.tres`
  - 조작: 칸 클릭, 또는 A/D·←/→ 로 고르고 스페이스/엔터. 엘리트는 아직 일반 전투와 같은 데이터·보상
- 의뢰 내 체력 유지, HP 0 파티원은 남은 전투 제외, 의뢰 종료 시 전원 회복
- 보스 승리 = 성공(노드 클리어), 패배/도주 = 실패(사무소 복귀). 스테이지 지도·전투 화면의 **"← 사무소로"** 버튼 = 확인 없이 도주 (2026-11-21, `StageRun.leave_run`). 의뢰 전투 승리 시 결과 창에 **보상 목록**(2026-11-19, 설계 `docs/superpowers/specs/2026-11-19-battle-rewards-design.md`): 줄을 클릭해야 챙겨지고, "계속"은 언제든 누를 수 있으며 안 챙긴 보상은 사라진다 (`BattleReward`)
  - 공허 조각 `BattleData.shard_reward` (일반·보스)
  - 소비 아이템: 일반 전투만, 확률(기본 40%, `BattleScreen.item_drop_chance`)로 1개 (`items/consumables/` 중 무작위). 가방이 가득 차면 바꿀 칸 고르기 / 취소(줄 남음)
  - 카드 추가: 일반 전투만, 살아 있는 파티원 캐릭터의 카드(공용·적 전용·그 사람의 급에 아직 안 열린 것 제외)에서 겹치지 않게 3장(`BattleScreen.card_reward_count`, 0~3) → 1장 골라 그 카드 주인의 의뢰 덱으로, 넘어가기면 줄 남음(다시 열면 같은 3장). 후보가 없으면 줄 없음
  - 보스는 조각만 (이기면 의뢰가 끝나므로)

### 소비 아이템 (시험판, 2026-11-17)
- **가방**: 파티 공용 하나, **5칸**. 의뢰 동안 유지되고 의뢰가 끝나면 사라진다 (`StageRun.inventory`). 가득 찬 가방에 드랍이 오면 한 칸과 바꾸거나 넘어간다
- **사용**: **아군 차례의 카드 사용 페이즈에만**, 비용 없음(SP·행동을 쓰지 않음). 적 차례·연출 중·전투가 끝난 뒤에는 못 쓴다 (가방 열어 보기는 언제든 가능)
- **대상·범위** (2026-11-17): 아이템마다 사용 대상 **아군 / 적 / 둘 다** (예전 아이템은 아군). 살아 있는 그 편 유닛 하나를 고르고, 범위가 있으면 카드 광역과 같은 규칙(고른 유닛과 **같은 편** 격자에서 오프셋 칸만, 비면 한 명)으로 범위 안 유닛 모두에게 들어감. 범위 안에 받을 유닛이 없으면 그 유닛에게는 못 씀 (아이템만 사라지지 않게)
- **조작**: TAB(입력 액션 `toggle_bag`) 또는 가방 버튼으로 열고, **카드처럼 드래그** — 아이템 칸을 누른 채 끌어 쓸 수 있는 유닛 위에서 떼면 사용(범위 칸이 표시됨), 그 밖에서 떼면(제자리 클릭도) 취소. ESC·우클릭은 고른 아이템 취소 → 가방 닫기 순서
- **효과**: HP 회복 / SP 회복만 (고정값 또는 대상 최대치의 %, 내림, 0 이 아니면 최소 1). **수치가 음수면 그만큼 깎는다**: HP 는 **피해가 아니라 HP 만 줄어듦**(방어도 무시, 피격 효과·스태미너·치명 없음, 이벤트 `HP_LOST`, 0 이 되면 쓰러짐), SP 는 0 에서 멈춤. 수치 0 은 아무 일 없음. **SP 는 최대 SP 를 넘어도 된다** — 넘친 SP 는 그 캐릭터의 다음 차례 시작에 최대 SP 로 돌아간다. HP 는 최대 HP 까지
- **특수 효과** (2026-11-17): 웹 효과 줄로 못 적는 효과는 `ConsumableData.effects`(카드 효과 부품)에 둔다 — 폭탄(고정 피해 10)·쉴드 포션(고정 방어도 10)·분노 포션(상태 `rage_potion`: 공격 +10%, 자신의 엔드 페이즈에 사라짐)
- 아이템으로 생긴 효과는 아무도 준 것이 아님 (상태로 생긴 효과와 같은 취급)
- F6 시험 전투는 드랍이 없고, 전투 화면 씬의 `test_items` 로 가방을 채운다

### 공허 조각·상점 (시험판, 2026-11-17, 설계 `docs/superpowers/specs/2026-11-17-shop-design.md`)
- **공허 조각**: 의뢰 안 재화 (`StageRun.wallet`), 의뢰가 끝나면 0. 의뢰 전투 승리(일반·보스)마다 보상 목록에 `BattleData.shard_reward` (일반 20, 보스 50 — 보스 노드는 `battles/boss_battle.tres`). 이벤트·버려진 짐에서도 얻음
- **상점** (상점 노드 → `Scenes/ui/shop_screen/`): 진열 = 살아 있는 파티원 캐릭터의 카드(공용·적 전용 제외) 5장 + 소비 아이템 3개, 각각 겹치지 않게. 서비스 = 카드 제거, 카드 강화(그 카드의 원래 카드 `upgrades` 중 지금 카드를 뺀 것에서 최대 3개 중 택1). **가격 고정**(오르지 않음), 값·개수는 `shop/shop_data.tres`. 조각이 모자라면 눌러도 안 사지고 까닭을 알림. 카드 빼기·강화는 한 상점에서 여러 번 됨. 나가면 노드 클리어. 화면 (2026-12-30): 진열대의 카드(`ShopCard`)·물건(`ShopThing`)을 가리키면 펼쳐지고, 덱에서 고르기 `DeckPick` → 강화 견주기 `UpgradePick`(달라지는 것 `CardChange`)
- 산 카드는 그 카드 캐릭터의 **의뢰 덱**(`BattleUnit.run_deck`)으로. 구매·제거·강화는 의뢰 덱에만, `UnitData.deck` 원본은 절대 안 바꿈. HP 0 으로 빠진 파티원은 상점에서도 빠짐
- 가방 아이템은 끌어서 가방의 **버리기** 칸에 놓으면 버림 (전투에서는 아이템을 쓸 수 있을 때만)
- 장비 강화는 아직 없음

### 전투 날씨 (2026-12-27, 설계 `docs/superpowers/specs/2026-12-27-battle-weather-design.md`)
- **의뢰마다 나올 날씨가 정해져 있고(`RequestData.weathers`, 비면 없음) 전투 칸마다 그중 하나** (사용자 결정). 지도를 만들 때 `StageNode.weather` 에 정해 둬서 물러났다 와도 같다. 첫 원정은 날씨 없음
- 날씨 = 편마다 걸 상태 묶음 `weather/<id>.tres`(`WeatherData`), 상태는 `statuses/data/weather_*.tres` (`PASSIVE`·`uses_stacks` 끔·`hidden` 켬 — 면역이 안 막고 상태 칸에 안 보임). 모든 유닛에게: 비 공격력 −10% / 안개 얻는 방어도 −20% / 강풍 이동력 −1 (2026-12-27, 치명·속도는 효과가 거의 없어 바꿈) / 폭염 받는 회복 −20% / 맑음 없음 (숫자는 시험값)
- 전투 중 바꾸기 = `Battle.set_weather()` (이벤트 `WEATHER_CHANGED`), 한 번에 하나, 그 전투에서만. 처음 날씨는 `Battle.base_weather`. 홍연 궁극기 핏빛 비가 쓴다 (`SetWeatherEffect`, 아래 "궁극기")
- 표시: 게시판 "날씨" 줄, 공허 지도의 아는 전투 칸 아이콘·안내 글, 전투 화면 라운드 글 왼쪽 `WeatherIcon`(그림 없으면 첫 글자). F6 시험 전투는 `BattleScreen.test_weather`

### 화면·해상도 (2026-11-28, 계획 `docs/superpowers/plans/2026-11-28-display-settings.md`)
- 배치 기준 1920×1080, `canvas_items` + `expand` (다른 비율은 화면이 더 보임). 그림은 전부 픽셀 아트로 갈 예정, 1440p 등 정수가 아닌 배율은 별도 처리 없이 둠 (샤프 업스케일 시험해 봤지만 차이 없음)
- **픽셀 기준 640×360 결정** (2026-12-18 사용자 결정, **전투 배경은 전부 적용**(2026-12-22), 캐릭터·이펙트·컷신·타이틀은 아직): 배경·이펙트 그림은 640×360 격자(1080p 3배·1440p 4배·4K 6배 — 모두 정수 배율), 캐릭터 전투 그림은 64×64 캔버스로 간다. 960×540+128·960×540+64·640×360+128 과 성 배경·실제 격자로 비교해서 고름 (캐릭터와 칸 크기가 가장 잘 맞음). 남은 그림(1672×941 컷신·타이틀 배경, 128 캐릭터, 128 기준 이펙트)은 옮기기 전까지 예전 기준
- **설정 창** (타이틀 "설정"·사무소 설정 버튼과 ESC·방과 상점의 ESC·**전투 ESC** — 취소할 것(카드·아이템·이동·가방·보상 창)이 없을 때만, 우클릭은 안 엶. 전투에선 창이 떠 있는 동안 일시정지): 화면 모드 창/전체화면 + 창 크기 16:9 — 1280×720·1366×768·1440×810·1536×864·1600×900·1920×1080 (모니터 해상도에 들어가는 것만 — 1080p 에서도 1920×1080 창, 넘치면 제목 표시줄이 보이게 맨 위에 붙고 아래는 작업 표시줄에 조금 가려짐). 바로 적용·저장 `user://settings.cfg` (autoload `GameSettings`). 파일이 없으면 아무것도 적용 안 함

### 화면 모습 — 먹과 양피지 (2026-12-30 사용자 승인, 설계 `docs/superpowers/specs/2026-12-30-ink-and-parchment-ui-design.md`)
- **뜻이 정해져 있다**: 밝은 덩어리 = 누를 수 있는 것 / 등불색(`ffb93c`) = 지금·고른 것·가장 중요한 버튼 / 먹(`0b0b0e`) = 공허. 게임 안은 먹, 사무소 보드는 나무와 양피지, 카드·쪽지는 양피지. 색은 `UiInk`(`Scripts/ui/ui_ink.gd`)와 테마에서만
- **테마** `Scenes/ui/ink_theme.tres`: 새 모양은 Type Variation 으로만 더한다(`LampButton`·`TagButton`·`PaperText`·`SpeechBox` …). 옛 테마(`void_theme`·`office_theme`)는 칸 지도와 첫 원정 만화 장면만 쓴다 — 옛 테마를 단 노드 밑에 새 부품을 넣으면 글꼴이 바뀐다
- **1도트 = 3px** (`UiInk.DOT`). 크기·자리는 3의 배수. 글꼴은 작은 글 Galmuri, 큰 글 Hahmlet. 도트가 아닌 일러스트만 Linear. 일러스트는 도트로 깎지 않고 보이는 크기에 맞춰 만든다 (명부 사진·말풍선 그림 = `Art_src/ui/make_people.py`, Mipmaps 켬)
- CanvasLayer 는 Texture Filter·테마를 물려주지 않는다 → 층마다 맨 위 노드에 Nearest 와 테마. 새 화면 씬은 `tests/ui/test_pixel_filter.gd` 의 `SCENES` 에 넣는다
- 여러 줄 글 노드의 Language 는 `ko@lw=phrase` (한글이 낱말 가운데서 끊기지 않게). 씬에 놓는 예시 글은 노드의 에디터 설명이 "예시"로 시작해야 한다 (번역 검사가 봐줌)
- 화면 가득한 씬의 루트는 앵커 전체 + 추가 크기 0 (`tests/ui/test_scene_roots.gd`). 자르는 창(clip) 안의 노드는 자기 네모가 창 밖이면 통째로 안 그려지므로 네모를 넉넉히
- **화면 이동은 `ScreenTransition.go`/`go_file`**, 같은 화면 안에서 모습이 크게 바뀔 때는 `swap` (먹이 덮은 사이에 바꿈). `change_scene_*` 를 직접 부르지 않는다. 설정 **"먹 움직임"**(`GameSettings.ink_motion`)을 끄면 짧은 어두워짐 — 새 먹 연출도 이 값을 볼 것
- 먹 가장자리 = `ink.gdshader` ColorRect (`margin` 왼·위·오·아래, `hole` 남길 원, `spread` 번짐). 움직임은 AnimationPlayer 로
- 글쇠로도 고를 수 있어야 한다: 화면을 열면 첫 단추를 `grab_focus(true)`(테두리 숨김)로 잡고, `KeyFocus.in_use` 로 글쇠를 쓰는 중인지 본다. 조사는 `Loc.josa`. `call_deferred` 에 self 를 잡는 익명 함수를 넣지 않는다 (화면이 지워지면 오류)
- **전투** (2026-12-30 사용자 결정: 배경이 더 보이게 UI 를 줄임): 왼쪽 아군·오른쪽 적 줄(`UnitStatusRow`). **먹 한 획은 얼굴·이름·HP·방어도·스태미너 막대 뒤에만, 상태 기호는 그 아래에 먹 없이** (두 줄까지, 나머지는 +N). 획의 길이는 산 신사 토리이의 현판에 붓끝이 딱 닿는 318px (사용자 결정, `Art_src/ui/make_strokes.py`), 줄끼리는 떨어져 있다 (`StatusColumn.gap`). 이름은 HP 막대 위, 스태미너 숫자는 없음. 왼쪽 아래 상반신 = `UnitData.bust`(`make_people.py`, 머리 크기는 모두 같게, 아래는 먹에 잠김, 그림이 없으면 안 뜸 — 시험 중). 위에 라운드·날씨·결정과 잠식·순서 얼굴, 왼쪽 아래 SP·이동·★, 가운데 손패(`hand_card.tscn`), 오른쪽 아래 덱·묘지·차례 종료. 누구 차례인지는 순서와 줄의 얼굴 테두리. 상태 설명은 `InfoTip` 하나. 전투 기록·차례 배너는 숨겨 둠(노드는 남음). ★ 궁극기는 못 쓸 때 누르면 까닭
  - 먹(`BattleInk`)은 평소 위와 아래 구석에만 얇게, **옆의 먹은 잠식이 있을 때만** (`side_margin`). 먹 없는 곳에 놓이는 글은 `SceneStrong`·`SceneText`·`SceneSmall`, 기호는 `ink_outline.tres`
  - 덱·묘지를 누르면 `PileView`(탭 덱/묘지/제외, 뽑을 순서는 숨김, 보는 동안 일시정지)
  - **장면(`World`·`WorldFront`)은 1920×1080 한 덩어리**이고 창에 맞춰 통째로 커진다 (`BattleScreen.world_fit`). 장면을 옮기는 코드는 `_rest()` 로 되돌릴 것(IDENTITY 아님), 장면 안의 점을 화면 자리로 바꿀 때는 `get_global_transform() *` 로
  - 상태 그림은 `StatusData.icon`(흰 도트)·`icon_color`·`count_kind`(숫자의 뜻)·`show_level`, 날씨는 `symbol`·`symbol_color`, 소비 아이템은 `icon`. 얼굴 칸(`UnitPortrait`)은 일러스트 얼굴 `UnitData.face`(`make_people.py` 의 `FACES`, 사용자 결정)가 먼저, 없으면 전투 그림의 머리(자리는 `UnitData.portrait_shift`)
- **맞을 피해 미리 보기** `BattleForecast` (`BattleSession.card_forecast`·`item_forecast`·`intent_forecast`): **새 카드 효과·비용을 만들면 `forecast()` 와 `add_numbers()`(카드에 적히는 큰 숫자, `CardNumbers`)를, 비용은 `lack()`(못 쓰는 까닭)도 채운다**. 치명·반응 상태는 세지 않는다
- **카드**: 양피지, 강화 카드는 금빛 종이. 손패는 작게 있다가 가리키면 펼쳐진다. 그림 = 카드의 그림 → 없으면 동작 한 장(`CardData.pose`, 공용 카드는 `UnitData.card_poses`) → 분류 색. 공격 종류·5×5 범위 그림은 카드에 없음(조준하면 바닥에 보임)
- **보상** `RewardPanel`: 줄을 눌러 받고, 카드와 버릴 아이템은 왼쪽에서 고른다. 첫 원정도 눌러야 받는다 (사용자 결정: 자동으로 받지 않음). 모이는 자리는 씬의 `Spots`
- **방** (`Scenes/ui/room_screen/`): 이벤트·버려진 짐·휴식마다 `room_screen.tscn` 을 상속한 씬 하나, 고를 것은 `RoomChoice` 노드. 사람 자리는 `Party` 의 `Spots`. 끝은 `clear_screen.tscn` + `RequestData.cleared_loc`(임시 글)
- **사원 명부·급**: `entities/roster.tres`(`RosterData`). 급 = `UnitData.grade`(수습 → 5급 … 1급 → 기사), 카드의 해금 급 = `CardData.unlock_grade` — **보상과 상점은 열린 카드만** (시작 덱·강화는 상관없음). 값은 전부 시험값이고 급을 올리는 방법은 아직 없음, 다 열고 시험하려면 grade 를 기사로. 파빌라·하연·에드몽·율리안·청운·모량은 명부에만 있는 기본값 유닛
- 타이틀은 켜자마자 메뉴(아무 키나 누르기 없음), 제목 그림은 언어마다(`make_logo.py`). 음악 저작자 표시(CC BY)는 설정 창 닫기 옆 — 빼지 말 것

### 상태 (2026-12-02, 설계 `docs/superpowers/specs/2026-12-02-buff-statuses-design.md`)
- 노션 버프 상태 DB 를 `statuses/data/<id>.tres` 로 (탈진 제외, 혈안은 아래 "홍연 2단계", 혈갑은 2026-12-10 데이터·이펙트째 지움). 상태를 거는 카드는 아직 없음
- **패시브는 수치가 0 이어도 상태 칸에 늘 보인다** (2026-12-05). `StatusData.hidden` 상태는 칸에 안 보임
- **지속 시간 = 주인 차례 수**. 줄어드는 페이즈는 상태마다 트리거로: 차례 시작(보호·반격·은신·취약·균열·치유 감소) / 준비 단계(집중·쇠약·방해) / 차례 끝(예리함·가속·둔화·속박·약화·봉인)
- 진짜 스탯은 `StatModifier` (예리함 치명 +20, 가속·둔화 속도 ±2, 속박 = `ModKind.SET` 이동 0·속도 1, 집중·쇠약 SP ±1). **속도 최종값은 항상 최소 1**
- 스탯이 아닌 것은 `StatusData` 칸: 받는/주는 피해 %·받는 회복 %·얻는 방어도 %·드로우 증감·흡혈 %·불굴·면역·은신·봉인 분류
- **피해 계산 단계** (2026-12-10, 설계 `docs/superpowers/specs/2026-12-10-damage-stages-design.md`): 이름·순서는 `DamageCalc` — ①기준값 → ②카드 보너스(들끓는 피) → ③배율 → ④치명 → ⑤내림·최소 1 → ⑥대신 맞기 → ⑦주는·받는 % → ⑧최종 추가(피 터뜨리기) → ⑨방어도. 새 피해 규칙은 단계를 정해 거기에 넣는다. **카드에 보이는 숫자 = 결과값** (2026-12-27, 설계 `docs/superpowers/specs/2026-12-27-card-result-number-design.md`): 치명(④)과 방어도(⑨)만 빼고 ⑧ 까지, 방어도·회복도 받는 % 까지. 대상을 알면 그 유닛 기준(근접 자동, 원거리·덮치기는 올려 뒀을 때), 모르면 주는 쪽만. 실제와 같은 `Battle.damage_result`·`block_result`·`heal_result` 를 쓰므로 새 % 규칙은 여기에 넣는다. 검사 `tests/battle/test_card_result_number.gd` 가 모든 아군 카드를 써 보고 비교
- 피해 = 들어온 피해 × (1 + 행위자 주는 % 합) × (1 + 대상 받는 % 합), 내림·최소 1. 주는 쪽은 행위자가 있을 때만(상태 피해 제외), 받는 쪽은 상태 피해에도. 회복·방어도 배율도 내림·최소 1
- 불굴: 피해든 HP 감소든 0 이 되면 1 로 버티고 수치 −1. 면역: 디버프(이미 걸린 디버프의 수치 추가 포함)를 막고 수치 −1
- 은신: 원거리 대상으로만 못 고름 (근접·광역은 맞음, 모두 은신이면 평소처럼, 도발이 먼저). 봉인: 공격·스킬·특수 따로 3개. 방해: 아군에게만
- 반격: 근접 카드 피해를 받으면 때린 유닛에게 ATK 50% — **주인이 친 공격**(치명·스태미너·배율 적용), 반격에 반격 없음
- 출혈: 피해 뒤 수치 절반(내림). 피의 갈망: HP 40% 이하면 광폭(주는 피해 +20%, 흡혈 10%) 붙이고 넘으면 뗌. 낮잠: 전투 끝에 최대 HP 10% 회복

### 홍연 1단계 (2026-12-04, 설계 `docs/superpowers/specs/2026-12-04-hongyeon-cards-1-design.md`)
- 시작 덱 = 타격 ×2·방어 ×2·할퀴기·덮치기 (덮치기는 2026-12-09 추가), 패시브 = 피의 갈망·낮잠. 효과가 있는 카드: 할퀴기·덧난 상처·흡혈·사혈·광란·광기의 문턱 + 강화 (눈뜨는 피·본능의 발톱·하품·덮치기·핏빛 표식 계열은 2~4단계, 아직 효과 없음)
- 피 터뜨리기: 대상 출혈을 **최종 피해에 더함** (`DamageEffect.final_bonus` — 피해 % 배율 뒤, 방어도 앞). 들끓는 피: 이번 차례 카드 피해 기준값 +N (`StatusData.card_damage_bonus_per_stack`, 반격·상태 피해엔 없음)
- HP 소모(`HpCost`) = 피해가 아닌 HP 감소, HP 가 소모량 이하면 못 씀. SP 얻기는 최대 SP 초과 허용
- "내 차례 시작 시" 효과(문턱 3종·수혈)는 SP 회복 뒤 `DRAW_PHASE` 에 (`TURN_START` 는 SP 회복 전이라 덮임)
- 개전 키워드 = 전투 시작·덱 다시 섞을 때 덱 맨 위로 (`DeckTopRule`)
- 강화 카드의 Godot 효과는 강화 **순번**에 붙음 — 웹에서 강화 순서를 바꾸면 효과가 엇갈린다
- 헤드리스로 `.tres` 저장할 땐 `_process` 3번째 프레임에 (`_init` 에선 uid 가 빠짐)

### 홍연 2단계 — 혈안 (2026-12-05, 설계 `docs/superpowers/specs/2026-12-05-hongyeon-blood-eye-design.md`)
- 패시브 = 피의 갈망·낮잠·혈안. 혈안 `statuses/data/blood_eye.tres`: **수치 = 본능 코인**, 레벨 = `StatusInstance.level` (0~4, 전투마다 0)
- 코인: 홍연의 **카드**가 적에게 HP 피해 / 홍연이 HP 피해를 받음 / 홍연이 건 출혈이 HP 피해 — **피해 한 번마다 +1**, 광폭이면 +1 더. 방어도에 다 막히면 0, HP 감소·반격은 없음. **레벨 4 면 안 쌓임**
- 레벨업 = 내 `DRAW_PHASE` 에 코인 3→4→5→6 을 쓰고 1레벨 (한 차례 1레벨, 남는 코인 이월). `LevelUpEffect` + `LevelStep`
- 레벨 효과는 쌓임 (숨은 상태): 미몽(차례 끝 방어도 50%·이동 −1, 레벨 1 에서 떨어짐)·반개(공격 +10%)·개안(이동 +1)·충혈(출혈 걸린 적에게 주는 피해 +20%)·혈안(행동 횟수 +1 → **다음 라운드부터**, 내 차례 시작마다 최대 HP 5% 잃음 — 레벨 4 가 된 차례는 안 잃음)
- 툴팁: 다섯 단계 줄 전부, **지금 단계 줄만 노란(금색) 글씨** (`StatusInstance.highlighted_note`, 색은 `status_tooltip.tscn` 루트의 `highlight_color`)
- 본능 카드 고르기·혈안 레벨을 쓰는 카드(본능의 발톱·하품·눈뜨는 피)는 3단계 (아래)

### 홍연 3단계 — 본능 (2026-12-05, 설계 `docs/superpowers/specs/2026-12-05-hongyeon-instincts-design.md`)
- **카드 빌드** `CardData.build` (none/bleed 출혈/frenzy 광폭/survival 생존/link 연계/common 공용) — 웹 에디터엔 없는 Godot 칸 (사용자 결정 (b)), 홍연 카드 40종에 채움. 전투에서 쓴 카드의 빌드는 전투 기록(`Battle.history.build_counts`)으로 센다
- **본능 고르기**: 혈안 레벨이 오를 때마다(코인 레벨업·눈뜨는 피) 3장 중 1장. 후보 1장은 가장 많이 쓴 빌드에서, 나머지 무작위, **레벨별 깊이 제한 없음** (사용자 결정). 고른 본능은 그 전투에서 다시 안 나옴, 넘기기 없음
- 화면 (2026-12-30 새 모습, `InstinctPick`): 먹이 화면을 덮고 고르는 사람 둘레만 남으며, 아래에 본능 카드 3장. 클릭·글쇠로 고름. 고를 때까지 카드·이동·아이템·차례 끝내기·ESC 설정 창이 막힘 (`BattleSession.pick_pending` — 로직에서도 막음). 그림은 `Art_src/ui/make_instincts.py`
- 데이터: `InstinctData` (`instincts/hongyeon/<이름>.tres`, 걸 상태 `statuses/data/instinct_*.tres`), 풀 = `UnitData.instincts`. 적은 화면 없이 무작위
- 본능 10종: 송곳니·혈향·선혈·피의 맛(광폭 문턱 60%)·상처가 힘(**카드 공격**에 맞을 때 중첩, 다음 내 차례 끝에 사라짐)·버티는 짐승·죽지 않는 심장(불굴 1회 + 다음 내 차례 시작까지 HP 1 버팀)·털 곤두섬(카드 공격이면 근접·원거리 모두 반격 30%)·야행(이동 뒤 첫 공격 카드 +20%)·굶주림(처치 시, 출혈 처치 제외). 무리의 본능은 4단계 (아래)
- 본능의 발톱 = (혈안 레벨 + 1)회 (`RepeatEffect` + `StatusLevelValue`), 대상이 죽으면 남은 회 버림. 하품 계열 "미몽이면 드로우" = 수치 0 미몽도 걸린 것으로 (`HasStatusCondition.min_stacks` 0). 눈뜨는 피 = 코인 없이 레벨업 (`LevelUpEffect.free`), 레벨 4 면 HP 만 씀
- 새 범용 부품: 트리거 `source_category`, `StatusData.max_stacks`·`damage_dealt_percent_per_stack`·`requires_status_id`, `RemoveStatusEffect`, 이벤트 `DEATH_PREVENTED`, `UNIT_DIED` 의 actor = 죽인 유닛, `BlockEffect.min_percent`, `Target.SELF_AND_TARGETS`, `EnemyStacksSumValue`

### 홍연 4단계 — 표식·덮치기 (2026-12-08, 설계 `docs/superpowers/specs/2026-12-08-hongyeon-marks-pounce-design.md`)
- **표식: 출혈** `statuses/data/mark_bleed.tres` (노션 "표식"(맞으면 +50% 후 사라짐)과 다른 상태, 그건 아직 없음): 누구에게든 **행위자 있는 피해**(카드·반격)를 맞을 때마다 출혈 N(수치), **라운드당 3회**, **건 라운드가 끝나면 사라짐**. 출혈 피해로는 발동 안 함. 다시 걸면 큰 수치 유지(`StatusData.keep_higher_stacks`). 출혈의 건 유닛 = 표식을 건 유닛(`ApplyStatusEffect.by_applier`)
- 핏빛 표식 1 / 짙은 표식 2 / 사냥감 표식 1 + 사냥감(`prey_mark`, 공격받는 피해 +20% — 상태 피해 제외, 라운드 끝에 사라짐) / 피 냄새 1 + 대상 행으로 이동(지금 열 → 가장 가까운 빈 칸, 같으면 앞쪽 → 가득이면 안 감) + 1장 드로우
- **덮치기 카드** = `CardData.dash_range`(Godot 칸, 2): 카드를 끌면 내 진영의 갈 칸(지금 칸 포함, 2칸 이내, 다른 유닛 칸 통과 불가, 이동력 안 씀)이 보이고, 칸 위에 올리면 맞을 적 강조, 놓으면 이동 → 그 행 근접 대상(도발 우선)을 침. **그 행에 적이 없어도 이동만 하고 카드는 쓴 것** (사용자 결정). `Battle.play_card(..., dash_to)`, 옮긴 칸 수 = `ctx.values["dashed"]`. 이동은 BEFORE_CARD_PLAYED **앞**에 일어나 화면은 이동을 먼저 보여 주고, 공격 연출은 새 칸에서 맞을 적을 향해 재생 (사용자 요청)
- 몰아세우기: 1칸 밀어냄(`PushEffect`), 뒤가 끝·유닛이면 출혈 4 / 달려들기: 칸당 +25% (`RecordedValue.plus`) / 무리 사냥: 이번 라운드에 **홍연 외 아군**이 카드로 친 적이면 128%, 아니면 80% (`HitThisRoundCondition`, `Battle.history.attackers_this_round`)
- **무리의 본능** (본능 11종째, link): 다른 아군이 카드로 적을 치면 그 적에게 표식: 출혈 1 (`Filter.ACTOR_IS_OTHER_ALLY`)
- 덮치기 이동도 UNIT_MOVED 라 야행이 붙는다

### 궁극기 (2026-12-28, 설계 `docs/superpowers/specs/2026-12-28-hongyeon-blood-rain-rules-design.md`)
- 규칙 = `UnitData.ultimate`(CardData 그릇: 이름·설명·조건·효과만 씀), 연출 = `UnitData.ultimate_performance`. 상태 줄의 ★ 버튼, 자기 차례에 **전투당 한 번**, 비용 없음 (`Battle.use_ultimate`, `BattleUnit.ultimate_used`). 카드 사용이 아니라서 이벤트는 `ULTIMATE_STARTED/ENDED` — 카드에 반응하는 상태·기록에 안 걸림
- **홍연 = 핏빛 비** (사용자 결정): **혈안(레벨 4)이 되면** 쓸 수 있고, 게이지·지속 턴 없이 **날씨가 핏빛 비로 바뀐다** (`weather/blood_rain.tres`, 전투 끝까지, 원래 날씨는 효과째 없어짐). 노션의 게이지·3턴 유지·즉시 혈안은 안 씀
  - 피를 머금은 비: 아군의 공격 카드가 적에게 HP 피해를 주면 출혈 1 / 비에 씻긴 상처: 출혈 걸린 적에게 준 피해의 10% 회복(최소 1, 때리기 전에 출혈이 있던 적만) / 피비린내: 아군·적 모두 자기 차례에 출혈 1 (`STANDBY_PHASE` — 있던 출혈이 먼저 터진 뒤 쌓임)

### 카드
- 공격 종류: **근접**(같은 행 맨 앞 적 자동, 없으면 사용 불가) / **원거리**(상대 아무 유닛 지정) / **아군**(자신 포함) / **자신**(즉시). 빈 칸은 지정 불가
- 광역: 기준 유닛으로부터의 `Vector2i` 오프셋 배열. 인스펙터에서 5×5 격자 클릭 편집
  - **오프셋은 화면 기준** (+x = 화면 오른쪽, 2026-12-04 사용자 결정): 웹 에디터 5×5 를 전투 화면에 보이는 대로 그린다. 적 격자는 화면에서 좌우가 뒤집혀 있어 `Battle.area_targets` 가 적 편에서만 x 를 뒤집는다 (예: 적 대상 "뒤 1칸" = 화면 오른쪽 = `(1, 0)`). 소비 아이템 범위도 같음
- 분류: 공격(빨강) / 스킬(파랑) / 특수(보라) / 적 전용(검정)
- 효과: 카드당 여러 개. 종류(피해/방어도/회복) + % + 대상(범위/자신)
  - 피해·회복 = 공격 스탯, 방어도 = 방어 스탯 기준. 수치 = 스탯 × % (내림, 최소 1)
  - 전투 중엔 계산된 수치, 덱 편집 화면에선 % 표시
- **덱 코스트는 없음** (2026-11-25 사용자 결정: 웹 에디터·CardData·카드 화면에서 뺌, 예전 zip 의 cost 는 무시)
- 적도 같은 카드 규칙 사용. 적만 쓰는 카드는 **적 전용(검정)** 분류 — 플레이어 덱·보상·상점에 나오지 않음
- **연출** (2026-12-06, 설계 `docs/superpowers/specs/2026-12-06-default-card-performance-design.md`): 카드 전용 연출(`CardData.performance`) → 없으면 카드 분류에 맞는 행위자의 기본 연출(`UnitData.attack_/skill_/special_performance`) → 없으면 제자리 동작(`CardData.animation`)만. 적 전용 카드는 기본 연출 없음 (`CardPerformance.scene_for`). 홍연 = `Scenes/performances/hongyeon/hongyeon_flykick.tscn` (2026-12-26 사용자 결정, 예전 `hongyeon_attack.tscn` 은 지움)
- **연출 미리보기** (F6 `Scenes/performances/performance_preview.tscn`, 2026-12-28, 설계 `docs/superpowers/specs/2026-12-28-performance-preview-setup-design.md`): 캐릭터·카드·상대·두 칸·배경을 고르면 둘만 선 전투에서 재생. 궁극기 = `UnitData.ultimate_performance`, 왼쪽 상태 줄의 ★ 버튼(사용자 결정) — 미리보기에서는 규칙 없이 늘 눌리고(`BattleScreen.show_ultimate`) 연출만 나옴
- **히트스톱** (2026-12-07, 설계 `docs/superpowers/specs/2026-12-07-hitstop-freeze-design.md`): hit 순간 `hitstop_freeze` 초 완전 정지 → `hitstop_time` 초 `hitstop_speed` 배속 → 1배속. 공통값 `BattleScreen`(정지 기본 0), 카드별 `CardPerformance`(0 미만 = 공통값). 치명타·처치 강조는 정지·슬로모션 시간 모두 배율. 홍연 공격 = 정지 0.1 → 0.2배속 0.1초
- **임팩트 프레임** (2026-12-07, 설계 `docs/superpowers/specs/2026-12-07-impact-frame-design.md`): 연출 타임라인 Call Method 키 `impact(time)` → time 초 동안 배경을 `World/ImpactBack`(검은 판)로 덮고 행위자(연출 Actor)·맞은 대상은 실루엣(`impact_silhouette.gdshader`, 색 `BattleScreen.impact_color` 흰색), 나머지 유닛은 검게. 원래 material·modulate 로 되돌림. 연출 화면 독도 막대 시각으로 같은 모양. 설정 "화면 번쩍임"을 끄면 안 나옴. 홍연 공격은 지금 안 씀 (사용자가 키를 뺌), 각성 연출이 씀
- **순간 이동 잔상** (2026-12-07, 설계 `docs/superpowers/specs/2026-12-07-afterimage-design.md`): 연출 씬 Actor 아래 부품 `Scenes/performances/afterimage.tscn` (`AfterimageDriver`) — 한 프레임에 `min_move`(60px) 이상 움직이면 출발~도착 사이에 이동 직전 모습 반투명 잔상 `count`(3)개, `start_alpha` 0.5 → `fade_time` 0.3초에 사라짐. 잔상은 연출 씬의 부모 층, 행위자 뒤. 홍연 공격에 붙음
- **연기** (2026-12-09): 연출 씬 루트 아래에 `Scenes/performances/smoke_puff.tscn` (`SmokePuff`, `Art/vfx/smoke.png` 160×128 9장 25fps)을 놓고 2D 화면에서 자리(원점 = 연기 바닥 가운데)·Flip H·scale(그 씬 Actor scale 과 같게 = 캐릭터와 같은 픽셀 크기, 홍연 1.4)을 정한 뒤, AnimationPlayer 에 그 노드의 Call Method 트랙 → `puff` 키. 키마다 그 자리에서 복제본을 연출 씬 바깥(행위자 앞)에 재생해 연출이 끝나도 끝까지 돈다. 위치는 Home·Target 기준으로 실제 칸에 맞춰짐. 편집 씬에선 자리 잡기용으로 보이고(Frame 3) 게임·독에선 키 시각에만. 연출 화면 독은 puff 키에서 지난 시간으로 장을 그림
- **표식 이펙트** (2026-12-10): `Scenes/performances/mark_effect.tscn` = `Art/vfx/pyosik.png`(128×128 32장, PXF "처형 본능 · 단죄의 교차 절단"을 고친 것: 빨간 고리 + 십자가 커짐→줄어듦→다시 커짐→커지며 가운데부터 사라짐) 30fps 한 번. 루트는 연기와 같은 `SmokePuff` 스크립트라 연출 씬에 놓고 `puff` 키로 재생, 원점 = 캔버스 아래 가운데(대상 발밑에 놓음). 홍연 표식 연출 `Scenes/performances/hongyeon/hongyeon_mark.tscn` (0.15초에 puff + show_results, 1.1초) — 핏빛 표식과 강화 3종의 `performance` (2026-12-27)
- **할퀴기 적중** (2026-12-13): `Scenes/performances/claw_hit.tscn` = `Art/vfx/claw_hit.png`(**256×128** 11장 40fps 한 번, PXF 그래프 원본 `Art_src/vfx/claw_hit.pxf.json`). 홍연 동작 궤적이 아니라 **맞는 적 자리**에 뜨는 이펙트: 혈조 발톱 3줄(굵게 — 바깥 줄 최대 약 13.6px, 2026-12-13 "눈에 잘 안 띈다"로 1.8배)이 왼쪽 낮게 들어와 발목을 얕은 U자로 스치고 오른쪽 위로, 줄 간격이 끝으로 갈수록 벌어짐. 루트 `SmokePuff`, offset (0, −64) → 원점 = 캔버스 아래 가운데(대상 발밑). 홍연 할퀴기 연출에서 씀 (아래)
- **홍연 할퀴기 연출** (2026-12-13): `Scenes/performances/hongyeon/hongyeon_harqui.tscn` (공격 연출을 바탕으로) — 동작 `harqui`(2026-12-26 새 64px 그림 7장, **오른손** — 사용자 결정, 원본 Aseprite `hongyeon_claw`, `Art/characters/hongyeon/harqui/`). 준비 3장은 제자리, **공격 전 멈춤** = 웅크린 3번째 장 0.18~0.44초 유지 → 0.44초 낮게 쓰는 장에 대상 앞(180)으로 순간이동 + 대상 발밑 `ClawHit` puff (출발 연기 0.43) → 0.49초 위로 찢는 장에 hit·결과 → 1.05초 복귀·idle. 할퀴기 카드와 강화 3종(깊은 할퀴기·피보라·광포한 할퀴기)의 `performance`. 적중 이펙트는 기준 대상에만 (뒤 칸 대상엔 없음). `ClawHit` 은 루트 직계, 자리 = Target + (128, 0) — **Target 아래에 두면 미리보기 그림으로 취급돼 게임·독 모두에서 숨겨짐**. 눈빛 `EyeGlare` = 웅크린 3번째 장 0.18초에 앞쪽 눈 자리 (4, −70) — 멈춘 동안 번쩍
- **연타 연출** (2026-12-28, 설계 `docs/superpowers/specs/2026-12-28-instinct-claws-combo-design.md`): AnimationPlayer 에 `perform` 대신 `combo_start` / `combo_1`, `combo_2` … / `combo_finish` 를 넣으면 카드가 때린 횟수만큼 가운데를 번갈아 (횟수 − 1)번 재생한다. 간격은 `CardPerformance.combo_first_time` 0.18 → `combo_last_time` 0.12, 중간 타격의 반응은 `combo_strength` 0.4 배·히트스톱 없음. **정해진 횟수를 끝까지 때리고** (사용자 결정, 중간에 쓰러질 피해여도) hit 마다 그 타격의 숫자만, HP 는 마무리의 `show_results` 에 한 번에. 연출 화면 독에서는 못 보고 F6 연출 미리보기에서 "혈안" 레벨로 본다
- **홍연 본능의 발톱 연출** (2026-12-28): `Scenes/performances/hongyeon/hongyeon_claws.tscn` — 동작 `claws` 20장(원본 Aseprite `hongyeon_claws`, 몸 = `claws`, 붉은 잔상 = `smear` 레이어·발광, **눈도 이 동작 동안 계속 빛남** — 사용자 결정, `Emit_Eyes`), 본능의 발톱과 강화 3종의 `performance`. 네발 웅크림 → 오른손·왼손 → 뛰어올라 양손 내리찢기 → 네발 착지. 배속이 바뀌므로 장은 씬의 frame 키만 넘긴다 (frames 의 장 길이는 일부러 길게 5.0). 자국 `Scenes/performances/claw_mark.tscn`(`ClawMark`: `puff` 로 쌓고 `burst` 로 한꺼번에 터뜨림)·마무리 `claw_rip.tscn`, 그림은 `Art_src/vfx/make_claw_mark.py`. **이펙트 `puff` 트랙은 `hit` 트랙보다 위에 둘 것** — 같은 시각이면 hit 의 히트스톱(속도 0)이 복제본에 옮아 첫 장에서 멈춘다 붉은 잔상도 빛난다 (사용자 요청): 둘레의 빛무리 = `Emit_Glow` 레이어, 밝기 = 씬 `Actor/Emission` 재질(`hdr_glow`)의 `boost` 2.2
- **홍연 사혈 연출** (2026-12-28, 설계 `docs/superpowers/specs/2026-12-28-hongyeon-bloodletting-design.md`): `Scenes/performances/hongyeon/hongyeon_bloodlet.tscn` — 동작 `bloodlet` 9장(원본 Aseprite `hongyeon_bloodlet2`), 사혈과 강화 3종의 `performance` (강화별로 다르게 하지 않음 — 사용자 결정). 제자리, 0.22초 심장을 움켜쥐며 왼쪽 눈을 찡그리는 장에 결과(HP 숫자)·붉은 번쩍임·떨림·피 → 0.87초 idle. 리액션은 작게 (사용자 결정). **`hit` 를 쓰지 않는다** — hit 는 카드 대상이 반응해서 수혈을 받는 아군이 움찔한다. 번쩍임·떨림은 `Actor:modulate`·`Actor:position` 트랙. 피는 `Scenes/performances/blood_seep.tscn`(튀었다가 손으로 휘어 돌아오는 꼬리 줄기 15장, `SmokePuff`, 그림은 `Art_src/vfx/make_blood_seep.py`)
- **홍연 광란 연출** (2026-12-28, 설계 `docs/superpowers/specs/2026-12-28-hongyeon-frenzy-spears-design.md`): `Scenes/performances/hongyeon/hongyeon_frenzy.tscn` — 동작 `frenzy` 13장(원본 Aseprite `hongyeon_frenzy`), 광란과 강화 3종의 `performance`. 심장에서 뿜은 피가 곧장 공중에서 얇은 꼬챙이로 굳어 적 몸 가운데(`SpearAim`)로 **일직선으로** 날아가 한꺼번에 박힌다 (모두 사용자 결정, 바닥 웅덩이는 해 보고 뺌). 꼬챙이 수 = `BloodSpears.count_for`(1 + 잃은 HP 10% 단계), 값은 `PerformanceStep.missing_hp`(카드를 쓴 순간) → `CardPerformance.missing_hp`. `blood_spears.tscn` 은 **`time` 속성 트랙 하나로 그린다** (히트스톱에 같이 멈추고 막대를 끌어도 보임) — 시각은 그 인스펙터에 있고 `hit`·`show_results` 키와 맞출 것. 그림 `Art_src/vfx/make_blood_spear.py` — 돌리면 픽셀이 깨져서 각도 17개(0~64도, 4도 간격)를 미리 그림
- **홍연 각성 연출** (2026-12-28, 설계 `docs/superpowers/specs/2026-12-28-hongyeon-awakening-design.md`): `Scenes/performances/hongyeon/hongyeon_awaken.tscn` — 광기의 문턱과 강화 3종의 `performance`. **동작 그림 없이 이펙트만** (사용자 결정): 핏줄기가 휘어 모이다 0.40초에 터짐, 2.1초. 그림은 홍연 뒤 `Back`·앞 `Front` 두 겹(44장, `Art_src/vfx/make_awakening.py`), `frame` 키로 넘긴다. `hit` 없음. 홍연에게 비치는 붉은 빛 = `Actor/RedLight`(`red_light.gdshader`), 세기는 `modulate` 알파 키 (불꽃이 꺼진 뒤 천천히 식음 — 사용자 결정)
- **홍연 궁극기 핏빛 비 연출** (2026-12-28, 설계 `docs/superpowers/specs/2026-12-28-hongyeon-blood-rain-performance-design.md`): `Scenes/performances/hongyeon/hongyeon_blood_rain.tscn` = `UnitData.ultimate_performance`, 동작 `ult` 12장(원본 Aseprite `hongyeon_ult_swing`), 5.7초. 규칙은 위 "궁극기". 비·핏물은 `blood_rain.tscn` 의 `time` 하나로 그리고 (핏물 = 두께 그림 `Shape` 를 웅덩이와 유닛 반사가 같이 읽음, 은은한 반사 0.22 — 사용자 결정, 설계 `docs/superpowers/specs/2026-12-29-blood-pool-quality-design.md`), 끝나면 `CardPerformance.stay` 로 옅은 비가 남는다 (전투를 새로 시작하면 지워짐). **궁극기가 날씨를 바꾸면 원래 날씨는 효과도 모습도 없어진다** (사용자 결정): 모습은 연출의 `clear_weather(time)` 키(1.42초), 효과는 `Battle.set_weather`. 핏물은 배경 씬의 숨은 Polygon2D `FloorArea`(그룹 `floor_area`) 안에만 — 새 배경에도 넣을 것. 점을 바닥 그림의 경계에 맞추고, 화면 끝까지 가는 바닥은 점을 화면 끝에 붙인다(그만큼 화면 밖으로 이어 그림). 고친 뒤 눈 아이콘은 꺼서 저장
- **궁극기는 본인·대상 유닛 빼고 전부 흐려지고 약간 어두워지며 시작** (2026-12-28 사용자 결정): `Scenes/performances/ultimate_focus.tscn`(`UltimateFocus.amount`)을 연출 씬에 넣는다. UI 층도 같이 흐려짐(그룹 `ultimate_blur_ui`). 밤 배경에서 캐릭터가 묻히면 `Actor/Lift`(조명 안 받는 그림 겹치기)를 쓴다
- **모여드는 기운은 꼬리 줄기로** (2026-12-28 사용자 결정): 앞이 굵고 밝고 꼬리로 갈수록 가늘고 어두우며 휘어 들어온다. 네모 조각·직선으로 그리지 말 것. 그림은 `Art_src/vfx/stream_brush.py` 의 `stroke` 로, 코드로 그리는 것은 `HealOrbs`·`BloodSpears` 참고
- **홍연 날아차기 연출** (2026-12-26): `Scenes/performances/hongyeon/hongyeon_flykick.tscn` — 동작 `flykick` 11장, 덮치기와 강화 3종의 `performance`. 웅크린 3번째 장 0.12~0.34초 멈춤 → 0.38초 뜬 장에 대상 앞(180)으로 순간이동 → 0.43초 차는 장에 hit·결과 → 0.63초에 바로 제자리로 복귀해 **제자리에서** 착지 3장 → 1.00초 idle (사용자 결정, 공중 2장 6·7번은 안 씀). **그림은 64×64 칸 안에서 좌우로 움직이지 않고 이동은 연출 씬이 맡는다**, 뜬 높이만 그림에 있음 (사용자 결정). `flykick` 장 길이 = 씬의 frame 키 간격이라 시간을 바꾸면 본체·발광 frames 도 같이 바꿀 것
- **홍연 덧난 상처 연출** (2026-12-27): `Scenes/performances/hongyeon/hongyeon_wound.tscn` — 동작 `wound` 8장(원본 Aseprite `hongyeon_wound`), 덧난 상처와 강화 3종의 `performance`. 표식처럼 뒤로 돌아 0.24초 손을 펴 뻗음 → 0.31~0.54초 멈춤(시작에 눈빛) → 0.54초 움켜쥐는 장에 hit·결과·피 → 0.60초 당김 → 1.17초 idle. 제자리, `knockback` 0 (손이 닿지 않음). 멈춤이 시작될 때(0.31초) `ScarBurst` 가 달아오르기 시작해 7번 장이 타격과 맞고, 0.54초에 `BloodBurst` 가 홍연 쪽으로 뿜는다 (사용자 결정: X자 흉터 + 피는 파티클). 주먹에는 `FistClench`(`Scenes/performances/hongyeon/fist_clench.tscn`, 그림은 `Art_src/vfx/make_fist_clench.py`) 가 0.41초부터 붉은 기운을 적 쪽에서 빨아들이다 0.54초에 번쩍. 공통 피격 이펙트(흰 고리·불똥)는 `CardPerformance.no_hit_effect` 로 끔 (사용자 결정)
- **홍연 흡혈 연출** (2026-12-27, 사용자 결정: 물어뜯기 대신 찌르고 확 뽑기): 동작 `rip` 8장(원본 Aseprite `hongyeon_rip`), 0.36초 대상 앞(176)으로 순간이동 → 0.37초 찌르기(첫 hit) → 0.56초 뽑기(둘째 hit·결과·피) → 1.04초 복귀 → 1.28초 idle. 씬 2개: `hongyeon_drain.tscn` = 회복이 있는 흡혈·탐식 (같은 동작 뒤 1.08초부터 적에게서 빛나는 **붉은** 줄기가 날아옴 `heal_orbs.tscn` + 1.52초 몸에 회복 빛 `heal_glow.tscn` — 사용자 결정: 피가 빨려 드는 게 아님), `hongyeon_rip.tscn` = 회복이 없는 피 터뜨리기·들끓는 피 (거기서 끝). **동작을 고치면 두 씬을 같이 고칠 것.** 3번 장은 손끝을 잘라 적 몸에 박혀 보이게 함. `HealOrbs` 는 받는 쪽 몸에 놓고, 나오는 자리는 루트 직계 Marker2D 를 `source` 에 넣는다 (둘 다 실제 칸 자리에 맞춰짐)
- **홍연 하품 연출** (2026-12-27, 사용자 결정: 약간 유머로 이불 덮고 엎드려 자기): `Scenes/performances/hongyeon/hongyeon_yawn.tscn` — 동작 `yawn` 16장(원본 Aseprite `hongyeon_yawn`), 하품과 강화 3종의 `performance`. 제자리, `hit` 없음. 0.30초 이불을 두른 장에 결과(쉴드) → 0.86초 엎드리며 먼지(`SmokePuff` ±80) → 1.10초부터 콧방울·Z → 1.95초 터짐 → 2.12초 idle. 장 길이 = 씬의 frame 키 간격. 콧방울·Z 는 그림에 합쳐져 있고(Aseprite `fx` 레이어), Z 는 밤에도 보이게 발광. 이불은 붉어도 발광이 아님
- **에너지 쉴드** (2026-12-28, 설계 `docs/superpowers/specs/2026-12-28-energy-shield-effect-design.md`): 공통 `BattleScreen.shield_effect` = `Scenes/performances/shield_effect.tscn` (`ShieldEffect` + `shield_effect.gdshader`, 비우면 끔). 얻을 때 0.8초(육각 칸이 켜졌다 흩어짐, 밝은 파란 외곽선이 은은하게 빛남 — 사용자 결정), 막을 때 0.25초(맞은 쪽이 또렷하고 반대쪽으로 투명, 테두리 없음 — 사용자 결정). 막은 양 = `BattleEvent.blocked`. **막도 연출이라 끝날 때까지 다음 행동을 막는다** (사용자 결정): `PerformanceQueue.hold_until_freed(node)` — 연출 씬 밖의 이펙트를 기다리게 할 때 쓴다. 화면 테스트에서 바로 결과를 보려면 `shield_effect = null`
- **X자 흉터** (2026-12-27): `Scenes/performances/scar_burst.tscn` = `Art/vfx/scar_x.png`(128×128 19장 30fps, Pixel Composer 원본 `Art_src/vfx/scar_x.pxc`·`make_scar_x.py`) — 0~6장 달아오름, 7번 장 터짐, 검붉게 남았다 사라짐. 루트 `SmokePuff`, 원점 = 대상 발밑
- **반짝임** (2026-12-27, 사용자 요청): `Scenes/performances/glint_burst.tscn` (`BloodBurst` 스크립트, 더하기 블렌드 `Halo` 빛무리·`Stars` 십자별) — 덧난 상처 0.54초에 X자(`ScarGlint`)·주먹(`FistGlint`). X자·주먹 그림의 밝은 픽셀은 `Scripts/performances/hdr_glow.gdshader`(`boost`)로 HDR 까지 올림. **빛 번짐은 `BattleMood` 가 있는 배경(산 신사)에만 있어서** 다른 배경에서는 HDR 만으로는 안 번짐 → 빛나 보이게 하려면 반짝임 부품을 같이 쓸 것
- **피 튀기기** (2026-12-27): `Scenes/performances/blood_burst.tscn` (`BloodBurst`, CPUParticles2D `Jets` 줄기·`Drops` 방울) — 연기와 같이 연출 씬에 놓고 `puff` 키. 양·속도·방향은 인스펙터에서. 색은 `Art/vfx/blood_jet.png`·`blood_drop.png` 에 있고 `color_ramp` 는 어두워지기만 함 (HDR 화면이라 파티클 색에 빨강을 넣으면 분홍으로 뜸). 연출 화면 독은 ▶ 로 키를 지날 때만 보임
- **눈빛 번쩍** (2026-12-11, 설계 `docs/superpowers/specs/2026-12-11-eye-glare-design.md`): `Scenes/performances/eye_glare.tscn` (`EyeGlare`) = 둥근 빛 `Glow` + 가로 빛줄기 `Streak` (원형 그라데이션, 더하기 블렌드, 붉은색) → AnimationPlayer `glare` 0.35초. 연기와 같이 연출 씬에 놓고 `puff` 키. 색·크기는 씬의 그라데이션·scale·`glare` 키에서. 연출 화면 독은 원본 노드의 `glare` 로 `preview_at`. 홍연 표식 연출 0.45초(가리키기 시작, 6번째 장 눈 픽셀) 자리 (29, −129)
- **순간이동 충격파** (2026-12-10): `Scenes/performances/shockwave_puff.tscn` = `Art/vfx/chunggyuk.png`(128×128 12장 35fps, PXF "방패치기 · 밀쳐내기"에서 먼지·고리 안 별 모양을 빼고 흰색·1.8배, 세로 고리가 캔버스 왼쪽(뒤)으로 밀려나며 퍼짐). 연기와 같은 `SmokePuff` 스크립트, 원점 = 발밑. **지금은 안 씀** — 홍연 공격 연출에 넣어 봤다가 사용자가 뺌. 쓰려면 연출 씬에 놓고 `puff` 키. **멀리 갈 때만**: `SmokePuff.min_travel`(연출 좌표 px, 0 = 항상) — `CardPerformance.stage_distance()`(행위자 → 기준 대상)가 이보다 짧으면 안 나옴 (시험 전투: 붙은 적 168~208, 적 둘째 열 330~, 설계 `docs/superpowers/specs/2026-12-10-shockwave-min-travel-design.md`). 연출 루트 직계 자식만 거리에 맞춰 옮겨지므로, 다른 이펙트에서 고정 px 떨어뜨리려면 그 자식으로 둔다
- **피격 불꽃** (2026-12-09, **지금은 안 씀** — 사용자가 뺌, 공통 `BattleScreen.hit_effect` 비어 있음): `Scenes/performances/hit_spark.tscn` (`Art/vfx/hit-spark.png` 64×64 8장 60fps, scale 1.4, offset (0, −50) = 화면에서 발밑 위 70px, 루트 `OneShotEffect` = 한 번 재생 후 스스로 지움). hit 때 대상 유닛 가운데. 연출 화면 독도 hit 키에서 지난 시간으로 적 자리에 그림 (이펙트 씬 루트가 AnimatedSprite2D 일 때)
- **피격 불똥** (2026-12-09): 공통 `BattleScreen.hit_effect` = `Scenes/performances/hit_burst.tscn` (`HitBurst` = 흰 충격파 고리 `Ring`(얇은 흰 띠 원형 그라데이션·더하기 블렌드, AnimationPlayer `ring` 0.18초: 0.2→1.0배, 0.06초까지 불투명 후 사라짐 — 더 크면 같은 흰색 불똥이 고리 띠에 겹쳐 묻힘) + `Sparks` CPUParticles2D one shot = 충격파 느낌 (2026-12-10): 35개, 끝만 밝은 혜성 꼬리(3×18 그라데이션 텍스처: 꼬리 투명 → 0.8 지점 알파 0.35 → 머리 흰색, Align Y, 크기는 1 → 0 고르게 작아짐), 0.25초, 퍼짐 80°, 중력 없음, 속도 900~1300 을 damping 4000~6000 으로 급정지, 흰색→투명, **Local Coords 켬** — 끄면 화면 배율이 걸린 곳(창 크기·독)에서 엉뚱한 자리에 그려져 안 보임). 피격 이펙트 자리 = 대상 **캐릭터 그림 가운데**(`UnitToken.sprite_center`, 독도 같음). 전투 화면이 이펙트를 띄울 때 `set_direction` 이 있으면 행위자 → 그 대상 방향(`BattleScreen.effect_direction`)을 줘서 대상 뒤쪽으로 튐. 연출 화면 독은 ▶ 로 hit 키를 지날 때만 적 자리에 띄움(무작위라 막대 끌기엔 없음). 값은 씬의 Sparks 인스펙터에서
- **방향 있는 화면 흔들림** (2026-12-07, 설계 `docs/superpowers/specs/2026-12-07-directional-shake-design.md`): hit·쓰러뜨림·치명타 흔들림은 공격 방향(행위자 → 맞은 대상 평균, `BattleScreen.hit_direction`)으로 세기만큼 밀렸다가 그 축으로 `shake_cycles`번 왕복하며 줄어듦, 옆은 세기 × `shake_side` (스크립트 기본 1·0.1, 사용자가 씬에서 shake_side 0.3 으로) — 둘 다 전투 화면 씬 `BattleScreen` 인스펙터 값. **카메라 밀어 주기**: hit 때 화면 전체가 공격 방향으로 `camera_push` px 쏠렸다(앞 20%) 돌아옴, `camera_push_time` 0.25초. 카드별 `CardPerformance.camera_push`(0 미만 = 공통값, 공통 기본 0 = 끔). 홍연 공격 = 40
- **피격 찌그러짐** (2026-12-09, 설계 `docs/superpowers/specs/2026-12-09-hit-squash-design.md`): hit 때 맞은 대상(행위자 제외) 그림이 발밑 기준 `BattleScreen.squash` (1.15, 0.85) 배 → `squash_return` 0.25초 elastic out 으로 원래 크기 (`squash_at`, 독도 같은 곡선). 카드별 `CardPerformance.squash`(0 이하 = 공통값)·`squash_return`(음수 = 공통값). 히트스톱 영향 없음
- **홍연 공격 준비 동작 완급** (2026-12-07, 사용자 선택 A): 3번 0 → 4번 0.06 → 5번(가드) 0.12~0.36초 멈춤 → 0.36초 6번 장에서 순간 이동 → 7번 0.39 → 8번 0.42 → 9번 0.45(타격). 타격 시각은 그대로. 방향 없으면 예전처럼 무작위. 연출 화면 독도 같음
- **적 행동 예고 화면** (2026-12-08): 적 머리 위 아이콘(`UnitToken` 의 `IntentRow`, 종류 = `EnemyIntent.kind_of` 공격>방어>이동>기타, 그림 `Art/ui/ink/icons/`, 옆에 맞을 피해) → 마우스를 올렸을 때만 적 머리 위 카드(`EnemyCard`, 좁으면 옆) + 지금 대상 강조 + 맞은 뒤의 HP + 적 → 대상 바닥 화살표(`TargetArrow` 공용, 카드·아이템 조준 중이 아닐 때, 대상이 자신이면 없음)
- **조준 강조** (2026-12-29, 설계 `docs/superpowers/specs/2026-12-29-aim-focus-design.md`, 모두 사용자 결정): 카드·아이템을 조준하는 동안 본인(크림색)과 **맞는 유닛 전부**(적 빨강·아군 하늘색)에 아웃라인, 배경과 나머지 유닛은 20% 어둡게(흐림 없음). 범위 칸은 **화살표가 닿은 뒤에만** — 고를 수 있을 뿐인 유닛·칸은 미리 표시하지 않는다 (덮치기의 갈 칸은 미리 보임). 맞는 유닛은 `BattleScreen._aim_hits` 한 곳에서 규칙과 같은 함수로 구한다. 부품: `TargetOutline`(유닛 박스 `Sprite/Outline`, 화면에서 늘 3px), `UnitToken.dim`(`self_modulate` 의 색만), `AimVeil`(`World` 안, 배경 위·유닛 아래, 범위 칸을 그 위에 다시 그려 밤에도 보임)
- **드로우 연출** (덱·묘지 뭉치는 2026-12-30 부터 둘 다 오른쪽 아래. 2026-12-10, 설계 `docs/superpowers/specs/2026-12-09-card-draw-animation-design.md`): 뽑힌 카드가 덱 뭉치(`%DeckPile`)에서 뒷면으로 `draw_interval` 0.07초 간격 출발 → `draw_fly_time` 0.25초 감속 비행 → `draw_flip_time` 0.1초 뒤집기 (`BattleScreen` 인스펙터 "드로우 연출", `draw_fly_time` 0 이하 = 끔, `draw_sound` 비어 있음). 손패(`%Hand`, 일반 Control)는 카드 노드를 지우지 않고 새 손패와 순서대로 짝지음(`HandLayout.pair_up`), 늘고 줄면 미끄러짐. 날아오는 카드는 마우스로 못 고름. 새 차례·주인 바뀜이면 노드 전부 새로. 덱 뭉치 장수 = 실제 덱 + 아직 출발 안 한 장. 헤드리스로 `battle_screen.tscn` 을 pack 하면 `IntentCard` 에 card_view 의 local_to_scene 스타일 덮어쓰기가 생기므로 지울 것
- **묘지 연출** (2026-12-10, 사용자 결정 A): 쓴 카드는 공격 연출을 기다리지 않고 **놓는 즉시** 손패에서 빠져 오른쪽 묘지 뭉치(`%DiscardPile`, "묘지 N" — 예전 "버린 카드 N")로 `discard_fly_time` 0.3초 날아감(작아지며 기울어짐), 남은 카드는 미끄러짐. 차례 끝 손패도 `discard_interval` 0.04초 간격으로 묘지로. 제외(소멸) 카드는 그 자리에서 흐려지며 사라짐. 묘지 숫자는 도착한 장만 셈. 손패에서 빠진 카드는 `_release_card` 가 정함(`BattleScreen` 인스펙터 "묘지 연출")
- 카드 대체: **손패에 있는 동안만** 대체 카드로 보이고 사용됨. 사용 후 묘지(버린 더미)·제외로 갈 때는 원래 카드로 돌아감 (2026-11-04)
- 키워드: 카드에 마우스를 올리면 카드 오른쪽에 키워드 이름과 설명이 뜬다 (웹 에디터와 같은 동작). 데이터는 `CardData.keywords`(id) → `cards/keywords/<키워드 이름>.tres`(KeywordData, 겹치면 `_<id>`). 찾을 때는 `KeywordData.find(dir, id)` 로 파일 안의 id 기준

### 스탯
- HP, SP, 공격, 방어, 속도, 이동속도, 치명확률, 치명피해, 어그로, 스태미너, 행동 횟수
- 속도 = 행동 순서(클수록 먼저), 이동속도 = 자기 차례에 격자에서 움직일 수 있는 칸 수 (상하좌우 한 칸 = 1, 기본 2)
- **속도는 최소~최대 범위**. 매 라운드 행동 횟수만큼 행동마다 따로 굴리고, 감속·가속 보정은 굴린 값에 적용. 라운드 중 속도가 바뀌면 남은 행동 즉시 재정렬 (2026-11-04)
- 드로우: 차례 시작(드로우 페이즈)에 덱이 비면 버린 더미를 섞어 채움. **행동 중 드로우(카드 효과 등)는 덱이 비면 못 뽑음** (2026-11-04). 제외 더미는 절대 섞지 않음
- **행동 횟수** 스탯: 한 라운드에 행동하는 횟수(버프·장비로 변경 가능). **행동 하나 = 온전한 차례 하나** (SP 회복 → 드로우 → 행동 → 손패 전부 버림)
- **격자 크기는 전투마다 데이터로 지정**. 행 수는 양쪽 공통, 열 수는 편마다 다를 수 있음 (기본 3행×4열)
- **HP 는 항상 0 ~ 최대 HP** (2026-11-16): 피해 이벤트 도중에도 음수가 되지 않고, 최대 HP 가 줄면(버프 종료 등) 현재 HP 도 거기까지 내려감. `BattleUnit.hp` 의 setter 가 맞춤
- 방어 스탯은 받는 피해를 줄이지 않음 (방어도 계수용)
- 치명타는 피해 효과에만, 대상마다 개별 판정
- 어그로: 적의 원거리 공격 대상은 살아 있는 아군의 어그로 비율로 가중 랜덤 (모두 0이면 균등, 2026-11-05)
- 적 행동 예고 (2026-12-08, 설계 `docs/superpowers/specs/2026-12-08-enemy-intent-design.md`): 라운드 시작에 행동 수만큼 카드를 미리 꺼내 `BattleUnit.intents` 에 둠 (일반 = 덱에서, 보스 = 순서대로). 차례엔 그 카드만 씀. **대상은 실시간** (`Battle.intent_origin`): 근접 = 지금 같은 행 맨 앞, 원거리 = 기억한 대상(고를 수 없게 되면 그 자리에서 다시 고름), 아군·자신 = 자신. 대상이 없거나 못 쓰면 **행동 취소** (예전 "한 장 더 뽑기" 규칙은 없앰). 적에게는 카드 대체 없음
- **칸 공격 / 지목 공격** (2026-12-24, 설계 `docs/superpowers/specs/2026-12-24-tile-strike-design.md`): 적의 원거리 공격 카드마다 `CardData.tile_strike`(Godot 칸)로 정함. 켜면 라운드 시작에 붉은 칸(모양 = `area`, 격자 밖은 버림)을 정하고 그 칸만 침 — 비면 빗나감, 다른 아군이 서 있으면 그 아군이 맞음, 도발·은신과 상관없음. 붉은 칸은 예고 아이콘에 마우스를 올린 동안만, 그 공격 하나만 보임 (사용자 결정). 끄면 고른 아군을 따라감(못 막음). 근접은 그대로(같은 행 맨 앞, 다른 행으로 안 쫓아감). 회피하면 카드를 뽑는 보상은 첫 원정만(`Battle.dodge_rewards`). 적 전용 카드는 `cards/enemy/<배경>/`
- 장비 공격 보너스는 공격 스탯에 가산. **장비는 착용하고 있으면 항상 적용** (전투 밖에서도, 2026-11-04)
- 양쪽이 동시에 전멸하면 패배 (2026-11-10)
- 아군이 자기 차례에 죽으면 그 차례는 바로 끝나고 다음 차례로 넘어감 (엔드 페이즈 없이, 2026-11-16)
- 살아 있는 유닛 전원의 행동 횟수가 0 인 라운드는 아무도 행동하지 않고 다음 라운드로 넘어감 (2026-11-16). 100 라운드 연속이면 진행을 멈춤 (`BattleTypes.EMPTY_ROUND_LIMIT`)
- **전투 기록** (2026-12-10, 설계 `docs/superpowers/specs/2026-12-10-battle-history-design.md`): 카드 사용·피해는 `Battle.history`(`BattleHistory`, 라운드 번호 포함)에 이벤트 전에 적는다. "이번 라운드/전투에 ~했나" 조건은 유닛에 변수를 늘리지 말고 여기에 질문 함수를 더한다
- **상태로 생긴 피해(출혈 등)는 아무도 준 것이 아님**: 건 유닛은 기억만 하고(필터용), 스태미너 회복·치명 없음 (2026-11-04)

### 컷신·대사 (2026-12-11, 설계 `docs/superpowers/specs/2026-12-11-cutscene-dialogue-design.md`)
- **대사 표** `dialogue/<이름>.csv`, 열 = `keys,_speaker,_expression,_memo,ko,en`. `_` 로 시작하는 열은 Godot 번역이 무시하고 우리 표 읽기(`DialogueTable`)가 씀 (말하는 사람 id·표정·메모). 이름은 `dialogue/names.csv` (`NAME_HERO` 등)
- 새 CSV 는 가져오기 후 생긴 `.translation` 을 project.godot 번역 목록(`internationalization/locale/translations`)에 등록. **en 열이 비어 있으면 Godot 이 `.en.translation` 을 만들지 않음** — 영어를 채운 뒤 다시 가져오기 하고 en 파일도 등록
- 언어: `ko`·`en` (`GameSettings.LANGUAGES`, `GameSettings.locale` 저장 `user://settings.cfg` [language]). 번역이 비면 **fallback ko**, 칸이 비면 경고(`Cutscene.last_warning`). 언어 줄은 **타이틀 설정 창에만** (`SettingsPanel.show_language`, 사무소·전투 설정엔 없음)
- **컷신 씬 만드는 법** (`Scripts/cutscenes/`): 루트 `Cutscene`(`dialogue_csv`·`next_scene`) / 배우 `CutsceneActor`(`speaker_id`·`bubble_offset` 기본 (0, −150)) / `%AnimationPlayer` 의 애니메이션 `play` / `%BubbleLayer`(CanvasLayer) / `play` 에 Call Method 트랙 `say(키)` / `Camera`(Camera2D, 960·540 — 16:9 가 아닌 창에서 그림을 가운데로) / `Frame`(`Scenes/ui/cutscene_controls/cutscene_frame.tscn`, 위아래 먹). 트랙 순서는 상관없음 (재생기가 멈춤을 다음 프레임으로 미루고, 같은 프레임의 say 는 줄 세움). 끝나면 `finished` → `next_scene`
- **SpeakerData** `dialogue/speakers/<id>.tres` (`name_key`·`portraits`): portraits 가 비면 일반 말풍선, 있으면 일러스트 말풍선(표정 키로 고름)
- **말풍선** (`Scenes/ui/speech_bubble/`): 한 글자씩 찍힘. 클릭·스페이스·엔터 = 찍는 중이면 끝까지 보임, 다 찍혔으면 다음 (▼ 표시). 흰 상자 안에 이름과 말, 폭은 고정(`plain_text_width`·`portrait_text_width`)이고 높이만 줄 수를 따름. 배우 머리 위, 화면 밖으로 안 나가게 맞춤
- **숨기기·자동·기록·건너뛰기** (2026-12-12): 컷신 씬 루트 아래에 `Scenes/ui/cutscene_controls/cutscene_controls.tscn` 을 이름 `Controls`·고유 이름(%)으로 넣으면 됨 (새 컷신에도 넣을 것, 없어도 재생은 됨). 숨기기 = 말풍선·버튼 감춤, 아무 클릭·키로 되돌림(그 입력은 대사를 안 넘김). 자동 = 다 찍힌 뒤 `auto_delay` 1초 + 글자당 0.04초 뒤 넘김(`Cutscene` 인스펙터), 숨긴 동안은 멈춤. 기록 = 지난 대사 창(열린 동안 게임 일시정지, ESC 로 닫음). 건너뛰기 = 확인 없이 바로 끝
- **튜토리얼 씬 1~3** (2026-12-12, 대사 확정본): `scene_01_orphanage`(22줄) · `scene_02_first_office`(19줄, 앞에 "4년 후" 자막 `UI_CUTSCENE_FOUR_YEARS_LATER`, 거리 → 사무소 → 방) · `scene_03_train`(14줄). **서로 이어지지 않고** 하나가 끝나면 사무소로. 배경 그림은 `Art/backgrounds/cutscenes/` (2026-12-12, 1920×1080 에 맞춰 늘림), 씬 1 창문 불은 `window_light.gdshader` 조각이 끔, 씬 2 거리 그림엔 주인공이 그려져 있어 그동안 `Actors/Hero` 를 숨기고 말풍선은 `Outside/PaintedHero` 위에 뜸 (같은 화자가 둘이면 보이는 배우 우선). 아이·간식 카트 그림은 임시. **보는 곳은 사무소 일지(07)뿐** (2026-12-12 사용자 결정: 테스트할 때마다 뜨지 않게, 새 게임은 바로 사무소로) — `Scenes/ui/office_screen/journal.tscn` 의 사진(`JournalPhoto`)에 제목 키·컷신을 채우면 열림(비면 먹에 잠긴 사진), 다 보면 일지가 열린 채 돌아옴(`OfficeScreen.reopen_index`). 저장이 없어 전부 열려 있음. 화자 id: `hero`·`kid_a`(네드)·`kid_b`(토비)·`holt`·`brandt`·`ines`
- 대사 안의 `{player_name}` 은 주인공 이름으로 바뀐다 (`Cutscene.line_text`). 이름 입력이 아직 없어 지금은 `NAME_HERO`
- 표정 이름(`_expression`): neutral·smile·happy·embarrassed·worried·angry·sad·surprised. 그 표정 그림이 없으면 기본(`""`) 그림
- 컷신 배경 판(ColorRect·TextureRect)은 Mouse Filter 를 Ignore 로 (아니면 클릭으로 대사가 안 넘어감)
- **내보내기 프리셋을 만들 때 include filter 에 `*.csv` 추가** (dialogue 표 읽기용 — 아직 프리셋 없음. 빠뜨리면 `_speaker` 열을 못 읽어 말하는 사람이 id 로, 일반 말풍선으로 나옴)

### 다국어 (2026-12-11~12, 설계 `docs/superpowers/specs/2026-12-11-localization-design.md`)
- **데이터 글** (카드·키워드·장비·소비 아이템·상태·본능·유닛·의뢰·레벨 단계): 옛 `name_ko`/`name_en`/`description_ko` 류는 없앴고 `*_loc: Dictionary[String,String]`(`name_loc`·`description_loc`·`line_loc` …) + 읽는 함수 `loc_*()` → 전부 `Loc.pick`(`Scripts/util/loc.gd`): 지금 언어 전체 → 앞 2글자 → `ko` → `""`. 글을 읽는 곳은 필드 말고 항상 `loc_*()` 로
- **화면 글자**: 키 `UI_<화면>_<무엇>` + `i18n/ui.csv` (`keys,_memo,ko,en`, `_` 열은 번역이 무시). **새 화면 글은 반드시 키로** (하드코딩 한글·영어 금지). `%` 자리표시자가 2개 이상이면 (숫자든 글이든) `%d %d` 대신 `{name}` + `String.format`. ui.csv 를 고치면 다시 가져오기 후 새로 생긴 `.translation` 을 project.godot 번역 목록에 등록
- 검사 `tests/i18n/test_ui_keys.gd`: `"UI_…"` 글자가 ui.csv 에 있는지·ko 비어 있지 않은지·자리표시자 일치. 한글 하드코딩 검사는 끝낸 파일만(`DONE_FILES`·`DONE_SCENES`), 의도한 한글은 줄 끝에 `# i18n-ignore`(.gd 만)
- 꾸밈용 영어 줄이 번역된 줄과 겹치면 `KoOnlyLabel`(`Scripts/ui/ko_only_label.gd`)로 — ko 일 때만 보임. 메뉴 항목은 `title_key`(번역) + `subtitle`(꾸밈 영어, 번역 제목과 같으면 숨김)
- **카드 가져오기**: zip 의 언어 묶음을 그대로 `*_loc` 에 담는다. **다시 가져오면 묶음 통째로 교체** — Godot 에만 넣은 추가 언어(예: ja)는 zip 에 없으면 사라짐. **내보내기**는 `ko`+`en` 만 씀
- **긴 글 시험**: 실행 인자 `-- --loc-pseudo` (`--` 뒤) = 데이터 글은 긴 가짜 글로(`Loc.pseudo`), 화면 글자는 엔진 의사 번역(40% 길게)으로 늘림 — 넘침·줄바꿈 확인용 (`GameSettings._ready`)
- 데이터(카드·의뢰 등)의 영어는 아직 거의 없음 → 영어로 바꾸면 한글로 fallback. 화면 글자 영어(`ui.csv` en)는 구현하며 채움, 사용자 검토 대상
- 미룬 것: 가짜 글에서만 의뢰 게시판 탭이 닫기 꼬리표와 겹치고 전투의 "이동" 버튼 글이 잘림
- 가짜 글 모드는 코드가 `tr()` 로 넣은 글을 두 번 의사 번역할 수 있음 (길이가 실제보다 과장됨)
- 인스펙터에서 `*_loc` 설명 딕셔너리는 한 줄로 편집한다 (여러 줄 글은 `\n` 으로)

### 아직 미구현/미정 (구현 전 확인 필요)
키워드(버리기·연결 등), 덱 장수 제한, 2층 이상·공허 깊이, 이벤트 내용 늘리기, 휴식에서 카드 강화, 엘리트 적 구성·보상, 장비 강화, 다른 캐릭터의 궁극기, 패시브, 흐트러짐 게이지, 친밀도·협공, 장비 숙련도·등급(노말→레어→유니크→유물)

## Project Structure
```
res://
  Scripts/       # 모든 게임 스크립트(.gd) — 사용자 결정. 안은 기능별 폴더
    battle/      #   전투 로직 (턴, 피해, 상태, 이벤트)
    cards/       #   카드 데이터·비용·조건·효과·배율 부품
    statuses/    #   상태·보정·트리거·장비
    items/       #   소비 아이템 데이터·가방
    shop/        #   상점 진열·거래 로직, 상점 설정
    stage/       #   의뢰 진행 (공허 지도, 결정·등불, StageRun, 공허 조각 지갑)
    ui/          #   화면 스크립트 (card_view, card_gallery …)
    cutscenes/   #   컷신 재생기·배우·대사 표·화자 데이터
    util/        #   공용 도우미 (`Loc` 다국어 글 고르기)
  cards/         # 카드 데이터 .tres (data/<덱>/, keywords/, art/) — 카드 가져오기로 생성
  statuses/      # 상태(data/)·장비(equipment/)·상태 전투 이펙트 SpriteFrames(effects/) .tres
  items/         # 소비 아이템 .tres (consumables/)
  shop/          # 상점 설정 .tres (shop_data.tres)
  stage/         # 공허 지도 숫자·결정 .tres (explore_data, crystals/)
  i18n/          # 화면 글자 번역 표 (`ui.csv` + 가져온 .translation)
  dialogue/      # 대사 CSV(+가져온 .translation)·화자 데이터(speakers/)
  weather/       # 전투 날씨 .tres (WeatherData)
  battles/       # 전투 데이터 .tres (test_battle, boss_battle)
  entities/      # 캐릭터·적 데이터 .tres — 유닛마다 폴더 (units/<이름>/, units/enemies/<배경>/<이름>/, 2026-12-22). 시험 유닛은 units/test/
  Scenes/        # 모든 씬 .tscn — 안은 Scripts/ 와 같은 기능별 폴더 (ui/battle_screen/, ui/card_view/ …)
    performances/ #   카드 연출 씬 — 유닛 전용은 유닛 폴더(hongyeon/, bram_welburn/ = entities/units 와 같은 이름), 공용 부품(연기·번짐·적중 등)은 바로 아래
    backgrounds/ #   전투 배경 씬 (루트 Control, 겹·패럴랙스는 씬 안에서). BattleData.background 가 가리킴. 격자판(battle_board.tscn)을 아군·적용으로 넣으면 그 칸을 씀. 칸 모양은 에디터 2D 화면 핸들로 맞춤: 보드를 고르면 네 모서리(원근 자동 분할), 칸을 고르면 그 칸의 꼭짓점(`addons/board_shape_editor`)
  Art/           # 게임에 들어가는 그림 (.png) — 종류별 폴더, 캐릭터·적은 이름별로
    characters/<이름>/  enemies/<이름>/  ui/  backgrounds/  vfx/  fonts/<글꼴>/ (OFL.txt 라이선스 같이)
    backgrounds/battle/ (전투 배경 그림)  backgrounds/screens/ (타이틀 등 화면 배경)
    ui/ink/<묶음>/ (화면 그림 — `Art_src/ui/make_*.py` 가 1배로 그려 3배로 키워 둠. 직접 고치지 말고 스크립트나 `Art_src/ui/1x/` 를 고칠 것)
  Art_src/       # 원본 작업 파일 (.aseprite, .psd) — .gdignore 로 Godot 이 무시
  addons/        # 플러그인 (GUT, Godot AI, card_importer) — 플러그인 스크립트는 여기 그대로
  tests/         # GUT 테스트 (Scripts/ 와 같은 기능별 폴더)
  docs/          # 설계·계획·진행 상황
```
- 게임 스크립트는 반드시 `Scripts/` 아래, 씬(.tscn)은 `Scenes/` 아래에 둔다. 데이터(.tres)는 기능 폴더(cards/, statuses/ …)에 둔다
- 예외: 플러그인 스크립트(`addons/`), 테스트(`tests/`), 카드 그림(`cards/art/` — 카드 가져오기가 관리)
- 그림은 `Art/`, 원본은 `Art_src/`. 파일 이름 snake_case (`hongyeon_portrait.png`)
- 캐릭터 전투 그림 (2026-12-02 결정, 2026-12-05 적용): 128×128 캔버스, 두 발 가운데가 캔버스 아래 가운데. 브람이 가장 커서 캔버스를 채우고 다른 캐릭터는 비율대로 작게. 한 줄 7칸 시트 `Art/characters/<이름>/<이름>_sheet.png` = idle 4 · hit 1 · attack 2 → `entities/units/<이름>/<이름>_frames.tres` (idle 은 장마다 두 번씩 8장·10fps, 홍연과 같게), 유닛은 `battle_scale` 10·`battle_pixel_art` 켬. **2026-12-18 에 64×64 캔버스(640×360 기준 3배)로 바꾸기로 결정 — 위 "화면·해상도" 참고, 아직 적용 안 함**
- **홍연 그림 교체** (2026-12-21): 64px 새 그림을 nearest 2배로 키워 128 캔버스 규격 그대로 `Art/characters/hongyeon/idle/` (기본·노말·스페큘러·발광, 4장 시트 512×128, 원본 `C:\Users\User\Desktop\Art\Aseprite\Project Void\hongyeon\hongyeon_idle.aseprite`). 예전 128px attack·harqui·mark 그림은 지움 — 그 동작들은 새 그림이 나올 때까지 idle 첫 장으로 자리만 지킴 (장 수·길이는 연출 타이밍 때문에 유지). 연출 씬의 눈빛 등 좌표는 예전 그림 기준
- **발광 그림** (2026-12-21, 설계 `docs/superpowers/specs/2026-12-21-emission-overlay-design.md`): `UnitData.battle_emission_frames` (동작 이름·장 수·길이는 battle_frames 와 같게) → 본체 그림 자식 `EmissionOverlay`(`Scenes/ui/battle_screen/emission_overlay.tscn`, 조명 무시 UNSHADED·MIX)가 본체 동작·장·반전을 따라 그린다. 유닛 박스 Sprite·홍연 연출 씬 3개의 Actor·연출 미리보기 틀에 붙어 있음. 새 연출 씬에서 발광을 쓰려면 Actor 아래에 `Emission` 인스턴스를 넣는다 (`CardPerformance.play(frames, emission_frames)`)
- **젖은 바닥 반사** (2026-12-22, 설계 `docs/superpowers/specs/2026-12-22-wet-floor-reflection-design.md`): 배경 씬의 바닥 그림 바로 다음에 `Scenes/backgrounds/parts/wet_floor.tscn`(`WetFloor`) + 마스크(R 웅덩이·G 돌·B 기준선 y). 웅덩이는 늘, **돌바닥은 `wetness` 만큼 (사용자 결정: 평소엔 살짝 — 산 신사 0.35, 비가 오면 1)**. 비친 상은 `blur` 만큼 번짐 (산 신사 3, 유닛 반사도 같이 — 사용자 결정). 유닛 반사 `UnitReflection` 은 유닛 박스 Sprite 와 연출 Actor(연출 큐가 붙임)에 있고 `WetFloor` 없는 배경에선 숨음. 지금은 산 신사만
- **비** (2026-12-22, 설계 `docs/superpowers/specs/2026-12-22-rain-design.md`): 배경 씬의 `WetFloor` 바로 다음에 `Scenes/backgrounds/parts/rain.tscn`(`Rain`) — `amount` 세기(0 = 없음, 기본)·`rain_color`·`gloom`·`gloom_color`. 바닥 젖음은 `WetFloor.rain`, 하늘은 `BattleMood.set_gloom` 으로 덧씌움(저장 값은 안 바꿈). **비는 그 전투의 날씨가 정한다** (`WeatherData.rain`, 비 = 0.3 — 2026-12-27, 위 "전투 날씨"), 날씨 없는 시험 전투는 배경 씬 값. 비 부품은 지금 산 신사에만
- **공중 입자** (2026-12-23, 설계 `docs/superpowers/specs/2026-12-23-air-particles-design.md`): 배경 씬에 `Scenes/backgrounds/parts/falling_leaves.tscn`(낮 단풍잎)·`fireflies.tscn`(밤 반딧불, 하얀색) — 루트 `AirParticles`: `amount` 양·색 2개·나타나는 시각(`BattleMood.time_of_day` 기준, 1.5시간 동안 서서히). `rain_cut` = 비 올 때 줄어드는 비율. 신사 정원(단풍잎·반딧불)·산 신사(단풍잎, `rain_cut` 0.5), 양은 0.4 (사용자 결정)
- **번개** (2026-12-23, 설계 `docs/superpowers/specs/2026-12-23-lightning-design.md`): `Scenes/backgrounds/parts/lightning.tscn`(`Lightning`) — 비가 올 때만 20~40초마다, 세기 0.3 (사용자 결정). 산 신사만. 설정 창 **"화면 번쩍임"**(`GameSettings.screen_flash`)을 끄면 안 침 — 새로 번쩍이는 효과를 만들면 이 값을 볼 것
- **깊이 안개** (2026-12-23, 설계 `docs/superpowers/specs/2026-12-23-depth-fog-design.md`): `BattleMood.depth_fog`·`depth_targets` — 바닥 그림(재질 `depth_fog.gdshader`)을 화면 위쪽일수록 시간대 공기 색으로 섞음. 산 신사 0.12(2026-12-24 사용자 결정: 뿌옇지 않게 절반으로, 먼 산 `haze_blur` 0.75·낮 `haze_amount` 0.12 는 전용 프리셋 `moods/time_of_day/mountain_shrine/day.tres`)·신사 정원 0.25 + 뎁스맵(재질 `use_depth_map`, 산 신사는 전용 `mountain_shrine_4_terrace_depth.png` — 석등을 바닥 거리로, 바닥은 안쪽으로 더 멀게, `Art_src/backgrounds/mountain_shrine/make_depth.py` 로 만듦, 밝을수록 가까움), 뎁스맵이 없는 배경은 세로 줄 기준(0.12 정도). **유닛에는 안 검** (사용자 결정)
- **비 올 때 먼 산 묻힘** (2026-12-23, 설계 `docs/superpowers/specs/2026-12-23-rain-far-haze-design.md`): `BattleMood.rain_far_haze` × 비로 흐린 정도 — 먼 산 재질의 뎁스맵에서 먼 곳부터 `far_color`(뒤 하늘 그림의 평균색, 하늘 그림을 바꾸면 같이 바꿀 것)로 섞음. 산 신사만 0.7
- **신사는 산 신사 하나로** (2026-12-23 사용자 결정): 신사 정원과 산 신사는 앞마당·먼 산 그림이 픽셀까지 같아서, 신사 정원 의뢰(REQ-0315)와 기본 보스 전투도 `mountain_shrine.tscn` 을 씀 (정원 의뢰의 날씨는 맑음·강풍·폭염). 새 신사 효과는 산 신사에만 넣는다. `shrine_garden.tscn` 은 쓰는 곳 없음(테스트만). 산 신사 반딧불은 맑은 밤에만 (`rain_cut` 2)
- **구름 그림자** (2026-12-23, 설계 `docs/superpowers/specs/2026-12-23-cloud-shadow-design.md`): `Scenes/backgrounds/parts/cloud_shadow.tscn`(`CloudShadow`) — 낮에만, 비가 와도 보임. 진하기 0.48·빠르기 0.05·구름 양 0.44 (사용자 결정), 비 올 때 줄이려면 `rain_cut`. 유닛 앞을 덮는 배경 부품은 그룹 `impact_hidden` 에 넣어 임팩트 프레임 때 숨긴다. 산 신사만
- **흔들리는 천·배경 물체 그림자** (2026-12-23, 설계 `docs/superpowers/specs/2026-12-23-cloth-and-prop-shadow-design.md`): 산 신사 `Terrace` 의 자식 `ClothSway`(깃발·나무 줄·토리이 술, 노드마다 방식·폭·빠르기·바람 `wind` — 음수 = 왼쪽, 바람은 오른쪽 → 왼쪽으로 단풍잎·비·구름 그림자와 같게, 사용자 결정)와 `PropShadow`(나무·토리이·석등·울타리 바닥 그림자, 길이 2.6배 — 사용자 결정). 앞마당 그림을 바꾸면 `Art_src/backgrounds/mountain_shrine/make_cloth_and_shadow.py` 를 다시 돌릴 것 (씬은 천을 뗀 `_no_cloth` 그림을 씀)
- **나무 흔들림·석등 그늘** (2026-12-23, 설계 `docs/superpowers/specs/2026-12-23-tree-sway-design.md`): 산 신사 `Terrace` 의 자식 `Scenes/backgrounds/parts/tree_sway.tscn`(`TreeSway`) — 바람이 불 때마다 가지가 통째로 살짝(`branch` 1.5) 밀렸다 돌아오고 잎은 작은 다발이 1픽셀씩 까딱임. **그림을 물결로 휘지 말 것** (깃발처럼 보임, 사용자 결정). 나무에 걸린 줄·바닥 그림자는 `followers` 로 같이 움직임. 앞마당 그림을 바꾸면 `Art_src/backgrounds/mountain_shrine/make_tree_sway.py` 도 다시 돌릴 것. 석등 몸통에는 나무·토리이 그늘이 걸림 (`PropShadow.lantern_shade` 1.0, 사용자 결정)
- **석등 바닥 빛·일렁임** (2026-12-23, 설계 `docs/superpowers/specs/2026-12-23-lantern-floor-light-design.md`): 부품 `lantern_light.tscn`(`MoodLight`) 의 자식 `FloorLight` 가 발밑 바닥을 비춘다 — `floor_strength`(산 신사 1.6)·`floor_offset`·`floor_size`, 일렁임 `flicker`(산 신사 0.12 — 둘 다 사용자 결정: 은은하게·살짝). 부품 기본값은 둘 다 0(없음)이라 다른 배경에서는 켜야 나온다
- **석등 유닛 그림자** (2026-12-24, 설계 `docs/superpowers/specs/2026-12-24-lantern-shadow-design.md`): 밤에 `MoodLight.unit_shadow`(산 신사 0.7 — 사용자 결정, 부품 기본 0)가 켜진 석등마다 유닛 그림자 `LanternShadow` 하나 (유닛 박스·연출 Actor, 최대 2개). 앞 전경 가지는 해 보고 뺌 (사용자 결정)
- **빗소리·천둥소리** (2026-12-24, 설계 `docs/superpowers/specs/2026-12-24-weather-sound-design.md`): `Rain/Sound`(`sound_volume`)·`Lightning/Thunder`(`thunder_volume`), 설정의 효과음 음량을 따름. 파일은 `Audio/weather/` (합성: `Art_src/audio/make_weather_sounds.py`)
- **창문 불빛·맑은 날 소리** (2026-12-25, 설계 `docs/superpowers/specs/2026-12-25-shrine-night-windows-and-ambience-design.md`): 산 신사 `PeakWindows`(`WindowLights`, 등불처럼 번짐 `glow` 0.8 — 사용자 결정, 밤에만 하나씩 켜짐)와 `AmbientSound`(바람·먼 폭포·드문 종소리, 종은 끊지 않음 — 사용자 결정). 먼 산 그림이나 뎁스맵을 바꾸면 `Art_src/backgrounds/mountain_shrine/make_peak_windows.py` 를 다시 돌릴 것
- **새 떼·바닥 낙엽** (2026-12-25, 설계 `docs/superpowers/specs/2026-12-25-shrine-birds-and-ground-leaves-design.md`): 산 신사 `BirdsFar`(산 뒤 하늘)·`Birds`(산 앞) = `BirdFlock` — 배경 씬에 둔 순서대로 한 떼씩 번갈아 남, 맑은 낮에만 (사용자 결정: 흐릿하고 멀게). `GroundLeaves` = 이동·피격 때 발밑 낙엽, 양 `amount` 2 (사용자 결정). 전투 화면이 그룹 `ground_leaves` 의 `kick` 을 부르고, 유닛 뒤에만 그린다 (앞에 그리면 핏자국처럼 보임)
- **폭포 흐름** (2026-12-24, 설계 `docs/superpowers/specs/2026-12-24-waterfall-design.md`): 산 신사 `Peaks` 재질의 `fall_strength`(0.45 — 사용자 결정)·`fall_speed`·`fall_map`. 먼 산 그림을 바꾸면 `Art_src/backgrounds/mountain_shrine/make_waterfall_mask.py` 를 다시 돌릴 것
- **구름 흐름** (2026-12-24, 설계 `docs/superpowers/specs/2026-12-24-cloud-drift-design.md`): 산 신사 구름 세 겹 `CloudsFar`·`CloudsMid`·`Clouds`, 재질 `cloud_drift.gdshader` 의 `speed`(1초에 흐르는 그림 픽셀, 왼쪽으로: 0.5·1·2)·`depth_at`(뎁스맵에서 이보다 가까운 산에 가림)·`air`(공기 색, 그룹 `mood_cloud` 로 BattleMood 가 넣음). 멀리 있는 느낌이 기준 (사용자 결정). 하늘·먼 산은 고정, 화면 앞 공허 안개(`Frame`)는 뺌 (둘 다 사용자 결정). 구름·먼 산·뎁스맵 그림을 바꾸면 `Art_src/backgrounds/mountain_shrine/make_cloud_strip.py` 를 다시 돌릴 것
- **격자 모서리 표시** (2026-12-24, 설계 `docs/superpowers/specs/2026-12-24-grid-corner-marks-design.md`): 전투 격자는 테두리 대신 칸이 만나는 곳의 짧은 3px 픽셀 표시만 (사용자 결정). 진하기는 격자판 인스펙터 `BattleBoard.corner_strength` — 기본 0.5, 시간대·비로 어두워지는 산 신사 0.85. 붉은 칸(`DangerMark`)은 따로
- **밤 웅덩이의 밝은 빛 누르기** (2026-12-23, 설계 `docs/superpowers/specs/2026-12-22-wet-floor-reflection-design.md` 끝): `WetFloor.glare_cut`(산 신사 0.88 — 사용자 결정)·`glare_from` — 석등이 비친 웅덩이가 스스로 빛나는 것처럼 보이지 않게, 밤에만 걸린다 (낮에 걸면 비친 하늘이 어두워짐)
- 픽셀 아트는 쓰는 노드의 Texture Filter 를 Nearest 로 (프로젝트 기본은 일러스트용 Linear 유지)
- 폴더는 필요할 때 만든다. 미리 다 만들지 않는다

## Godot 에디터 우선 원칙 (필수)
- **Godot 에디터에서 만들 수 있는 것은 무조건 에디터 자산으로 만든다.** 노드·UI 배치·스타일은 `.tscn` 씬 안의 노드로, 게임 데이터(카드·상태·장비·유닛)는 `.tres` 리소스로 만든다
- 스크립트에서 노드를 `new()`/`add_child()`로 조립하지 않는다. 예외: 데이터 개수만큼 반복 생성하는 항목(카드 목록 등) — 이때도 틀은 씬으로 만들고 instantiate/duplicate 한다
- Godot 에디터가 켜져 있으면 Godot AI MCP 도구로 씬·노드를 추가하고, 안 되면 (에디터를 끈 상태에서) Godot 이 직접 `.tscn`/`.tres` 를 저장하게 한다 (손으로 텍스트 작성 금지)
- 순수 로직(전투 계산 등 `RefCounted`)과 테스트 코드는 예외

## 주석 원칙 (필수, 테스트 코드 제외)
- 모든 스크립트에 한국어 주석을 충실히 단다. (전역 "WHY일 때만 주석" 규칙보다 이 규칙이 우선)
- 클래스 맨 위 `##`: 이 스크립트가 무엇을 하는지, 어디서 쓰는지
- `@export` 변수·공개 함수·시그널 위 `##`: 의미, 단위, 허용 값 (에디터 인스펙터 툴팁에도 표시됨)
- 함수 안: 단계가 여러 개면 단계마다, 규칙이 기획에서 온 것이면 그 규칙을 한 줄로
- 서드파티 애드온(`addons/gut`, `addons/godot_mcp_*`, `addons/auto_reload`)은 손대지 않는다

## Godot Conventions
- 파일/폴더명: snake_case (`player.tscn` / `Scripts/…/player.gd` — 씬과 스크립트는 같은 이름). 예외: 최상위 `Scripts/`·`Scenes/`·`Art/`·`Art_src/` 폴더
- 노드 이름: PascalCase
- 시그널: snake_case 과거형 (`health_changed`, `card_played`)
- 게임 데이터(카드, 스탯, 적)는 커스텀 `Resource` + `.tres`로
- 파일 이동/이름 변경은 Godot 에디터 FileSystem 독에서 (참조 깨짐 방지)

## 에디터 켜짐 중 작업 규칙 (필수 — 2026-11-04 에디터 크래시 2회 원인)
- 에디터가 켜져 있으면 바깥에서 `res://` 의 `.tscn`/`.tres`/폴더를 쓰거나 옮기거나 지우지 않는다. 리소스는 MCP 로 에디터 안에서 만든다
- MCP 로 안 되는 것(스크립트 리소스 .tres 수정 등)은 에디터를 끈 상태에서 하거나, 인스펙터 작업 순서를 안내한다
- 테스트·헤드리스 스크립트는 프로젝트 **복사본**에서 실행한다 (같은 프로젝트로 `--import` 하면 에디터가 둘이 되어 `.godot` 캐시가 충돌). 복사본에서는 MCP 플러그인(`godot_ai`)과 그 autoload `_mcp_game_helper` 를 끄고 `--log-file` 로 로그를 따로 둔다

## Workflow
- **진행 상황은 `docs/progress.md` 에 기록한다** (팀 공유용, 커밋함). 작업 단계가 끝날 때마다 갱신
- 새 기능: brainstorming → writing-plans → TDD → 구현 → 직접 실행 확인
- 설계 스펙은 `docs/superpowers/specs/YYYY-MM-DD-<topic>-design.md` (Notion 카드/의뢰 페이지가 이 경로를 참조함)
- 버그: systematic-debugging 먼저
- 씬 구조 변경 시 의존 씬 영향 범위 먼저 파악

## Reference
- Notion 허브: [🌀 Project Void](https://app.notion.com/p/3e285441ae3d8170847ec21f8ad862e2)
  - [의뢰](https://app.notion.com/p/3f485441ae3d80d3987adc76fdfa0082) · [1층 설계](https://app.notion.com/p/3f685441ae3d810a8606e392f06a18cf) · [카드](https://app.notion.com/p/43885441ae3d82558f93015a6484a538) · [세계관](https://app.notion.com/p/52585441ae3d825f97b401d1d2dbc9b3) · [아이디어 박스](https://app.notion.com/p/3dd85441ae3d8097abf0d6d874584282) · [프로젝트 관리](https://app.notion.com/p/58885441ae3d83f38f2181ed4f044c89)
- Figma 와이어프레임: 팀 폴더 (Notion Team Info 참고)
- 팀: noooooooooooooooob, Dohyune (GitHub)
