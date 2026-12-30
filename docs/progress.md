# Project Void 개발 진행 상황

마지막 갱신: 2026-12-30

코드 구조 관계도 (Figma): https://www.figma.com/design/tQfd1uNHyAqbmYuwPUHkan — 카드 데이터 흐름 / 데이터 구조 / 전투 런타임, 구현됨·예정 색 구분

## 화면 전체를 먹과 양피지로 (2026-12-30)

- 타이틀·설정·사무소·의뢰 게시판·공허 지도·사원 명부·일지·전투·본능 고르기·보상·상점·방(빈집·짐·휴식)·정화·컷신 말풍선을 새 모습으로 바꿨다. 칸 지도와 첫 원정 만화 장면은 그대로다. [설계](superpowers/specs/2026-12-30-ink-and-parchment-ui-design.md)
- 화면은 모두 에디터에서 고칠 수 있는 씬이고, 색·글꼴은 `Scenes/ui/ink_theme.tres`, 화면 그림은 `Art/ui/ink/`(원본 스크립트 `Art_src/ui/`)에 있다. 새 화면을 만들 때의 규칙은 `CLAUDE.md` "화면 모습 — 먹과 양피지".
- 새로 생긴 것
  - 화면이 바뀔 때 먹이 덮었다 걷힌다. 설정 "먹 움직임"으로 끌 수 있다.
  - 카드를 조준하거나 적의 예고를 가리키면 맞은 뒤의 HP 가 미리 보인다. 못 쓰는 카드는 까닭을 알려 준다.
  - 보상은 모두 눌러서 받는다 (첫 원정도).
  - 사원의 급(수습~기사)과 카드가 열리는 급. 보상과 상점에는 그 급에 열린 카드만 나온다. **급과 해금 급은 시험값**이고 급을 올리는 방법은 아직 없다.
  - 상점의 강화는 전후를 견주어 보고 정한다. 버려진 짐도 방이 열린다. 휴식에 "그냥 간다"가 생겼다.
  - 끝낸 의뢰에는 도장이 찍히고 지도에서 색이 돌아온다 (저장이 없어 게임을 켠 동안만).
  - 사무소의 직원을 누르면 한마디 한다.
- 정할 것·채울 것: 급마다 열리는 카드, 명부에만 있는 여섯 사람(파빌라·하연·에드몽·율리안·청운·모량)의 스탯과 카드, 의뢰마다 정화한 뒤의 한 줄(지금은 임시 글), 일지의 4~9번 장면, 분노 포션의 한 줄 설명, 데이터의 영어, "캐스퍼/카스퍼" 이름 통일.
- 알려진 것: 보스를 이기면 받는 조각 50 은 의뢰가 바로 끝나 쓸 곳이 없다 (예전부터).

## 전투 UI 줄이기 (2026-12-30)

- 배경이 더 보이게 전투 화면의 UI 를 줄였다: 유닛 줄은 짧은 먹 한 획에 얼굴과 HP 만 두고 상태는 그 아래로 내렸고, 먹은 위와 아래 구석에만 얇게. 옆의 먹은 잠식이 있을 때만 밀려든다. 왼쪽 아래의 얼굴과 이름은 뺐다 (순서와 옆줄에 나온다). 얼굴 칸은 일러스트가 있으면 일러스트 얼굴.
- 덱·묘지를 누르면 카드 목록이 열린다 (연결이 빠져 있었다). 덱은 뽑을 순서가 드러나지 않게 정렬한다.
- 명부 사진과 말풍선의 일러스트가 깨져 보이던 것을 고쳤다 (도트로 깎지 않고 보이는 크기로 만든다). 카스퍼·웨스·이네스는 일러스트가 없어 첫 원정 단체 그림에서 잘라 썼다.
- 16:9 가 아닌 창(최대화한 창 등)에서 유닛과 칸이 바닥 그림에서 왼쪽으로 어긋나던 것을 고쳤다. 장면이 통째로 커지고 가운데에 온다.

## 조준 강조 (2026-12-29)

- 카드·소비 아이템을 조준하면 본인은 크림색, 맞는 유닛은 **전부** 아웃라인(적 빨강·아군 하늘색)이 뜨고 배경과 나머지 유닛은 20% 어두워진다. 화면 흐림은 없다. [설계](superpowers/specs/2026-12-29-aim-focus-design.md)
- 범위 칸(주황)은 화살표가 닿은 뒤에만 나온다. 고를 수 있는 적의 칸을 미리 빨갛게 칠하던 것은 없앴다. 덮치기의 갈 칸은 지금처럼 미리 보인다.
- 값은 전투 화면 인스펙터 "조준 강조"(어둡기·시간·색)와 `World/AimVeil` 의 `mark_strength`(범위 칸 진하기).

## 홍연 궁극기 핏빛 비 연출 (2026-12-28)

- F6 연출 미리보기에서 홍연을 고르고 ★ 를 누르면 나온다 (5.7초). 본인·대상 빼고 흐려지고 어두워짐 → 가슴에 피가 모임 → 멈추고 눈 번쩍 → 하늘로 쏨 → 흑백 정적 → 한 방울씩 투둑, 점점 폭우 → 팔을 휘둘러 내림. 끝나면 옅은 비와 핏물이 남는다. 원래 날씨의 비와 아이콘은 하늘로 쏠 때 걷힌다. [설계](superpowers/specs/2026-12-28-hongyeon-blood-rain-performance-design.md)
- 그림은 새 동작 `ult` 12장(`Art/characters/hongyeon/ult/`). 핏물은 배경 씬 8개의 `FloorArea` 안에만 깔린다.
- 다른 캐릭터 궁극기도 쓸 부품: `ultimate_focus.tscn`(흐려지는 시작), `CardPerformance.stay`(연출 뒤에 남길 노드).
- 규칙 (설계 `docs/superpowers/specs/2026-12-28-hongyeon-blood-rain-rules-design.md`): 혈안(레벨 4)이 되면 상태 줄의 ★ 로 전투에 한 번. 날씨가 핏빛 비로 바뀌어 전투 끝까지 간다. 게이지·지속 턴은 없다 (사용자 결정).
  - 피를 머금은 비(아군 공격이 HP 피해를 주면 출혈 1)·비에 씻긴 상처(출혈 걸린 적에게 준 피해의 10% 회복)·피비린내(모두 자기 차례에 출혈 1).
- 핏물 웅덩이 고침: 연출이 끝나는 순간 비와 핏물이 통째로 옆으로 튀던 것(남긴 노드가 자리 맞추기를 두 번 받음), 배경 8개의 `FloorArea` 를 바닥 그림에 맞춰 다시 잡음(받침대·돌무더기·앞쪽 바위와 통은 뺌), 16:9 가 아닌 화면에서 끝이 잘리던 것. 첫 큰 방울은 웅덩이로 남는다.
- 핏물 웅덩이 다듬음 (2026-12-29): 빨간 가로줄 대신 두께가 있는 고인 피, 배경·유닛이 은은하게 비침(사용자 결정), 잔물결은 핏물 위에만. 반사 세기·넓이는 `blood_rain.tscn` 인스펙터. [설계](superpowers/specs/2026-12-29-blood-pool-quality-design.md)
- 남은 것: 소리, 날씨 아이콘 그림. 산 신사에서 비가 오던 중에 쓰면 새·단풍잎 같은 맑은 날 부품이 다시 나올 수 있다.

## 연출 미리보기에서 무대 고르기·궁극기 버튼 (2026-12-28)

- F6 연출 미리보기(`Scenes/performances/performance_preview.tscn`)에서 캐릭터·카드·상대·내 칸·상대 칸·배경을 고른다. 고른 둘만 선다. [설계](superpowers/specs/2026-12-28-performance-preview-setup-design.md)
- 덮치기가 미리보기에서 재생되지 않던 것을 고쳤다 (상대와 같은 행으로 옮겨 가 친다).
- 궁극기: 유닛 데이터의 `ultimate_performance` 에 연출 씬을 넣으면 왼쪽 상태 줄의 ★ 로 재생한다. 실제 전투에는 궁극기 규칙(`UnitData.ultimate`)이 있는 아군만 ★ 가 보인다.

## 각성 연출, 모여드는 기운을 꼬리 줄기로 (2026-12-28)

- 광기의 문턱과 강화 3종(열린 문턱·피의 문턱·버티는 문턱)이 전용 연출을 쓴다: 핏줄기가 휘어 몸으로 모이다 0.40초에 검붉게 터지고, 불꽃과 번개가 남는다. 그동안 홍연도 붉은 빛으로 물들었다가 천천히 식는다. 전체 2.1초, 동작 그림 없이 이펙트만. [설계](superpowers/specs/2026-12-28-hongyeon-awakening-design.md)
- 덧난 상처의 주먹, 사혈의 피, 흡혈의 회복 알갱이, 광란의 핏줄기도 앞이 굵고 꼬리가 가는 줄기로 바꿨다.
- 설정의 "화면 번쩍임"을 끄면 임팩트 프레임(화면이 까맣게 뒤집히는 것)도 안 나온다.
- F6 연출 미리보기에서 사용 조건이 있는 카드도 바로 볼 수 있다.
- 이제 홍연 카드는 모두 전용 연출이 있다.

## 광란 연출: 피 꼬챙이 (2026-12-28)

- 광란과 강화 3종(광분·피의 광란·굶주린 광란)이 전용 연출을 쓴다: 심장을 움켜쥐면 피가 뿜어 나와 공중에서 얇은 꼬챙이로 굳고, 내리그으면 적 몸 가운데로 똑바로 날아가 한꺼번에 박힌다(0.8초, 피해 숫자) → 깨짐. 전체 1.32초. [설계](superpowers/specs/2026-12-28-hongyeon-frenzy-spears-design.md)
- 꼬챙이 수 = 1 + 잃은 HP 10% 단계 (1~10개). 카드를 쓴 순간의 HP 로 정해서 굶주린 광란의 회복에 흔들리지 않는다. 전투 계산은 그대로다.

## 사혈 연출 (2026-12-28)

- 사혈과 강화 3종(피를 쏟다·눈뜨는 피·수혈)이 전용 연출을 쓴다: 고개를 숙이고 힘을 주다 왼손으로 심장을 움켜쥐며 왼쪽 눈을 찡그림. 그 순간 HP 가 깎이고 홍연만 붉게 번쩍인다. 수혈을 받는 아군은 반응하지 않는다.

## 본능의 발톱 연타 연출 (2026-12-28)

- 연출을 시작·가운데·마무리 구간으로 나눠 짜면, 카드가 때리는 횟수만큼 이어 재생하고 타격마다 숫자를 띄우는 기능을 만들었다. [설계](superpowers/specs/2026-12-28-instinct-claws-combo-design.md) · [계획](superpowers/plans/2026-12-28-instinct-claws-combo.md)
- 적이 중간에 쓰러질 피해여도 정해진 횟수를 끝까지 때리고 마무리에서 쓰러진다. 전투 계산은 그대로다.
- 본능의 발톱과 강화 3종이 전용 연출 `Scenes/performances/hongyeon/hongyeon_claws.tscn` 을 쓴다: 네발로 웅크려 달려듦 → 오른손·왼손 번갈아 할퀴기 → 뛰어올라 양손으로 내리찢고 네발 착지. 1회 1.3초, 6회 약 2초.
- 할퀴기 잔상과 눈이 빛난다 (잔상 둘레 빛무리 `Emit_Glow`, 산 신사에서는 화면 번짐까지)
- 할퀼 때마다 적 몸에 붉은 발톱 자국이 쌓이고 마무리에 한꺼번에 터진다.
- 그림은 새 동작 `claws` 20장(`Art/characters/hongyeon/claws/`), 원본은 Aseprite `hongyeon_claws` (붉은 잔상은 `smear` 레이어). 이 동작 동안에는 눈이 계속 붉게 빛난다.
- F6 연출 미리보기에 "혈안" 목록이 생겼다. 레벨 + 1 번 때린다.

## 에너지 쉴드 이펙트 (2026-12-28)

- 쉴드를 얻으면 빛나는 파란 외곽선의 육각 무늬 막이 발밑부터 켜졌다 흩어지고(0.8초), 쉴드가 피해를 막으면 맞은 쪽만 또렷한 막이 비친다(0.25초). 모든 유닛·카드 공통. [설계](superpowers/specs/2026-12-28-energy-shield-effect-design.md)
- 막이 끝날 때까지 다음 카드·차례 끝내기·적 행동이 기다린다. 길이는 `Scenes/performances/shield_effect.tscn` 인스펙터에서 고친다.

## 홍연 하품 연출: 이불 덮고 낮잠 (2026-12-27)

- 하품과 강화 3종(웅크린 잠·피의 막·잠꼬대)이 전용 연출 `Scenes/performances/hongyeon/hongyeon_yawn.tscn` 을 쓴다: 하품하며 이불을 두름(0.30초에 쉴드 숫자) → 풀썩 엎드려 잠(먼지) → 콧방울이 커지다 터지면 벌떡 일어남 → 2.12초 idle.
- 잠꼬대도 홍연만 자고, 고른 아군에게는 쉴드 숫자만 뜬다.
- 그림은 새 동작 `yawn` 16장(`Art/characters/hongyeon/yawn/`, 기본·노말·스페큘러·발광). 원본은 Aseprite `hongyeon_yawn`, 콧방울·Z 는 `fx` 레이어.

## 홍연 카드에 연출 연결 (2026-12-27)

- 본능의 발톱과 강화 3종은 할퀴기 연출(2026-12-28 전용 연출로 바뀜), 핏빛 표식과 강화 3종은 표식 연출을 쓴다. 피 냄새의 이동은 표식 연출이 끝난 뒤에 보인다.

## 홍연 흡혈 연출: 찌르고 확 뽑기 (2026-12-27)

- 흡혈과 강화 3종이 전용 연출을 쓴다: 적 앞으로 순간이동해 손을 찔러 넣고(0.37초) 잠깐 멈췄다가 0.56초에 확 뽑는다. 피해 숫자는 뽑을 때 뜬다.
- 동작은 네 장이 똑같다. 회복이 있는 흡혈·탐식(`hongyeon_drain.tscn`)만 제자리로 돌아온 뒤 적에게서 빛나는 붉은 알갱이들이 날아 들어온다. 회복이 없는 피 터뜨리기·들끓는 피는 `hongyeon_rip.tscn`.
- 새 공용 부품: `heal_orbs.tscn`(날아오는 회복 알갱이), `heal_glow.tscn`(회복 빛). 그림은 새 동작 `rip` 8장, 원본은 Aseprite `hongyeon_rip`.

## 덧난 상처: X자 흉터와 피 파티클 (2026-12-27)

- 할퀴기 이펙트를 빌려 쓰던 것을 전용으로 바꿨다: 손을 뻗고 멈춘 동안 대상 몸에 X자 흉터가 달아오르고(`scar_burst.tscn`), 움켜쥐는 순간 터지며 피가 홍연 쪽으로 튄다(`blood_burst.tscn`, Godot 파티클이라 매번 다르게 튐). 강화 3종도 같다.
- 주먹에도 이펙트가 있다(`hongyeon/fist_clench.tscn`): 붉은 기운이 빨려 들다가 쥐는 순간 번쩍인다. 이 연출에서는 공통 피격 이펙트(흰 고리·불똥)를 끈다(`CardPerformance.no_hit_effect`).
- 터지는 순간 X자와 주먹이 반짝인다(`glint_burst.tscn`: 붉은 빛무리 + 십자별). 그림의 밝은 픽셀은 HDR 로 올려 산 신사에서는 빛이 번진다(다른 배경에는 빛 번짐이 없음).
- 피의 양·속도·방향은 `blood_burst.tscn` 의 Jets·Drops 인스펙터에서 고친다. 번지는 상처도 이펙트는 고른 대상에만 나온다.

## 연출 폴더 정리 (2026-12-27)

- 유닛 전용 카드 연출 씬을 유닛 폴더로 옮겼다: `Scenes/performances/hongyeon/`(4개), `Scenes/performances/bram_welburn/`(돌주먹). 연기·번짐·적중 같은 공용 부품은 `Scenes/performances/` 바로 아래 그대로.

## 홍연 덧난 상처 연출 (2026-12-27)

- 덧난 상처와 강화 3종(곪은 상처·번지는 상처·딱지)이 전용 연출 `Scenes/performances/hongyeon/hongyeon_wound.tscn` 을 쓴다. 표식처럼 뒤로 돌아 손을 펴 뻗고 멈춤 → 0.54초 움켜쥐며 타격·결과 → 주먹을 당김 → 1.17초 idle.
- 피 이펙트는 위 "X자 흉터와 피 파티클"로 바꿨다. 번지는 상처도 맞는 반응은 고른 대상에만 나온다.
- 그림은 64px 원본을 2배로 키운 8장(`Art/characters/hongyeon/wound/`, 기본·노말·스페큘러·발광). 원본은 Aseprite `hongyeon_wound`.

## 카드에 결과값 보이기 (2026-12-27)

- 카드 숫자가 실제로 들어갈 값이다: 주는·받는 피해 %, 피 터뜨리기, 대신 맞기, 얻는 방어도 %, 받는 회복 % 까지. 원거리·덮치기 카드는 대상에 올리면 그 대상 기준으로 바뀐다. 적 예고 카드도 같다. 치명과 적의 방어도는 넣지 않는다. [설계](superpowers/specs/2026-12-27-card-result-number-design.md)
- 남은 것: 딱지는 앞 효과의 결과로 정해져서 숫자가 안 보인다. 덮치기 이동으로 켜지는 야행(+20%)은 미리 못 넣는다.

## 전투 날씨 (2026-12-27)

- 전투마다 의뢰의 날씨 목록에서 하나가 뽑혀 모든 유닛에게 실제 효과를 준다: 비(공격력 −10%)·안개(얻는 방어도 −20%)·강풍(이동력 −1)·폭염(받는 회복 −20%)·맑음(없음). 숫자는 시험값. [설계](superpowers/specs/2026-12-27-battle-weather-design.md)
- 게시판·공허 지도·전투 화면에 날씨가 보인다. 산 신사의 비는 이제 비를 뽑은 전투에서만 온다.
- 전투 중에 날씨를 바꾸는 `Battle.set_weather()` 까지 있다. 다음: 날씨 아이콘 그림, 다른 배경의 비와 안개·강풍·폭염 연출.

## 홍연 할퀴기 새 그림 (2026-12-26)

- 할퀴기와 강화 3종이 새 64px 그림 7장으로 움직인다 (`Art/characters/hongyeon/harqui/`, 기본·노말·스페큘러·발광). 처음부터 끝까지 오른손으로 할퀸다. 원본은 Aseprite `hongyeon_claw`.
- 연출 시각은 그대로고, 눈빛 자리와 웅크린 장 길이(0.26초)만 새 그림에 맞췄다.

## 홍연 날아차기 연출 (2026-12-26)

- 덮치기와 강화 3종(몰아세우기·달려들기·무리 사냥)이 전용 연출 `Scenes/performances/hongyeon/hongyeon_flykick.tscn` 을 쓴다. 웅크려 멈춤 → 뜬 채로 대상 앞에 순간이동 → 0.43초 타격 → 0.63초에 바로 제자리로 돌아와 착지 → 1.00초 idle (그림 11장 중 공중 2장은 안 씀).
- 홍연의 기본 공격 연출(`UnitData.attack_performance`)도 이것으로 바꿨다. 전용 연출이 없는 공격 카드(타격 등)에 나온다. 예전 공격 연출 `hongyeon_attack.tscn` 은 지웠다.
- 그림은 64px 원본을 2배로 키운 11장(`Art/characters/hongyeon/flykick/`, 기본·노말·스페큘러·발광). 원본은 Aseprite `hongyeon_flykick`. 주먹(`hongyeon_punch`)은 그림만 있고 아직 게임에 없다.

## 산 신사 새 떼·바닥 낙엽 (2026-12-25)

- 낮에 비가 안 오면 새 떼가 산 뒤 하늘과 산 앞을 번갈아 지나간다. 유닛이 옮기거나 맞으면 발밑 낙엽이 튄다 (전투 화면 → 그룹 `ground_leaves`). [설계](superpowers/specs/2026-12-25-shrine-birds-and-ground-leaves-design.md)

## 산 신사 창문 불빛·맑은 날 소리 (2026-12-25)

- 해가 지면 먼 누각의 창문이 하나씩 켜진다. 바람·먼 폭포 소리가 깔리고 가끔 종이 울린다. [설계](superpowers/specs/2026-12-25-shrine-night-windows-and-ambience-design.md)
- 격자에서 표시한 칸마다 밝은 테두리를 둘러 붙은 칸도 세어진다

## 격자 모서리 표시 (2026-12-24)

- 전투 격자의 얇은 흰 테두리를 빼고, 칸이 만나는 곳에만 배경과 같은 3px 픽셀 표시를 남겼다. 배경 8개 의뢰 모두 적용, 진하기는 판마다 `corner_strength`. [설계](superpowers/specs/2026-12-24-grid-corner-marks-design.md)

## 산 신사 구름 세 겹 (2026-12-24)

- 난간 너머 구름을 세 겹으로 나눴다. 뎁스맵으로 산 사이를 지나가고, 멀수록 작고 옅고 느리다. 공기 색은 시간대를 따른다. [설계](superpowers/specs/2026-12-24-cloud-drift-design.md)

## 산 신사 울타리 그림자 (2026-12-24)

- 가운데 울타리와 거기 꽂힌 깃대가 해·달 반대쪽 바닥에 그림자를 드리운다. 나무·토리이와 같은 규칙이고 비가 오면 옅어진다. [설계](superpowers/specs/2026-12-23-cloth-and-prop-shadow-design.md)

## 칸 공격과 지목 공격 (2026-12-24, `feat/first-expedition`)

- 적의 원거리 공격을 카드마다 둘로 나눴다 (`CardData.tile_strike`). 켜면 칸 공격: 라운드 시작에 붉은 칸을 정하고 그 칸만 친다. 끄면 지목 공격: 고른 아군을 따라간다. 근접 규칙은 그대로다. [설계](superpowers/specs/2026-12-24-tile-strike-design.md)
- 붉은 칸과 예상 피해는 **적 머리 위 예고 아이콘에 마우스를 올린 동안만**, 그 공격 하나만 보인다 (2026-12-24 사용자 결정, 첫 원정 포함. 처음에는 늘 보였다). 첫 원정 안내 글도 여기에 맞췄다.
- 붉은 칸, 예상 피해, M 키 이동, "회피" 표시가 이제 모든 전투에서 나온다. 회피하면 카드를 뽑는 보상은 첫 원정에만 있다 (`Battle.dodge_rewards`, 예전 `lock_strikes`).
- 산 신사 적 3마리에 시험용 적 전용 카드를 넣었다 (`cards/enemy/mountain_shrine/`): 석상은 근접, 무녀는 칸 공격(한 칸·가로 두 칸), 등롱은 지목. 신사 정원과 산 신사 의뢰에서 나온다. 수치는 시험값이다.
- 붉은 바닥은 캐릭터 아래에, 모서리 테두리와 피해 숫자는 캐릭터 위에 그린다 (`DangerMark`, `grid_cell.tscn` 의 자식). 뒷줄 칸이 앞줄 캐릭터에 가려도 보이고, 밤 조명에 어두워지지 않는다. 테두리 길이·색은 그 노드의 인스펙터에서 바꾼다.
- 남은 것: 뒷줄 칸의 숫자가 앞줄 캐릭터 몸에 겹쳐 그 캐릭터가 맞는 것처럼 보일 수 있다. 근접·지목 화살표 색을 나눌지는 정하지 않았다.

## 잿빛 종탑 · 첫 전리품과 전투 (2026-12-23, `feat/first-expedition`)

- 최신 `main`의 산 신사 배경과 조명, 유닛 폴더 이동을 통합했다. 폐촌의 첫 원정과 산 신사 의뢰는 각각 자기 배경을 쓴다.
- 공격 예고는 칸에 고정한다. 피격은 실제 타격 순간 해당 칸에 있는 대원에게 적용한다. 라운드를 위험 칸에서 시작한 대원이 M을 눌러 안전한 칸으로 이동하면 그 라운드에 한 번 카드를 뽑는다. 주인공은 이동 후 돌파로 추가 뽑기, 홀트는 전원 방어, 브랜트는 방어 제거, 할버는 다른 적에게도 피해를 준다.
- 첫 승리 후 장신구 하나를 그림이나 1·2·3으로 고른다. 바람 깃털은 회피 보상에 SP를 더하고, 방울은 매 라운드 방어도를 주고, 송곳니는 전용 기술에 추가 피해를 준다. 야영에서 회복 결과를 미리 볼 수 있다. 감시자는 체력이 절반 이하로 떨어진 뒤 다음 라운드부터 십자로 공격한다.
- 음악은 사무소·탐사, 전투, 보스에 따라 전환한다. 설정에서 음악과 효과음 음량을 각각 저장한다. [음원과 라이선스](../Audio/expedition/CREDITS.md)를 배포본에도 포함한다.
- [Aseprite 원본과 내보내기](../Art_src/expedition/README.md)를 추가했다. 홍연의 원본을 유지하고 배경 640×360, 캐릭터 한 프레임 64×64 규격을 검사한다.

## 홀트와 브랜트 사무소 · 캐릭터 동작 (2026-12-23, `feat/first-expedition`)

- 주인공·캐스퍼 홀트·웨스 브랜트·이네스 할버의 그림은 사무소, 이야기와 일지 재생, 지도, 전투에서 같은 `entities/units/*_frames.tres`를 쓴다. 홍연의 대기 그림을 기준으로 머리와 몸 비율, 눈꺼풀·흰자·홍채 명암을 맞췄다. [설정집](https://docs.google.com/document/d/146D9XZtD9rObCF9RaYFhV7uGu-uBXUVjAGwvObVUVqs/edit)과 [첫 사무소 원화](https://drive.google.com/drive/folders/1vIsxHnpCQcmoW73SJOE6mvOkoUyYa0RO)에 정확한 색이 명시되지 않은 홍채는 각 인물의 배색을 참고했다.
- `Art/expedition/{hero,holt,wes,ines}.png`는 64×64 한 칸, 아래 가운데 발 기준이다. 첫 줄 대기 8장, 둘째 줄 공격 8장, 셋째 줄 피격 6장이다. 대기만 반복한다. 공격은 주먹, 사브르, 석궁, 건틀릿의 준비·타격·회수를 각각 그렸다.
- 기본 공격의 피해 표시·피격·효과음은 `SpriteFrames`의 `contact_frame`(0부터 세어 3)에 맞춘다. 공격이 끊겨도 한 번만 표시한다. 별도 연출 씬의 타임라인과 피해 판정 시점은 유지한다. `tests/data/test_character_frames.gd`에서 연속 재생, 중단, 복귀와 발 위치를 확인한다.

## 첫 원정 · 폐촌 (2026-12-23, `feat/first-expedition`)

- `Scenes/ui/office_screen/office_screen.tscn`에서 F6 → ‘첫 원정’ → ‘공허로 진입’으로 바로 시작한다. ‘꿈꾸는 소년’에서는 컷신 01~03, 균열 진입 대화, 조작 안내와 이름 입력을 거쳐 같은 층으로 간다. 기존 의뢰와 일지의 개별 재생은 유지했다.
- 사무소 벽에는 데카폴리스 시내와 근교의 두 지도를 건다. 공허 지도 탭 또는 ←·→로 축척을 바꾸고, 의뢰를 고르면 해당 도판으로 이동한다. 드라이브 [데카폴리스 지리 시안](https://drive.google.com/file/d/18PXdIBI8NPBrM2vtDUOMWOmMmphw8uyW/view)의 10개 구역과 강·항구 배치를 참고했다. 성 밖 의뢰 위치는 시안이다. 주인공·홀트·브랜트·이네스의 원정용 64×64 그림과 640×360 배경은 `Art/expedition`에 있다. 홍연의 원화와 조명 자료는 그대로 둔다.
- ‘잿빛 종탑’은 배경화 없이 육각 발판 16개를 선으로 잇는다. 입구 1, 일반전 2(남문 기습 포함), 정예전 1, 수호자 3, 핵 1, 사건 3, 연못 2, 휴식처 2, 유류품 1이다. 일반 의뢰는 기존 지도 규칙을 유지한다.
- 시작 등불 7칸 중 남문까지 1칸을 쓴다. 서쪽은 돌담의 위험과 회복, 동쪽은 연못과 정예 보상, 북쪽은 카드 뽑기 회복과 출전 준비를 고른다. 정화 시 등불 +1, 구역 이동 무료, 해당 결정 효과 해제. 그 구역의 남은 순찰전과 보상도 사라진다.
- 예배당에서는 공허 조각 35개로 한 명을 소생 또는 치료한다. 대장간에서는 등불 2칸으로 카드 하나의 SP를 1 낮추거나 쉴드 포션을 챙긴다. 휴식처에서는 일행 회복과 카드 강화 중 하나를 고른다. 감시자는 가능한 한 다른 칸에 공격을 예고한다.
- 이 원정의 적 단일 사격은 예고한 칸을 노린다. 붉은 칸에는 방어 전 피해 합계와 횟수를 표시한다. M 또는 이동을 누르고 푸른 칸을 고르면 피할 수 있다. 원래 칸에 다른 아군이 서면 그 아군이 맞는다. Tab으로 전투 중 가방을 연다.
- 시안에서는 결정을 하나 이상 정화하면 종탑의 보스와 싸울 수 있다. 기본 180 cr.와 결정당 30 cr.를 이번 실행의 사무소 자금에 더한다. 영구 저장은 아직 없다. 튜토리얼 04B는 검토 중이며 두 번째 균열은 대화와 지문으로 이어진다. 06은 문서에 있는 병실 도입까지다.
- `tests/stage/test_first_expedition.gd`에서 두 도판 전환, 발판 간격, 정화로 사라지는 정예전, 소생·강화, 회피와 대신 맞기, 전투에서 정산까지 확인한다. [동선 비교](superpowers/specs/2026-12-23-first-expedition-routes.md)도 참고한다.

## 신사 정원 시안 (2026-12-21, `feat/shrine-garden-art`)

- `Scenes/previews/shrine_garden_battle.tscn`에서 F6을 누르면 ‘신사 정원의 꺼진 등롱’의 홍연·세리안과 산 신사 적 3마리로 시작한다. 시드는 3이고 처음 시각은 17시 30분이다.
- 기존 640×360 원경·근경에 시간대별 하늘과 색 보정, 흔들리는 등롱과 꽃잎을 더했다. 정원에서만 격자 위치, 상태창·차례 초상화, 카드 그림과 전투 그림을 바꾼다. 공용 유닛 데이터와 홍연 그림은 그대로 쓴다.
- 세리안은 드라이브 설정화와 전투 시트, 기존 게임 시트를 대조했다. 은백색 땋은 머리와 노란 리본, 갈색 뿔, 둥근 안경, 양털 장식과 망치를 확인한다. 새 정원용 그림은 `Art/shrine_garden/`에 있다.
- `tests/ui/test_shrine_garden.gd`에서 그림 크기·색, 전투 재시작과 카드 사용을 확인한다. 전체 프로젝트 그림 기준은 `AGENTS.md`에 기록했다.

## 완료된 기능

| 기능 | 내용 | 위치 |
| 전투 배경 나머지 다섯 개 640×360 (2026-12-22, 사용자 확인 대기) | 보라 방·네온 도시·성·공장 마을·광산을 푸른 궁전과 같은 방식(원본을 보고 코드로 새로 그림)으로 교체, 전부 Nearest. 바닥에 닿은 것은 바닥과 한 장(고정), 떨어진 먼 것만 움직임. 네온은 하늘/먼 도시/거리(Street·Front 층 뺌), 성은 하늘/떠 있는 섬·먼 성/성벽+바닥(Walls 층 뺌). 격자판 자리 그대로. 이제 안 쓰는 그림 `neon_city_3_street`·`neon_city_5_front`·`castle_3_walls` 는 남겨 둠. 그리기 코드 `Desktop\Art\Aseprite\Project Void\battle_640\` | `Art/backgrounds/battle/`, `Scenes/backgrounds/`, `tests/backgrounds/test_battle_backgrounds_640.gd` |
| 푸른 궁전 배경 640×360 (2026-12-22, 사용자 확인 대기) | 원본 `dream_mirror_cathedral.png` 을 보고 코드로 새로 그림(신사 정원 먼 산과 같은 방식, pixelcore 조명은 안 씀). 레이어를 다시 나눔: 안쪽 홀·큰 수정(움직임) / 바닥+계단+기둥+거울+등·비단(고정) — 전에는 기둥이 가로로 잘려 위아래가 따로 움직였음. 두 층 Nearest, 격자판 자리 그대로. 그리기 코드 `Desktop\Art\Aseprite\Project Void\blue_palace_640\palace.py`. 다음: 보라 방 → 네온 → 성 → 공장 → 광산. 설계 `docs/superpowers/specs/2026-12-22-battle-backgrounds-640-design.md` | `Art/backgrounds/battle/blue_palace/`, `Scenes/backgrounds/blue_palace.tscn`, `tests/backgrounds/test_blue_palace.gd` |
| 밤 웅덩이의 밝은 빛 누르기 — 산 신사 (2026-12-23) | 밤에 석등이 비친 웅덩이가 조명처럼 빛나던 것을 가라앉힘, 낮은 그대로 (`WetFloor.glare_cut`). 옆으로 넓은 화면에서 바닥 안개가 오른쪽에서 끊기던 문제도 고침 | `Scripts/backgrounds/wet_floor.gd`, `Scenes/backgrounds/parts/wet_floor.gdshader`, `Scenes/backgrounds/parts/ground_fog.tscn` |
| 석등 바닥 빛·일렁임 — 산 신사 (2026-12-23) | 석등 빛의 동그란 경계를 없애고 받침·발밑 바닥까지 은은하게 비춤, 양쪽 석등이 서로 다른 박자로 살짝 일렁임 (`MoodLight` 의 `floor_strength`·`flicker`) | `Scripts/backgrounds/mood_light.gd`, `Scenes/backgrounds/parts/lantern_light.tscn`, 설계 `docs/superpowers/specs/2026-12-23-lantern-floor-light-design.md` |
| 산 신사 낮 보정 줄이기 (2026-12-24) | 그림이 뿌옇게 보여 깊이 안개 0.25 → 0.12, 먼 산 흐림 1.5 → 0.75, 낮 공기 색 0.25 → 0.12 (사용자 결정). 깊이 안개·흐림은 노을·밤에도 같이 줄어듦. 화면 앞 아래 구석의 검은 공허 안개(`Frame`)도 뺌 (그림 파일은 남김) | `Scenes/backgrounds/mountain_shrine.tscn`, `moods/time_of_day/mountain_shrine/day.tres` |
| 산 신사 구름 흐름 (2026-12-24) | 난간 너머 구름이 오른쪽 → 왼쪽으로 천천히(1초에 그림 3픽셀) 흐름. 하늘과 먼 산은 고정 (사용자 결정) | `Scenes/backgrounds/parts/cloud_drift.gdshader`, `Art_src/backgrounds/mountain_shrine/make_cloud_strip.py`, 설계 `docs/superpowers/specs/2026-12-24-cloud-drift-design.md` |
| 폭포 흐름 — 산 신사 (2026-12-24) | 먼 산의 폭포 9줄기가 아래로 흐름 (진하기 0.45, 가까울수록 빠름). 물 그림은 그대로 두고 그 자리 안에서 밝고 어두운 줄만 내려감 | `Scenes/backgrounds/parts/mood_haze.gdshader`, `Art_src/backgrounds/mountain_shrine/make_waterfall_mask.py`, 설계 `docs/superpowers/specs/2026-12-24-waterfall-design.md` |
| 빗소리·천둥소리 — 산 신사 (2026-12-24, 소리 확인 대기) | 비 세기를 따라 커지는 빗소리(12초 반복), 번개 0.5~2.5초 뒤 천둥(빠르면 가깝고 크게, 늦으면 멀고 작게). 설정의 효과음 음량을 따름. 소리는 코드로 합성 — 녹음으로 바꾸려면 `Audio/weather/` 파일만 교체 | `Scripts/backgrounds/rain.gd`·`lightning.gd`, `Audio/weather/`, `Art_src/audio/make_weather_sounds.py`, 설계 `docs/superpowers/specs/2026-12-24-weather-sound-design.md` |
| 석등 유닛 그림자 — 산 신사 (2026-12-24) | 밤에 석등 둘이 유닛 그림자를 반대쪽으로 드리움(진하기 0.7, `MoodLight.unit_shadow`, 다른 배경은 기본 0). 앞 전경 단풍 가지는 만들어 봤다가 사용자가 뺌. 센 비의 격자선은 캡처로 보니 튀지 않아 그대로 | `Scripts/backgrounds/lantern_shadow.gd`·`sprite_shadow.gd`, `Scenes/backgrounds/parts/lantern_shadow.tscn`, 설계 `docs/superpowers/specs/2026-12-24-lantern-shadow-design.md` |
| 나무 흔들림·석등 그늘 — 산 신사 (2026-12-23) | 바람이 불 때마다 가지가 통째로 살짝 밀렸다 돌아오고 잎은 작은 다발이 1픽셀씩 까딱임 (`TreeSway`, 걸린 줄·바닥 그림자도 같이). 석등 몸통에도 나무·토리이 그늘 (100%). 구름 그림자가 나무 줄기에 만들던 세로 경계와 줄 위의 하얀 선 고침. 테스트 1795개 통과 | `Scripts/backgrounds/tree_sway.gd`, `Scenes/backgrounds/parts/tree_sway.tscn`, 설계 `docs/superpowers/specs/2026-12-23-tree-sway-design.md` |
| 흔들리는 천·배경 물체 그림자 — 산 신사 (2026-12-23) | 깃발 3개·토리이 천과 술·나무에 걸린 줄이 부드럽게 흔들리고, 나무·토리이·석등이 해·달을 따라 바닥에 그림자를 드리움 (천 그림자도 같이 흔들림). 큰 깃발은 펄럭임, 나머지는 살랑임, 그림자 길이 2.6배, 바람은 오른쪽 → 왼쪽으로 세게 — 사용자 결정. 인스펙터에서 조절 | `Scripts/backgrounds/cloth_sway.gd`·`prop_shadow.gd`, 설계 `docs/superpowers/specs/2026-12-23-cloth-and-prop-shadow-design.md` |
| 구름 그림자 — 산 신사 (2026-12-23) | 낮에 구름 그늘이 바닥·유닛 위로 천천히 지나감 (비가 와도 보임, 밤엔 없음). 진하기 0.48·빠르기 0.05·구름 양 0.44 — 사용자 결정, 인스펙터에서 조절 | `Scripts/backgrounds/cloud_shadow.gd`, `Scenes/backgrounds/parts/cloud_shadow.tscn`, 설계 `docs/superpowers/specs/2026-12-23-cloud-shadow-design.md` |
| 신사 배경 하나로 합침 (2026-12-23) | 신사 정원 의뢰·기본 보스 전투도 산 신사 배경을 씀(그림이 똑같음). 정원 의뢰는 맑음, 맑은 밤엔 반딧불 — 사용자 결정 | `requests/신사 정원의 꺼진 등롱.tres`, `battles/boss_battle.tres`, `Scenes/backgrounds/mountain_shrine.tscn` |
| 비 올 때 먼 산 묻힘 — 산 신사 (2026-12-23) | 비가 셀수록 뒤쪽 산부터 하늘에 묻힘. 비가 없으면 그대로 | `Scripts/backgrounds/battle_mood.gd`, `Scenes/backgrounds/parts/mood_haze.gdshader`, 설계 `docs/superpowers/specs/2026-12-23-rain-far-haze-design.md` |
| 깊이 안개 — 신사 정원·산 신사 (2026-12-23) | 먼 바닥·난간·도리이에 공기 색을 살짝 섞어 유닛이 앞으로 떨어져 보임. 뎁스맵으로 거리를 정하고, 산 신사는 석등을 발밑 바닥 거리로 물리고 바닥이 안쪽으로 갈수록 더 멀어지게 함. 배경만 0.25, 유닛엔 안 검 — 사용자 결정 | `Scripts/backgrounds/battle_mood.gd`, `Scenes/backgrounds/parts/depth_fog.gdshader`, 설계 `docs/superpowers/specs/2026-12-23-depth-fog-design.md` |
| 번개 — 산 신사, 화면 번쩍임 설정 (2026-12-23) | 비가 올 때만 20~40초마다 침, 세기 0.3 — 사용자 결정. 설정 창 "화면 번쩍임" 으로 끌 수 있음. 언어를 바꾸면 설정 창 언어 줄이 어긋나던 것도 고침. 천둥소리는 아직 | `Scripts/backgrounds/lightning.gd`, `Scripts/settings/game_settings.gd`, 설계 `docs/superpowers/specs/2026-12-23-lightning-design.md` |
| 공중 입자 — 신사 정원·산 신사 (2026-12-23) | 낮엔 단풍잎, 밤엔 하얀 반딧불 (해 질 녘에 서서히 바뀜). 양은 둘 다 0.4 — 사용자 결정. 산 신사는 단풍잎만, 비가 오면 줄어듦. 인스펙터에서 양·색·시각 조절 | `Scripts/backgrounds/air_particles.gd`, `Scenes/backgrounds/parts/falling_leaves.tscn`·`fireflies.tscn`, 설계 `docs/superpowers/specs/2026-12-23-air-particles-design.md` |
| 비 부품 — 산 신사 (2026-12-22, 사용자 확인 대기) | `Rain` 노드 인스펙터에서 세기(`amount`, 기본 0 = 비 없음, 산 신사 0.3). 비는 그 전투의 날씨가 정함(`WeatherData.rain`, 2026-12-27)·비 색·흐린 정도·흐린 색 조절. 빗줄기 두 겹·튀는 물방울·웅덩이 물결, 바닥이 젖고 하늘이 흐려짐. 센 비(0.6~)의 밤에 격자선이 어두운 문제 남음 | `Scenes/backgrounds/parts/rain.tscn`, `Scripts/backgrounds/rain.gd`, 설계 `docs/superpowers/specs/2026-12-22-rain-design.md` |
| 젖은 바닥 반사 — 산 신사 (2026-12-22, 사용자 확인 대기) | 웅덩이 3개에 배경(석등·하늘·나무)이 실시간으로 비침. 거울처럼 또렷하지 않게 조금 번짐(`WetFloor.blur` 3, 사용자 결정). 돌바닥과 유닛은 `WetFloor.wetness`(젖음)만큼 비침 — 산 신사는 평소 0.35 로 살짝(사용자 결정), 비를 넣을 때 1 로 올림. 유닛 반사는 공격·피격 동작과 카드 연출도 따라 함. 산 신사 격자는 웅덩이와 안 겹쳐서 유닛은 돌바닥에만 비침 | `Scenes/backgrounds/parts/wet_floor.tscn`·`unit_reflection.tscn`, `Scripts/backgrounds/`, 설계 `docs/superpowers/specs/2026-12-22-wet-floor-reflection-design.md` |
| 배경 흔들림 시험 후 뺌 — 산 신사 (2026-12-22) | 마스크(깃발·잎·웅덩이) + 셰이더로 640×360 칸 단위 정수 칸만 가로로 옮겨 봤으나, 줄 단위로 미는 방식이라 천은 찢어지듯·잎은 떨리듯·웅덩이는 깨지듯 보여 전부 뺌 (사용자 결정). 움직임은 나중에 손그림 애니메이션으로. 기록: 설계 `docs/superpowers/specs/2026-12-22-background-sway-design.md` | — |
| 배경 노멀맵 시험 — 산 신사 테라스 (2026-12-22) | Gemini(나노바나나 3)로 테라스 그림의 노멀맵을 만들어(2688×1512) 640×360 으로 줄이고 원본 알파로 자름. 위치 어긋남 0px, 오른쪽 아래 Gemini 워터마크 자리는 원본 밝기에서 노멀을 계산해 다시 그림. Terrace 텍스처를 `CanvasTexture`(diffuse + normal, Nearest)로, 석등 두 곳에 `lantern_light.tscn`(높이 100·범위 3) 추가. 석등 빛이 뒤 하늘·구름을 밝히지 않게 Sky·Clouds 의 light_mask 0 (봉우리는 원래 0). 발광: 석등 불창 색(#fff0c4·#ffffff·#e2b875·#f6c772)만 뽑은 `_e.png` 를 Terrace 자식 `Emission`(UNSHADED, self_modulate 1.5 — 1 이면 석등 빛 받은 것보다 오히려 어두워지고 2 면 창 모양이 번져 뭉개짐)으로 겹침 | `Art/backgrounds/battle/mountain_shrine/mountain_shrine_4_terrace_n.png`, `Scenes/backgrounds/mountain_shrine.tscn` |
| 배경 픽셀화·유닛 폴더 정리 (2026-12-22) | 산 신사 배경 5층을 640×360 픽셀 그림으로(테라스·봉우리는 신사 정원 그림과 같아 그대로, 하늘·구름·공허 테두리는 줄이고 색 줄임), Nearest. 산 신사·신사 정원 빛줄기 뺌. 산 신사 격자판 수평·좌우 대칭. 적 행동 예고 아이콘이 배경 어둠을 안 받게(UNSHADED). 유닛 데이터를 유닛마다 폴더로(`entities/units/<이름>/`, `enemies/<배경>/<이름>/`), 적 그림 가져오기도 같은 모양으로 만듦 | `Art/backgrounds/battle/mountain_shrine/`, `Scenes/backgrounds/mountain_shrine.tscn`, `Scenes/ui/battle_screen/unit_token.tscn`, `entities/units/`, `addons/card_importer/enemy_frames_builder.gd` |
| 홍연 할퀴기 동작 + 노말·발광 맵 (2026-12-13) | Aseprite `hongyeon_harqui` 에 기존 공격과 같은 맵 레이어(`Normal`·`Emission{Hair,Tie,Cuffs,Gold}`·`Maps{Specular,AO,PartMask}`)를 만들고, 스미어용 `Emit_Smear`·`SmearMask` 를 더함(스미어 노말은 평평하게). 스미어는 스미어에만 쓰인 색(#f9c5c8·#fdfcfb)으로 가르고 바깥선에 둘러싸인 허벅지는 몸으로 남김, 팔 든 장은 가장 큰 머리색 덩어리를 머리로. Godot: `harqui` 태그(2~8장) 7장을 그림·노말·스페큘러 시트 + `CanvasTexture` 로 `hongyeon_frames` 의 `harqui` 애니메이션(10fps, 장 길이 0.9·0.9·1.1·0.5·0.5·0.6·0.9, 반복 없음)에. 연출 `Scenes/performances/hongyeon/hongyeon_harqui.tscn`(공격 연출 바탕: 웅크린 장에서 멈춤 + 눈빛 0.18초, 0.44초 순간이동 + 대상 발밑 할퀴기 적중 이펙트, 0.49초 타격, 1.05초 복귀)을 할퀴기 카드와 강화 3종에 연결. 맵 스크립트는 Aseprite 폴더 `hongyeon/attack/backup/gen_harqui_maps.py`·`build_harqui.lua`. `test_hongyeon_mark.gd` 2개 실패는 이전부터(표식 연출 씬이 테스트와 다름) | `Art/characters/hongyeon/harqui/`, `entities/units/hongyeon_frames.tres`, `Scenes/performances/hongyeon/hongyeon_harqui.tscn`, `cards/data/홍연/할퀴기.tres`, `tests/data/test_hongyeon_lit_frames.gd`, `tests/performances/test_hongyeon_harqui.gd` |
| 할퀴기 적중 이펙트 (2026-12-13) | PXF 에서 만든 **대상 자리** 이펙트(홍연 모션 궤적이 아니라 맞는 적 위치에 뜸): 혈조 색 발톱 3줄이 적 왼쪽 무릎 높이에서 발목을 얕은 U자로 스치고 오른쪽 위로 찢어 올라가며, 줄 간격이 6px → 20px 로 벌어짐. 섬광·불똥 없음. 256×128 11장 40fps(0.275초), 원점 = 대상 발밑 가운데. `SmokePuff` 라 연출 씬에 놓고 `puff` 키. 홍연 할퀴기 연출에서 씀 | `Scenes/performances/claw_hit.tscn`, `Art/vfx/claw_hit.png`, PXF 그래프 `Art_src/vfx/claw_hit.pxf.json` |
|---|---|---|
| 탑다운 사무소 (2026-12-15) | 왼쪽 메뉴 대신 위에서 본 방을 걸어 다니며 물건을 써서 패널을 연다. 시험판(옆으로 걷기 포함)은 버리고 정식 코드로 새로 만듦. 방·가구 그림과 4방향 걷기 그림은 아직 (색 상자·콩 뛰기) | `Scenes/ui/office_screen/office_room.tscn`, `Scripts/ui/office_room.gd`·`office_prop.gd`·`office_floor.gd` |
| 큰 칸 공허 지도 (2026-12-15) | 슬더스식 지도를 육각 25칸 탐사로 바꿈: 등불·잠식, 결정 3개 정화(효과가 실제 전투 상태로 걸림), 전투 전 물러나기, 버려진 짐, 이벤트·휴식 효과. 숫자는 전부 시험값이라 밸런스 조정 필요 | `Scripts/stage/`, `Scripts/ui/stage_map.gd`, `stage/explore_data.tres`, 설계 `docs/superpowers/specs/2026-12-15-topdown-office-big-cell-map-design.md` |
| 컷신 숨기기·자동·기록·건너뛰기 (2026-12-12) | 컷신 오른쪽 위 버튼 4개. 숨기기(말풍선·버튼 감춤, 클릭·키로 되돌림), 자동(글 길이만큼 보여 주고 넘김), 기록(지난 대사 창, 열린 동안 일시정지), 건너뛰기(바로 끝). 튜토리얼 씬 1~3 에 들어감 | `Scenes/ui/cutscene_controls/`, `Scripts/ui/cutscene_controls.gd`, `Scripts/cutscenes/cutscene.gd` |
| 튜토리얼 씬 1~3 대사 (2026-12-12) | 확정 대사(한/영 55줄)를 넣고 씬 2 첫 사무소·씬 3 기차 컷신을 만듦. 사무소 **일지**에서 하나씩 골라 보고, 끝나면 일지로 돌아옴. 화자 홀트·브랜트·이네스 추가, 아이 A/B 이름은 네드·토비. `{player_name}` 은 이름 입력이 생기기 전까지 "주인공". 배경은 튜토리얼 그림 6장(`Art/backgrounds/cutscenes/`), 아이·간식 카트 그림은 임시, 새 게임에서는 저절로 나오지 않음 | `dialogue/scene_0*.csv`, `Scenes/cutscenes/`, `tests/cutscenes/test_scene_02_03.gd` |
| 다국어 2부 (2026-12-12) | 데이터 글을 `*_loc` 언어 묶음 + `loc_*()`(`Loc.pick`: 언어 → 2글자 → ko)로 바꾸고(옛 `*_ko/_en` 필드 삭제, 카드 가져오기는 zip 언어를 그대로 담고 내보내기는 ko+en), 화면 글자는 `i18n/ui.csv` 키(`UI_<화면>_<무엇>`, 약 150개)로. `tests/i18n/test_ui_keys.gd` 가 키·자리표시자·한글 하드코딩(끝낸 파일만) 검사, `KoOnlyLabel` 로 꾸밈 영어 중복 숨김, `--loc-pseudo` 로 긴 글 넘침 확인. 영어 데이터는 아직 거의 없음(ko fallback). 미룬 것: 가방 버리기 칸이 오른쪽 밖으로 나감(기존 레이아웃 버그), 가짜 글에서 의뢰 게시판 탭 폭·묘지 라벨 잘림 | `Scripts/util/loc.gd`, `i18n/ui.csv`, `tests/i18n/`, 설계 `docs/superpowers/specs/2026-12-11-localization-design.md` |
| 컷신·대사 (2026-12-11) | 대사 CSV(`keys,_speaker,_expression,_memo,ko,en`, `dialogue/`)를 Godot 번역으로 쓰고 한/영 전환(`GameSettings.locale`, 언어 줄은 타이틀 설정 창에만, 빈 칸은 ko fallback). 컷신 재생기 `Cutscene` — AnimationPlayer `play` 의 Call Method 키 `say(키)` 로 말풍선(`SpeechBubble`: 한 글자씩, 클릭·스페이스·엔터, 화자 `SpeakerData` 에 일러스트 있으면 일러스트 말풍선). 씬 1 고아원 22줄(임시 그림, 끝나면 사무소). 아직 흐름에 연결 안 됨. 내보내기 프리셋을 만들 때 `*.csv` include 필요 | `Scripts/cutscenes/`, `Scenes/cutscenes/`, `Scenes/ui/speech_bubble/`, `dialogue/` |
| 눈빛 번쩍 이펙트 (2026-12-11) | 그림 없이 Godot 그라데이션으로 만든 **눈빛** `eye_glare.tscn` (`EyeGlare`: 둥근 빛 Glow + 가로 빛줄기 Streak, 더하기 블렌드, `glare` 0.35초). 연기와 같은 `puff` 키 규약, 연출 화면 독도 막대 시간으로 미리보기(`preview_at`). 홍연 표식 연출 0.45초(가리키기 시작)에 눈 자리 (29, −129) | `Scripts/performances/eye_glare.gd`, `Scenes/performances/eye_glare.tscn`·`hongyeon_mark.tscn`, `addons/performance_stage_view/stage_view.gd`, 설계 `docs/superpowers/specs/2026-12-11-eye-glare-design.md` |
| 표식·충격파 이펙트, 피격 불똥 다듬기 (2026-12-10) | 피격 불똥을 흰 충격파 고리(0.2→1.0배, 0.18초) + 끝만 밝은 혜성 꼬리 불똥 35개(점점 작아짐)로. PXF 에서 다듬은 **표식 이펙트** `mark_effect.tscn`(`Art/vfx/pyosik.png`, 십자가 커짐→줄어듦→커지며 가운데부터 사라짐)과 홍연 표식 연출 `hongyeon_mark.tscn`(아직 카드에 연결 안 함). **순간이동 충격파** `shockwave_puff.tscn`(`Art/vfx/chunggyuk.png`, 흰 고리가 뒤로 밀려나며 퍼짐) — 홍연 공격에 넣어 봤다가 뺌. `SmokePuff.min_travel` = 이동 거리(`CardPerformance.stage_distance`)가 짧으면 재생 안 함. 혈갑 bloodswirl 그림 삭제 — 혈갑 데이터 테스트 9개 실패 중 (정리 필요) | `Scenes/performances/hit_burst.tscn`·`mark_effect.tscn`·`hongyeon_mark.tscn`·`shockwave_puff.tscn`, `Scripts/performances/smoke_puff.gd`, 설계 `docs/superpowers/specs/2026-12-10-shockwave-min-travel-design.md` |
| 묘지 연출 (2026-12-10) | 쓴 카드가 놓는 즉시(공격 연출과 동시에) 손패에서 빠져 오른쪽 묘지 뭉치로 날아가고 남은 카드는 미끄러짐. 차례 끝 손패 전부도 한 장씩 묘지로, 제외(소멸) 카드는 그 자리에서 흐려짐. 묘지 뭉치(임시 뒷면, 버튼 줄 위) + "묘지 N"(도착한 장만 셈). 덱 뭉치는 왼쪽 아래 모서리에 반만 보이게 옮김 | `Scripts/ui/battle_screen.gd` (`_release_card`), 씬 `battle_screen.tscn` 의 `DiscardPile` |
| 카드 드로우 연출 (2026-12-10) | 차례 시작·카드 효과로 뽑힌 카드가 왼쪽 아래 덱 뭉치에서 뒷면으로 한 장씩(0.07초 간격) 날아와 손패 자리에서 뒤집힘 (5장 약 0.63초). 손패를 코드가 직접 배치해 카드가 늘고 줄 때 미끄러짐, 쓴 카드 외 노드는 유지. 날아오는 카드는 마우스로 못 고르고 도착한 카드는 바로 사용 가능. 덱 뭉치(임시 뒷면) + 장수, 카드 뒷면 `CardView.set_face_down`. 값은 `BattleScreen` 인스펙터 "드로우 연출" (출발 소리 `draw_sound` 비어 있음). 사용·버리기 연출은 다음 | `Scripts/ui/battle_screen.gd`, `Scripts/ui/hand_layout.gd`, `Scripts/ui/card_view.gd`, 씬 `battle_screen.tscn`(`Hand`·`DeckPile`·`DrawSound`)·`card_view.tscn`(`Back`), 설계 `docs/superpowers/specs/2026-12-09-card-draw-animation-design.md`, 계획 `docs/superpowers/plans/2026-12-10-card-draw-animation.md` |
| 피해 계산 단계 이름 (2026-12-10) | StS2 Modify 단계 참고. 흩어져 있던 피해 계산을 `DamageCalc` 의 이름 있는 9단계(기준값 → 카드 보너스 → 배율 → 치명 → 내림 → 대신 맞기 → 주는·받는 % → 최종 추가 → 방어도)로 묶음. 계산 결과는 그대로. 손패 피해 숫자에 들끓는 피가 안 오르던 것 수정 | `Scripts/battle/damage_calc.gd`, 설계 `docs/superpowers/specs/2026-12-10-damage-stages-design.md` |
| 전투 기록 통일 (2026-12-10) | StS2 CombatHistory 참고. 기능마다 따로 세던 `BattleUnit.round_attackers`(무리 사냥)·`build_counts`(본능 후보)를 지우고 `Battle.history`(`BattleHistory`: 카드 사용·피해 기록 + 라운드 번호, 이벤트 전에 기록)에 묻게 바꿈. 게임 동작 변화 없음 — 자동 플레이 결과도 같은 시드에서 그대로 | `Scripts/battle/battle_history.gd`, 설계 `docs/superpowers/specs/2026-12-10-battle-history-design.md` |
| 자동 플레이 스모크 테스트 (2026-12-10) | StS2 AutoSlay 참고. 봇(`AutoPlayer`)이 화면 없이 실제 의뢰 8개 × 시드 3개를 지도 시작 → 보스(또는 전멸)까지 무작위로 돈다 (카드·대상·덮치기 칸·아이템·이동·본능 고르기·보상·상점). 실패: 전투가 행동 2,000번 안에 안 끝남, 열린 차례 없이 멈춤, `targets_for` 등이 된다고 한 행동을 `play` 가 거절, 노드 50개 안에 안 끝남, 스크립트 오류. 첫 결과 성공 15 · 전멸 9 · 멈춤 0, 약 11초 | `tests/helpers/auto_player.gd`, `tests/smoke/test_auto_play.gd`, 설계 `docs/superpowers/specs/2026-12-10-auto-play-smoke-design.md` |
| 피격 찌그러짐 (2026-12-09) | hit 순간 맞은 대상 그림이 발밑 기준으로 가로 1.15·세로 0.85 배가 됐다가 0.25초 동안 탄성 있게(elastic out) 원래 크기로. 넉백과 같이 행위자 자신은 빼고, 히트스톱 영향 없음. 공통값 `BattleScreen.squash`·`squash_return`, 카드별 `CardPerformance.squash`(0 이하 = 공통값)·`squash_return`(음수 = 공통값). 겹쳐 맞아도 원래 크기로 돌아오고, 피격 이펙트 자리(`UnitToken.center_of`)는 원래 크기 기준. 연출 화면 독도 같은 곡선(`BattleScreen.squash_at`) | `Scripts/ui/battle_screen.gd`, `Scripts/performances/card_performance.gd`, `addons/performance_stage_view/stage_view.gd`, 설계 `docs/superpowers/specs/2026-12-09-hit-squash-design.md` |
| 적 행동 예고 (2026-12-08) | 라운드 시작에 적이 행동 수만큼 카드를 미리 정하고(`BattleUnit.intents`), 차례엔 그 카드만 씀. 대상은 실시간(근접 = 지금 같은 행 맨 앞, 원거리 = 기억한 대상, 못 고르게 되면 그 자리에서 다시 고름), 대상이 없거나 못 쓰면 행동 취소 ("한 장 더 뽑기" 규칙 없앰), 적에겐 카드 대체 없음. 화면: 적 머리 위 아이콘(공격·방어·이동·기타, 카드 효과로 자동, 임시 그림 `Art/ui/intent/`), 마우스를 올리면 마우스 오른쪽에 카드 정보(그 적의 지금 스탯 수치) + 대상 칸·유닛 강조 + 그 적에서 대상까지 화살표(자신이 대상이면 없음). 올리지 않으면 타겟팅은 안 보임. 버그 수정: 마우스를 올린 아이콘이 적 행동으로 사라질 때 화면이 다시 그려지며 아이콘 지우기가 무한 반복해 멈추던 것 (`UnitToken._refreshing_intents`) | `Scripts/battle/enemy_intent.gd`·`enemy_ai.gd`·`Battle.intent_origin`, `Scripts/ui/intent_icon.gd`, 씬 `Scenes/ui/battle_screen/intent_icon.tscn`·`unit_token.tscn` 의 `IntentRow`·`battle_screen.tscn` 의 `IntentCard`, 설계 `docs/superpowers/specs/2026-12-08-enemy-intent-design.md` |
| 카드 가져오기 | 웹 카드 에디터 내보내기(zip) → Godot 카드 데이터. 다시 가져와도 Godot에서 붙인 효과·비용·조건은 유지. 덱 폴더 = 덱 이름, 파일 이름 = 카드 이름(2026-11-05, 이름이 바뀌면 파일을 옮겨 uid 유지) | 프로젝트 → 도구 → 카드 가져오기... (`addons/card_importer`) |
| 카드 내보내기 (2026-11-09) | 가져오기의 반대 방향. Godot 카드·키워드·그림 → 웹 에디터 형식 zip → 웹 에디터의 "가져오기" 버튼으로 미리보기 후 적용. 추가·변경만 하고 삭제는 안 함, 이미 있는 덱 이름은 유지, 내용이 같은 그림은 다시 올리지 않음. Godot 쪽 효과·비용·조건은 안 나감 | 프로젝트 → 도구 → 카드 내보내기... (`addons/card_importer/card_exporter.gd`) |
| 장비 에디터 (2026-11-10) | 웹 카드 에디터에 장비 탭 추가 (종류·등급·스탯 줄·키워드·그림·설명). 같은 zip 으로 카드 가져오기·내보내기에 장비 포함. 웹 칸만 덮어쓰고 Godot 에서 붙인 상태(버프·특수 효과)는 유지, 착용 중인 장비는 지우지 않음. 장비 스탯은 착용 중 항상 적용, HP 보너스는 시작 HP 에도 반영 | 웹 에디터 장비 탭, `addons/card_importer/equipment_importer.gd`, `Scripts/statuses/equipment_data.gd`, 설계 `docs/superpowers/specs/2026-11-10-equipment-editor-design.md` |
| 소비 아이템 에디터 (2026-11-16) | 웹 카드 에디터에 소비 아이템 탭 추가 (이름·설명·그림·키워드·효과 줄: HP 회복 / SP 회복 [고정·%, % 는 최대치 기준] / 스탯 버프 [스탯·고정·%·지속 턴]). 등급 없음. 내보내기 zip 의 `cards.json` 에 `consumables` 키, 웹 가져오기도 읽음. Godot 가져오기는 2026-11-17 (아래 "소비 아이템 대상·범위·가져오기") | 웹 에디터 소비 아이템 탭, 설계 `docs/superpowers/specs/2026-11-16-consumable-editor-design.md` |
| 소비 아이템 대상·범위·가져오기 (2026-11-17) | 웹 에디터 소비 아이템에 **사용 대상**(아군/적/둘 다)·**범위**(5×5)를 정하고 수치에 **음수** 허용. 카드 가져오기가 `consumables` 를 `items/consumables/<이름>.tres` 로 가져옴(웹 칸만 덮어씀, `effects` 유지, id 없는 시험 아이템은 그대로, 스탯 버프 줄은 빼고 확인 창에 경고). 전투: 적에게도 끌어서 사용, 범위 안 같은 편 모두에게 적용, 음수 HP 는 **피해가 아닌 HP 감소**(방어도·피격 효과 없음, `HP_LOST`), 음수 SP 는 0 에서 멈춤, 끌 때 범위 칸 표시 | 웹 에디터, `addons/card_importer/consumable_importer.gd`, `Battle.use_item`·`lose_hp`·`item_affected`, 설계 `docs/superpowers/specs/2026-11-17-consumable-targets-design.md` |
| 소비 아이템 특수 효과 (2026-11-17) | 웹 효과 줄로 못 적는 아이템을 Godot `effects` 로 구현: **폭탄** 범위 안 적마다 고정 피해 10(치명 없음, 방어도에 막힘), **쉴드 포션** 고정 방어도 10, **분노 포션** 새 상태 분노(`rage_potion`, 공격 +10% × 수치, 받은 유닛 자신의 엔드 페이즈에 전부 사라짐). 다시 가져와도 유지. 분노 포션의 웹 버프 줄은 여전히 가져올 때 빠짐 | `items/consumables/폭탄·쉴드 포션·분노 포션.tres`, `statuses/data/rage_potion.tres`, 설계 `docs/superpowers/specs/2026-11-17-consumable-special-effects-design.md` |
| 이동 버튼 (2026-11-17) | 이동 칸(하늘색)이 항상 떠 있던 것을 **이동 버튼**으로 바꿈: 버튼을 눌러야 갈 수 있는 칸이 빛나고, 칸을 누르면 이동 후 모드가 꺼짐. ESC·우클릭·카드/아이템 고르기·차례 종료로도 꺼짐. 이동력 0·적 차례·연출 중엔 버튼 비활성 | `battle_screen.gd` (`toggle_move`, `is_move_mode`), 씬 `BottomRight/MoveButton`, 설계 `docs/superpowers/specs/2026-11-17-move-button-design.md` |
| 캐릭터별 기본 카드 연출 + 홍연 공격 (2026-12-06) | 카드에 연출 씬이 없으면 **카드 분류에 맞는 행위자의 기본 연출**을 재생 (`UnitData.attack_performance`·`skill_performance`·`special_performance`, 고르는 곳 `CardPerformance.scene_for` — 카드 전용 연출 → 분류별 기본 연출 → 없으면 제자리 동작). 적 전용 카드는 기본 연출 없음. 홍연 공격 시트 10장(`Art/characters/hongyeon/attack/`, 노말·스페큘러 포함)을 `attack` 동작으로, 기본 공격 연출 `hongyeon_attack.tscn`: attack 재생하며 0.5~0.9초 대상 쪽으로 스텝 → 0.9초(주먹 뻗는 장) hit·결과·카메라 1.15배 → 1.3초 끝, 복귀는 공통값. 위치·타이밍은 시작값이라 에디터에서 맞출 것. 홍연 idle 그림은 `idle/` 폴더로 옮김. 연출 미리보기(`performance_preview.tscn`) 목록에도 기본 연출 카드가 들고 행위자는 그 연출을 가진 주인으로 (2026-12-07, `PerformancePreview.performer_of`). 에디터 "연출 화면" 독도 행위자 동작 장을 `Actor:animation` 키에서 지난 시간으로 계산해 보여 줌(`Actor:frame` 트랙이 있으면 그대로), 기본 행위자는 이 연출을 기본 연출로 가진 아군도 찾음. 홍연 공격을 돌주먹처럼 다시 짬 (2026-12-07): attack 3~5번 장 가드(0.1초씩) → 0.3초 6번 장에서 순간 이동(Smear) → 0.45초 9번 장 hit·결과·줌 → 0.9초 복귀, 길이 1초, 효과음 없음, 장은 `Actor:frame` 키, 흔들림 30·넉백 100. 히트스톱 완전 정지 구간 `hitstop_freeze` 추가(정지 → 슬로모션, 연출 화면 독 ▶ 도 같음, 설계 `docs/superpowers/specs/2026-12-07-hitstop-freeze-design.md`), 홍연 = 정지 0.1초 → 0.2배속 0.25초. 임팩트 프레임(실루엣) 추가: 타임라인 `impact(time)` 키 → 배경 검게(`World/ImpactBack`)·행위자·맞은 대상 흰 실루엣·나머지 유닛 검게, 연출 화면 독도 같음, 홍연은 지금 안 씀(사용자가 키를 뺌). 순간 이동 잔상 부품 `Scenes/performances/afterimage.tscn` (Actor 아래, 출발 자리에 반투명 잔상 3개가 0.3초에 사라짐, 홍연 공격에 붙음, 설계 `docs/superpowers/specs/2026-12-07-afterimage-design.md`). 연기 노드 `Scenes/performances/smoke_puff.tscn` (2026-12-09, 연출 씬에 직접 놓고 자리·좌우반전을 정한 뒤 타임라인 Call Method `puff` 키로 재생, 연출 화면 독에도 보임. ). 피격 불꽃 `Scenes/performances/hit_spark.tscn` (2026-12-09, `OneShotEffect`, 피격 이펙트는 연출 화면 독에도 보임) — 만들었다가 공통 피격 이펙트에서는 뺌. 공통 피격 이펙트 = 피격 불똥 `Scenes/performances/hit_burst.tscn` (2026-12-09, 맞은 캐릭터 그림 가운데(넉백 전 자리)에서 빛 고리가 퍼지고 길쭉한 선 불똥 20개가 공격 방향 = 대상 뒤쪽으로 튐, 연출 화면 독 ▶ 에도). 방향 있는 화면 흔들림: 공격 방향으로 밀렸다 되튀며 줄어듦(`shake_cycles`·`shake_side` 인스펙터), 카메라 밀어 주기(`camera_push`, 홍연 40), 연출 화면 독도 같음. 준비 동작 완급: 5번 장(가드)에서 0.12~0.36초 멈췄다 0.36초 순간 이동, 6~9번 장을 0.09초에 몰아침 (타격 0.45초 그대로). 집중선은 해 봤다가 뺌(stash) (설계 `docs/superpowers/specs/2026-12-07-directional-shake-design.md`) (설계 `docs/superpowers/specs/2026-12-07-impact-frame-design.md`) | `Scripts/performances/card_performance.gd`, `Scripts/battle/unit_data.gd`, `Scenes/performances/hongyeon_attack.tscn`, 설계 `docs/superpowers/specs/2026-12-06-default-card-performance-design.md` |
| 키워드 파일 이름 (2026-11-10) | `cards/keywords/` 파일 이름을 id 대신 키워드 이름으로 (겹치면 `_<id>`). 게임은 `KeywordData.find` 로 파일 안의 id 로 찾음. 기존 id 이름 파일은 다음 카드 가져오기 때 자동으로 이름이 바뀜 | `Scripts/cards/keyword_data.gd`, `addons/card_importer/card_importer.gd` |
| 홍연 전투 그림·혈갑 이펙트 (2026-11-23) | 홍연 idle(128px 8칸, 칸당 300ms)을 전투 그림으로 연결 (`hongyeon`·시험용 홍연 둘 다). 유닛별 그림 배율 `UnitData.battle_scale`(브람 일러스트 = 1, 128px 픽셀 = 10 → 화면 2배)·픽셀 그림 Nearest(`battle_pixel_art`), 중심 위치는 배율과 상관없이 같음. 상태에 **전투 이펙트** 칸(`StatusData.effect_behind`/`effect_front`): 그 상태를 가진 동안 유닛 그림 뒤·앞에 반복 재생, 상태가 사라지면 같이 사라짐. 혈갑에 bloodswirl(80칸, 20 FPS) 연결. 연출 씬(Actor)에는 아직 배율 미적용 | `entities/units/hongyeon_frames.tres`, `statuses/effects/`, `Art/vfx/hongyeon/`, `Scripts/ui/unit_token.gd`, 씬 `unit_token.tscn` 의 `Sprite/EffectBehind`·`EffectFront` |
| 적 그림 21종 (2026-11-25) | 배경 7개 × 적 3종, 동작 서기(`idle`, 반복)·맞기(`hit`)·공격(`attack`) 한 장씩. 그림은 `Art/enemies/<배경>/<이름>/<이름>_<동작>.png`, 새 메뉴 **프로젝트 → 도구 → 적 그림 가져오기...** 가 `entities/units/enemies/<배경>/` 에 그림 묶음(`<이름>_frames.tres`, 매번 다시 채움)과 유닛(`<이름>.tres`, 없을 때만 — 시험용 적 A 의 스탯·덱 복사, 배율 2.7)을 만듦. 공용 `타격`·`사격` 카드 동작 = `attack`. 연출 씬 없는 카드로 맞아도 `hit` 재생. 시험 전투 적 = 산 신사 3종(금 간 수호 석상·종이 등롱 요괴·원령 무녀). 스탯·덱은 아직 전부 임시 | `addons/card_importer/enemy_frames_builder.gd`, `Art/enemies/`, `entities/units/enemies/`, 프롬프트 `docs/art/2026-11-25-enemy-sprite-prompts.md` |
| 전투 그림 발밑 피벗 (2026-11-25) | 전투 그림의 기준점을 **발밑**으로: 규약 = 한 그림 묶음의 프레임은 모두 같은 캔버스 크기, 두 발 가운데가 캔버스 아래 가운데 (`SpritePivot.foot_offset` → offset = (0, -캔버스 높이/2)). 유닛 박스의 `Sprite` 노드 위치(지금 칸 중심)에 발이 선다 — 높이를 바꾸려면 `unit_token.tscn` 의 `Sprite` position. 브람 5동작 PNG 를 1548×1362 공통 캔버스로 패딩(동작 바뀔 때 안 튐), 홍연 idle 을 4px 왼쪽으로, 상태 이펙트도 바닥 가운데가 발밑에. 연출 Actor·연출 화면 탭도 같은 규약 | `Scripts/ui/sprite_pivot.gd`, `Scripts/ui/unit_token.gd`, `Scripts/performances/card_performance.gd`, `addons/performance_stage_view/stage_view.gd`, `Art/characters/bram_welburn/`, `Art/characters/hongyeon/hongyeon_idle.png` |
| 적 그림 발밑 맞춤 (2026-11-27) | 적 21종 PNG 를 발밑 규약대로 다시 자름: 적마다 idle 의 맨 아래 줄 가운데 = 발, 세 동작을 같은 만큼 옮겨(동작 바뀔 때 안 튐) 발이 캔버스 아래 가운데에 오게. 아래 빈칸 9~18px 가 없어져 적이 떠 보이지 않음. 분수 가고일·네온 깡패는 발보다 아래로 나온 몇 px(4·1)가 잘림. 배율·.tres 는 그대로 | `Art/enemies/` |
| 캐릭터 노말맵·스페큘러 (2026-11-27) | 홍연 idle 에 Aseprite `Normal`·`Specular` 레이어를 붙임: 같은 배치 시트(`_normal`·`_specular.png`, 발밑 피벗에 맞춰 4px 왼쪽)를 기본 색과 함께 `CanvasTexture` 로 묶고 idle 프레임이 그것을 씀. 노말은 OpenGL 방식(초록 = 위) 그대로. **조명은 캐릭터만**: 유닛 그림 `light_mask` 2번 층, 조명은 2번 층만 비춤 → UI·배경·상태 이펙트는 그대로. 시험 조명 = 산중 신사 배경의 `CharacterLight`(PointLight2D, 세기 0.5, 높이 150) — 위치·세기는 에디터에서 맞추면 됨. 조명은 더하기라 빛 받는 쪽만 밝아짐(어둡게 하는 연출은 다음 단계). 노말맵 없는 유닛(브람·적)도 조명 근처면 고르게 밝아짐. 다음: Emission·AO·PartMask | `Art/characters/hongyeon/hongyeon_idle_canvas.tres`, `entities/units/hongyeon_frames.tres`, `Scenes/backgrounds/mountain_shrine.tscn`, `Scenes/ui/battle_screen/unit_token.tscn`, 설계 `docs/superpowers/specs/2026-11-27-character-normal-specular-design.md` |
| 전투 화면 층 나누기 — 전투 무드 1단계 (2026-11-27) | 다음 단계에서 월드만 어둡게·조명·화면 효과를 받게 하려고 전투 화면을 CanvasLayer 로 나눔. 0층 = `World`(배경·격자·유닛), 1층 = 화면 효과 자리(비움), 2층 `UiLayer` = 라벨·손패·패널·버튼, 3층 `FrontLayer` = `WorldFront`(연출·피해 숫자), 4층 `OverlayLayer` = 가방·조준 화살표·결과 창·← 사무소로. 그리기 순서·노드 이름은 예전 그대로라 보이는 것은 같음. **화면 흔들기는 이제 루트가 아니라 뷰포트 `canvas_transform` 을 흔듦**(CanvasLayer 는 부모를 안 따라서) — 2~4층은 follow_viewport 라 같이 흔들리고 층끼리 좌표가 안 어긋남. 흔드는 중 화면이 닫히면 되돌림. 연출 미리보기 씬의 Panel 은 CanvasLayer 10 으로 올림 | `Scenes/ui/battle_screen/battle_screen.tscn`, `Scripts/ui/battle_screen.gd`, `Scenes/performances/performance_preview.tscn`, 설계 `docs/superpowers/specs/2026-11-27-battle-mood-design.md`, 계획 `docs/superpowers/plans/2026-11-27-battle-screen-layers.md` |
| 전투 무드 노드 — 전투 무드 2단계 (2026-11-27) | 배경 씬 맨 앞에 `Scenes/backgrounds/parts/battle_mood.tscn` 을 넣고 인스펙터로 분위기를 맞춤 (`@tool`, 에디터 2D 화면에 바로 보임). 값: 어둠 색(CanvasModulate, 월드 0층만), 하늘 위·아래 색(투명한 하늘 뒤에 깔림), 캐릭터 보조광(색·세기·각도, 캐릭터만 비춤), 비네트·냉난 대비(1층 화면 셰이더), 빛 번짐(WorldEnvironment glow, UI 층은 안 받음), 공기원근(haze_targets 에 먼 배경 노드를 넣으면 푸르고 뿌옇게). 색수차는 픽셀 그림이 번져서 뺌. 시작 값 = 시험 '밤 + 캐릭터 보조광'. 부품: `lantern_light.tscn`(석등 빛 + 헤일로), `ground_fog.tscn`(흐르는 바닥 안개) — 배경에 원하는 만큼 놓음. 아직 어떤 배경에도 안 넣음(3단계 신사 정원에서) | `Scripts/backgrounds/battle_mood.gd`, `Scenes/backgrounds/parts/`, 계획 `docs/superpowers/plans/2026-11-27-battle-mood-node.md` |
| 신사 정원 배경 (밤 무드) — 전투 무드 3단계 (2026-11-27) | 새 배경 `Scenes/backgrounds/shrine_garden.tscn`: BattleMood(밤) → 먼 산 `shrine_garden_far.png`(공기원근, **빛 안 받음** light_mask 0) → 바닥·나무·도리이 `shrine_garden_near.png` → 석등 빛 둘(석등 불 자리) → 바닥 안개 → 아군·적 격자판(좌우 대칭, 윗변·아랫변 수평). **캐릭터 보조광은 PointLight2D** — DirectionalLight2D 는 range_item_cull_mask 를 무시하고 배경까지 비춰서 화면이 밝아졌음(시험으로 확인). 멀리 둔 큰 점광이라 한 방향 빛처럼 보임, `fill_angle` = 빛이 오는 쪽(기본 -45 = 오른쪽 위). 전투 유닛 그림 밑 이름·HP 글자 뺌(상태 패널에만). 시험 전투 배경을 바꾸려면 `battles/test_battle.tres` background 를 이 씬으로 | `Scenes/backgrounds/shrine_garden.tscn`, `Scenes/backgrounds/parts/battle_mood.tscn`, `Scripts/backgrounds/battle_mood.gd` |
| 카드 연출도 무드를 받음 (2026-11-27, 코드 리뷰 반영) | 카드 연출(행위자 복사본)이 3층에 그려져 공격할 때만 캐릭터가 환하게 튀던 문제 → **사용자 결정 A**: `PerformanceLayer` 를 월드(0층) 안 유닛 위(z 2)로 옮겨 연출 중에도 어둠·석등·보조광·노말맵을 받음. 행위자는 진짜 그림의 light_mask 를 물려받음(`PerformanceQueue`). 대신 연출은 UI 밑에 그려지고 연출 씬 안 효과도 같이 어두워짐. 피격 이펙트는 새 `EffectLayer`(3층)에 띄워 밝게 유지, 피해 숫자도 3층 그대로. 그 밖에: 에디터 '연출 화면' 독 미리보기 SubViewport 를 own_world_3d 로(무드의 빛 번짐이 에디터에 새지 않게), 보조광 기본 방향 -45 로 통일 | `Scenes/ui/battle_screen/battle_screen.tscn`, `Scripts/ui/battle_screen.gd`, `Scripts/ui/performance_queue.gd`, `addons/performance_stage_view/stage_view.tscn` |
| 신사 정원을 노을 무드로 + 빛줄기 (2026-11-27) | 사용자 결정: 시험 이미지 mood_grid 오른쪽 아래(노을) 느낌. 어둠 (0.95,0.74,0.6), 하늘 보라→주황, 먼 산 공기원근 주황 0.35, 보조광 주황 0.5(오른쪽 위), 석등 세기 1, 비네트 0.45, 안개 주황. 새 부품 `Scenes/backgrounds/parts/light_rays.tscn`(오른쪽 위에서 비스듬히 내려오는 부드러운 빛줄기 4개, 더하기·빛 안 받음, 그라데이션 `light_beam.tres`). **주의: HDR 2D 가 꺼져 있어 색 값 1 이 넘는 modulate(빛줄기·헤일로 세게 하기)는 잘려서 효과 없음** — 세기는 빛줄기 vertex_colors 의 알파로 조절. 시험 이미지보다 빛 번짐·빛줄기가 약한 건 HDR 차이 | `Scenes/backgrounds/shrine_garden.tscn`, `Scenes/backgrounds/parts/light_rays.tscn` |
| HDR 2D 켬 (2026-11-27) | `rendering/viewport/hdr_2d=true` — 무드의 빛 번짐·빛줄기·헤일로가 시험처럼 세게 나오게. 다른 화면 비교: 타이틀·지도·상점 거의 같음, 사무소 왼쪽 반투명 패널이 약간 더 보라·밝아짐. 다음 단계(슬라이더 모으기·시간대 프리셋·캐릭터 그림자)는 `docs/superpowers/plans/2026-11-27-battle-mood-next-handoff.md` | `project.godot` |
| 무드 슬라이더 모으기 + 해·달 (2026-11-27, 무드 A) | 장면 분위기를 `BattleMood` 인스펙터 한 곳에서: **빛나는 물품** 밝기·헤일로 배율(색·기본 밝기·헤일로·범위는 물품마다 — 석등 부품 `lantern_light.tscn` 에 `MoodLight`, 다른 물품은 복제해 값만 바꿈), **빛줄기** 색·세기, **안개** 색·진하기·속도, **빛 번짐 문턱**. 배경 씬 안에서만 그룹(`mood_light`·`mood_sky_body`·`mood_rays`·`mood_fog`)으로 찾고 나중에 놓은 부품도 받음. 새 부품 **해 `sun.tscn`·달 `moon.tscn`**(`SkyBody`, 빛 안 받음): 2D 화면에서 끌어 옮기면 **빛줄기가 그 위치에서 뻗음** — 보이는 해·달 중 첫 번째, 없으면 똑바로 아래로. 빛줄기는 빔 노드 위치 = 빛이 닿는 곳(끌어 옮김), 폭은 `width_near`·`width_far`. 신사 정원: 석등·안개 값 그대로 옮김, 해는 오른쪽 위 (1650,120)·제일 뒤(하늘 바로 앞, 먼 산 뒤 — 먼 산 그림의 하늘은 투명) | `Scripts/backgrounds/battle_mood.gd`·`mood_light.gd`·`sky_body.gd`·`mood_rays.gd`, `Scenes/backgrounds/parts/`, 설계 `docs/superpowers/specs/2026-11-27-battle-mood-sliders-design.md` |
| 격자 칸 그림 (2026-11-27) | 전투 격자 칸을 어두운 채움 대신 `Art/ui/grid_cell.png`(128px 흰 테두리, 안 투명)로 그림. `GridCell.cell_texture` 를 칸 사각형 네 꼭짓점에 펴서 그리고 `fill_color` 는 그림 색(지금 흰색). 이동·대상·범위 표시 색은 그대로 위에 덧칠. 칸 틀은 `grid_cell.tscn` 하나라 모든 격자판에 같이 적용 | `Scripts/ui/grid_cell.gd`, `Scenes/ui/battle_screen/grid_cell.tscn`, `Art/ui/grid_cell.png` |
| 스머지(스미어) 효과 (2026-11-25) | 연출 중 Actor 가 빠르게 움직이거나 순간이동하면 지나온 쪽으로 **모션 블러 꼬리**가 잠깐 생김 (그림 새로 안 그림). 쓰는 법: 연출 씬의 Actor 아래에 `Scenes/performances/smear.tscn` 을 끌어다 놓기 — 키를 찍을 필요 없음. 꼬리 = 이동 거리 × `length_ratio`(0.5), 최대 `max_length` 400px, `decay_time` 0.12초 안에 사라짐, 60fps 한 프레임에 20px 미만 이동은 무시, 길이는 화면 px 기준(픽셀 그림 행위자도 같음), **60fps 기준**(이동을 1/60 초 단위로 모아 판단 — 144Hz 도 같은 꼬리, 30fps 같은 저프레임은 순간이동 꼬리도 줄어듦), 카메라 이동엔 반응 안 함, 좌우 반전 Actor 도 맞게 그림. 모양(셰이더 기본값, 사용자 선택): 그림 전체가 고르게(`min_length` 1)·평균 블러(`average`)·몸 위에 살짝(`front_amount` 0.2). 줄무늬로 하려면 `min_length` < 1, `average` 끔. 아틀라스 그림(홍연)도 그 칸만 읽음. Actor 에 다른 material 이 있으면 끔(경고). 연출 화면 탭에서도 보임(편집 중인 씬에선 안 돎). 지금 브람 돌주먹에만 붙음 | `Scripts/performances/smear_driver.gd`, `smear.gdshader`, `Scenes/performances/smear.tscn`, 설계 `docs/superpowers/specs/2026-11-25-smear-effect-design.md` |
| 덱 코스트 삭제 (2026-11-25) | 사용자 결정으로 카드의 덱 코스트를 없앰: 웹 카드 에디터(편집 칸·카드 배지·덱 "코스트 평균"·내보내기/가져오기), `CardData.cost`, 카드 화면의 "코스트 N", 카드 가져오기·내보내기. 예전 zip·예전 .tres 의 cost 는 무시(.tres 의 `cost = N` 줄은 다음 저장 때 빠짐) | `Scripts/cards/card_data.gd`, `Scripts/ui/card_view.gd`, `Scenes/ui/card_view/card_view.tscn`, `addons/card_importer/` |
| 카드 화면 | 웹 에디터와 같은 카드 모양, 마우스를 올리면 키워드 설명. 2026-11-17: "+N" 강화 배지를 없애고 **강화 버전 카드는 옅은 금색 바탕 + 금빛 광채**로 구분 (색은 `CardView` 인스펙터 "강화 버전 모양") | `ui/card_view/card_view.tscn` |
| 카드 갤러리 | 에디터에서 열기만 해도 카드가 보임. 인스펙터 Deck 으로 덱별 보기, 실행(F6) 시 탭 | `ui/card_gallery/card_gallery.tscn` |
| 테스트 도구 | GUT 9.7.1 (실행 방법은 CLAUDE.md) | `addons/gut`, `tests/` |
| 예시 데이터 | 유닛 홍연(덱 10장, 패시브 피의 갈망, 장비 시험용 검), 상태 피의 갈망(잃은 HP 1%당 공격 +0.5%, 임시 값), 장비 시험용 검(공격 +5) | `entities/units/hongyeon.tres`, `statuses/data/`, `statuses/equipment/` |
| 상태 데이터 | 출혈(드로우 페이즈 고정 피해 × 수치), 혈갑(차례 종료 방어도 × 수치), 핏방울(패시브, 적이 받은 출혈 피해만큼 쌓임) — 에디터 인스펙터로 제작 | `statuses/data/` |
| 소비 아이템 (시험판, 2026-11-17) | 파티 공용 가방 5칸(의뢰 동안 유지), 전투 중 TAB/가방 버튼으로 열어 **카드처럼 끌어서** 아군에게 사용(아군 차례의 카드 사용 페이즈만, 비용 없음), HP 회복·SP 회복(SP 는 최대 초과 가능, 다음 차례 시작에 최대로). 의뢰의 일반 전투 승리 시 40% 로 1개 드랍 → 결과 창에서 받기 / 넘어가기, 가방이 가득 차면 바꿀 칸 고르기. 보스·F6 시험 전투는 드랍 없음. 아이템은 웹 에디터에서 가져옴 (시험 아이템 회복약·기력약은 2026-11-17 삭제) | `Scripts/items/`, `items/consumables/`, `Scenes/ui/battle_screen/bag_panel.tscn`·`item_slot.tscn`, 규칙 `Battle.use_item`·`StageRun.roll_item_drop`. 설계 `docs/superpowers/specs/2026-11-17-consumable-items-design.md` |
| 전투 화면 (시험판) | 홍연·브람 (2026-11-23 시험용 홍연 → 진짜 홍연, 보스 전투도 같음) vs 시험용 적 A·B 한 판을 직접 플레이. 원거리·근접 카드는 휜 화살표로 대상 지정, 자신 카드는 두 번 클릭/끌어 올리기, 빈 칸 클릭으로 이동, 적 차례 0.7초 간격 자동, 떠오르는 숫자·전투 기록, 승리/패배 → 다시 하기. 손패에 계산된 수치 표시 | `ui/battle_screen/battle_screen.tscn` 열고 F6. 데이터 `battles/test_battle.tres` |
| 전투 데이터 | 격자 크기 + 아군/적 배치 리소스 (`BattleData`), 진행 담당 `BattleSession` (의뢰 파티를 밖에서 넣을 수 있음) | `Scripts/battle/battle_data.gd`, `battle_session.gd` |
| 타이틀·메인 메뉴·사무소 (2026-11-21) | 게임 메인 씬. 타이틀(아무 키·클릭) → 메인 메뉴(↑↓/W·S, 엔터·스페이스·E) → 새 게임 → 사무소(왼쪽 레일 7개, 패널은 빈 틀) → 의뢰 게시판 "시험 의뢰 출발" → 스테이지 지도. 의뢰가 끝나면(성공·실패) 사무소로, 지도·전투 화면의 "← 사무소로" 는 확인 없이 도주. 공용 테마(연보라) | `Scenes/ui/title_screen/`, `Scenes/ui/office_screen/`, `Scenes/ui/void_theme.tres` (F5). 아래 "UI 뼈대 작업 기록" |
| 의뢰 게시판 (2026-11-24) | 사무소 01 의뢰 게시판 패널을 Figma 01-A 대로: 필터 칩(전체 N / 본 이야기 / 반복 의뢰), 의뢰 카드 목록(긴급·반복·본편 칩, 번호, 의뢰인, 보상 글, 난이도 ◆, 잠긴 카드), 오른쪽 자세히(의뢰인 초상·이름, 장 줄, 제목, 인용, 권장 등급·지역·적 정보, 목표, 보상 칸, 긴급 도장). 클릭·↑↓/W·S 로 고르기, "의뢰 수락"(Enter·Space·E) → `StageRun.start_request` → 스테이지 지도, "지도에서 보기" → 공허 지도 패널. 의뢰는 `requests/*.tres`(`RequestData`) — 예시 4개(Figma 그대로). 어떤 의뢰든 지금은 같은 1층 지도, 고른 의뢰는 `StageRun.current_request`. 자금·명성·등급·목표 진행·보상 아이템은 글만. 임시 버튼 "시험 의뢰 출발" 삭제 | `Scripts/requests/request_data.gd`, `Scripts/ui/request_card.gd`·`requests_board.gd`, `Scenes/ui/office_screen/request_card.tscn`·`requests_board.tscn`, `Art/ui/requests/`, 설계 `docs/superpowers/specs/2026-11-24-request-board-design.md` |
| 슬더스식 스테이지 지도 (2026-12-03, `feat/sts-map`) | 의뢰 지도를 슬더스식 생성으로 바꿈: 위 → 아래, 5열 × 8층, 길 5번. 1층 전투·5층 상점(여기에만)·8층 휴식, 나머지는 전투·이벤트·엘리트·휴식을 비율대로. 세로 스크롤(현재 위치 자동·휠·끌기), A/D·←/→ 로 고르기(`map_left`/`map_right`). 휴식은 "다음"만, 엘리트는 일반 전투와 같은 데이터·보상 (내용은 나중에 정함) | `Scripts/stage/stage_generator.gd`, `Scripts/ui/stage_map.gd`, `Scenes/ui/stage_map/stage_map.tscn`, 설계 `docs/superpowers/specs/2026-12-03-sts-map-design.md` |
| 의뢰 진행 (시험판, 2026-11-10) | 의뢰마다 랜덤 지도(생성 규칙·조작은 2026-12-03 슬더스식으로 바뀜), 연결선, 클릭으로 다음 노드 고르기, 스페이스·엔터로 실행. 전투 승리 → 지도, 패배 → 시작 화면, 보스 승리 → 의뢰 성공. 의뢰 안에서 HP 유지, HP 0 파티원 제외. 이벤트는 자리만(상점은 2026-11-17 상점 화면), 보스는 시험 전투 | `Scenes/ui/stage_map/`, `Scenes/ui/room_screen/`, `Scripts/stage/` (StageRun 자동 로드·StageProgress), 테스트 `tests/stage/`, `tests/ui/` |
| 브람 (2026-11-09) | 유닛 브람 웰번(덱 10장), 카드 10장·강화 10장 효과, 상태 도발·대신 맞기. 새 규칙: 쉴드 전부 소모(`BlockCost`), 현재 쉴드 비례(`CurrentBlockValue`), 쉴드 제거(`RemoveBlockEffect`), 끌어오기(`PullEffect`), 도발(`StatusData.taunts`), 대신 맞기(`StatusData.guarded_by_applier`). 시험 전투(`battles/test_battle.tres`)에 배치됨. 전투 그림은 아래 "전투 스프라이트"(2026-11-13) | `entities/units/bram_welburn.tres`, `cards/data/브람/`, `statuses/data/` |
| 전투 격자판 (2026-11-10) | 편마다 5×5 칸 판(`battle_board.tscn`)을 배경 씬에 아군용·적용으로 하나씩 넣고 칸 위치·크기·모양을 에디터에서 꾸민다. 전투가 시작되면 맞닿는 쪽 열·가운데 행부터 전투 크기만큼만 켜고 나머지는 숨김. 판이 없는 배경은 기존 정사각형 격자. 2026-11-11: 칸을 원근 사각형으로. 보드 네 모서리(`corners`)를 바닥에 맞추면 25칸이 자동으로 나뉘고, 필요한 칸만 꼭짓점(`custom_corners`)을 직접 조정. 색·표시·클릭 판정이 칸 모양을 따름. 에디터 2D 화면에서 핸들로 드래그 | `Scenes/ui/battle_screen/battle_board.tscn`, `Scripts/ui/battle_board.gd`, `Scripts/ui/grid_cell.gd`, `Scripts/ui/board_shape.gd`, `addons/board_shape_editor/`, 설계 `docs/superpowers/specs/2026-11-11-board-cell-shape-design.md` |
| 전투 격자판 늘리기·넓은 배경 (2026-11-25) | 격자판 인스펙터 **판 늘리기**: `row_stretch`(세로)·`col_stretch`(가로) 칸을 끌면 판이 가운데 기준으로 바로 늘었다 줄었다 함 — 화면을 늘리는 게 아니라 원근 평면에서 판이 덮는 바닥을 넓혀서 원근·가운데 점 유지, Ctrl+Z 됨, 아군·적 같은 값이면 대칭 유지 (`BoardShape.stretch`). 뒤 줄 캐릭터가 앞 줄에 가리던 문제(줄 간격 약 60px vs 홍연 256px)로 산중 신사 판을 세로 1.5배. 캐릭터 크기는 그대로(사용자 결정: 작아지면 안 됨), 원근 크기·연출 줌은 나중에. 배경을 넓은 판(같은 픽셀 크기, 더 멀리서 본 구도)으로 교체: `Art/backgrounds/` 5장 같은 이름으로 교체 + `mountain_shrine_terrace.png`(전투 배경)·`amethyst_mine_forge.png` 새로. 같은 날 폴더 나눔: 전투 배경 `Art/backgrounds/battle/` 7장(`golden_vortex_void` → `void_mirror_expanse`, `misty_castle_garden` → `lilac_castle_courtyard`), 화면 배경 `Art/backgrounds/screens/` 4장(`title`·`title_void`·`office`·`office_void`) | `Scripts/ui/battle_board.gd`, `Scripts/ui/board_shape.gd`, `Scenes/backgrounds/mountain_shrine.tscn`, `Art/backgrounds/` |
| 전투 스프라이트 (2026-11-13) | 유닛마다 `UnitData.battle_frames`(SpriteFrames)를 두고 유닛 박스의 `Sprite`(AnimatedSprite2D)가 `idle` 을 반복. 카드를 쓰면 `CardData.animation` 이름의 동작을 한 번 재생하고 idle 로 돌아옴(강화본은 칸이 비면 원래 카드 이름). 지금은 브람만, 동작마다 그림 1장(placeholder): punch·uppercut·guard·victory_pose. 묶음이 없는 유닛은 색 박스 그대로 | `entities/units/bram_frames.tres`, `Art/characters/bram_welburn/bram_*.png`, `Scripts/ui/unit_token.gd` |
| 카드 연출 (2026-11-14) | 카드마다 연출 씬(`CardData.performance`, 루트 `CardPerformance`)의 AnimationPlayer `perform` 타임라인으로 이동·동작·이펙트를 정하고, Call Method 키 `move(x, y, 시간)`(대상 칸 기준)·`hit()`(맞는 반응, 여러 번)·`show_results()`(결과 한 번에)·`zoom(세기, 시간)` 을 찍는다. 연출 끝나면 자동 복귀. 계산은 즉시, 화면은 `PerformanceRecorder`→`PerformanceQueue` 로 단계별 재생하고 연출 중엔 입력·적 행동·결과 창 대기. hit 반응: 캐릭터 그림·화면·캐릭터 UI 랜덤 흔들림, 피격 이펙트, 효과음(음높이 무작위), 히트스톱, 번쩍임, 넉백. 결과: 숫자는 부호 없이 색으로 구분(피해 빨강·회복 초록·방어도 파랑)하고 매번 조금씩 다른 방향으로 떠오름, 피해 클수록·치명타면 큰 숫자, 처치·치명 때 추가 흔들림. 공통값은 BattleScreen, 카드별 변경은 연출 씬 루트. 시험: 브람 돌주먹. HP 바 잔상은 HP 바가 생긴 뒤 | `Scripts/performances/`, `Scripts/ui/performance_queue.gd`, `Scripts/ui/shaker.gd`, `Scenes/performances/bram_welburn/bram_stone_fist.tscn`, 설계 `docs/superpowers/specs/2026-11-14-card-performance-design.md` |
| 연출 타임라인 (2026-11-19) | 연출 씬을 **에디터 ▶ 로 그대로 미리 보며** 유니티 Timeline 처럼 짠다. 씬은 **게임 화면 크기**로 짠다(좌표 1 = 화면 1px, Actor·대상 미리보기 그림에 유닛 그림 배율 0.2 를 직접 넣음 → Camera 사각형 = 실제 전투 화면 범위). 규약 노드: `Home`(행위자 자리)·`Target`(대상 자리, 자식 미리보기 그림은 실행 때 숨김)·`Actor`·`Camera`(Camera2D, enabled 끔)·`AnimationPlayer`(`perform`). 동작 전환은 속성 트랙 `Actor:animation`, 이동·카메라는 Bezier 트랙(`Actor:position`, `Camera:position`·`zoom`·회전), 효과음은 Audio Playback 트랙, 이펙트는 속성 트랙. `move()` 키는 없앰 — 전투 화면 반응(`hit`·`show_results`·`zoom`)만 Call Method 키. 실행 땐 Home→행위자 그림, Target→대상 그림 자리로 맞추고(`PerformanceSpace`, Home→Target 직선에서 벗어난 높이는 그대로). 2026-11-21 **가까운 쪽 기준**: Target 쪽 1/3 에 찍은 위치는 실제 대상에서 같은 픽셀(대상 앞 50px → 어느 칸이든 대상 앞 50px), Home 쪽 1/3 은 실제 행위자에서 같은 픽셀, 가운데 1/3 만 섞어 이음. 브람 돌주먹은 이동을 **순간이동**(`Actor:position` 값 트랙 Discrete: 0초 Home → 0.15초 대상 앞 50px → 0.6초 Home)으로, 끝나면 `return_time` 동안 Home 으로 복귀. 카메라는 전투 화면의 월드 묶음(`%World` 배경·격자, `%WorldFront` 연출·숫자)만 움직이고 UI 는 고정, 끝나면 원위치. **연출 미리보기**: `Scenes/performances/performance_preview.tscn` 에서 F6 → 카드·대상 고르고(행위자는 카드 주인으로 자동, 2026-11-21) ▶ 재생·반복·속도(0.25~1×), 피격 반응·숫자·카메라까지 실제 전투와 같음 (인스펙터 `card` 로 기본 카드). 에디터 ▶ 에서는 hit·결과·줌 펀치 반응은 안 보임 → 미리보기 씬에서 | `Scripts/performances/` (`card_performance.gd`, `performance_space.gd`, `camera_math.gd`, `performance_preview.gd`), `Scripts/ui/performance_queue.gd`, `Scripts/ui/battle_screen.gd`, `Scenes/performances/`, 설계 `docs/superpowers/specs/2026-11-19-performance-timeline-design.md` |
| 연출 화면 창 (2026-11-19) | 에디터 플러그인 `addons/performance_stage_view` (프로젝트 설정에서 켜짐). 연출 씬(루트 `CardPerformance`)을 열면 하단 **"연출 화면"** 탭에 시험 전투의 배경·격자판·아군·**적 하나**가 깔리고, 애니메이션 패널 막대를 끌거나 ▶ 하면 **그 프레임을 실제 전투 화면처럼**(실제 칸 거리로 늘린 위치·카메라 구도) 보여 줌. 위 줄에서 행위자 고르기(기본 = 이 연출 카드의 주인). 2026-11-21: 위 줄 **배경** 목록(`Scenes/backgrounds/` 의 씬, 고른 배경은 에디터를 다시 켜도 기억 — 칸 크기·자리는 계속 시험 전투)과, 유닛은 **행위자 하나 + 적 하나**, 격자 칸도 **그 둘이 선 칸 하나씩**만 보이게. 행위자 목록은 없앰(연출 카드 주인으로 자동). **적 목록**(`entities/units/` 아래 유닛 전부, 기본 = 시험 전투 첫 적, 기억함. **내 칸·적 칸** 목록으로 서는 칸을 고름(기본 = 시험 전투 자리, 기억함). 아군 캐릭터 — `battles/` 전투들의 적으로 나온 적 없는 유닛 — 를 고르면 좌우 반전). 유닛은 그림만, 그림 묶음 없는 유닛만 편 색 박스로 (설계 `docs/superpowers/specs/2026-11-21-stage-view-background-pick-design.md`). 배치·카메라 식은 게임과 공용(`PerformanceSpace.root_scale/root_position/map_point`, `CameraMath.world_xform`). 피격 반응·숫자·UI 는 없음 → F6 미리보기. 주의: 막대를 옮긴 채 씬을 저장하면 그 상태가 씬에 남음(게임은 0초 키로 시작하므로 영향 없음) | `addons/performance_stage_view/`, 설계 `docs/superpowers/specs/2026-11-19-performance-stage-view-design.md` |
| 피격 반응 미리보기·슬로우모션 (2026-11-21) | 게임: hit 키 때 대상 그림 묶음에 **`hit` 애니메이션**이 있으면 한 번 재생 → idle (지금은 어느 유닛에도 없음, 반복 없이 넣으면 됨). **히트스톱은 정지 대신 슬로우모션**: `hitstop_speed`(기본 0.2배속) × `hitstop_time`(기본 0.15초), 카드별 값은 연출 씬 루트 — **피격 반응 값 전부 카드별로 바꿀 수 있음**(수치 -1·색 알파 0 = 공통값). 결과 강조도 슬로우모션: 쓰러뜨림 = 흔들림·슬로우 시간 × `kill_boost`(1.8), 치명타 = 흔들림 × `crit_shake_boost`(1.3)·슬로우 시간 × `crit_hitstop_boost`(1.3), 기준값은 카드별 값 우선. 연출 화면 탭: 막대 끌기·▶ 모두 적의 번쩍임·넉백·흔들림·hit 애니메이션, ▶ 재생 중 hit 키를 지나면 효과음·화면 흔들림·슬로우모션, 위 줄 **치명타** 체크를 켜면 ▶ 중 결과 키 때 치명타 강조(화면 흔들림·슬로우모션)도(연출 씬 AnimationPlayer 배속을 잠깐 바꿈 — 저장 직전·창 숨김 때 되돌림). 피격 이펙트는 연출 씬 안에 노드+트랙으로 직접 짬(Target 기준 자리) | `Scripts/ui/battle_screen.gd`(`_hitstop`), `Scripts/ui/unit_token.gd`(`play_hit`), `Scripts/performances/card_performance.gd`(`set_speed`, `hitstop_speed`), `addons/performance_stage_view/`, 설계 `docs/superpowers/specs/2026-11-21-hit-reaction-preview-design.md` |
| 손패 떠오르기 (2026-11-15) | 손패 카드는 평소 `hand_sink`(150px)만큼 화면 아래로 내려가 있고, 마우스를 올린 카드만 부드럽게 떠오름(`hand_rise_speed`). 카드는 끌어서 대상 위(자신·근접 카드는 위로 끌어 올리면 어디서 놓든, 근접은 자동 대상 — 2026-11-17)에서 놓아야 쓰이고, 그 밖에 놓거나 그냥 클릭했다 떼면 손패로 돌아감. 카드가 움직여도 깜빡이지 않게 카드 가로 범위 기둥 전체로 마우스를 봄 | `Scripts/ui/battle_screen.gd` |
| 상점·공허 조각 (시험판, 2026-11-17) | 의뢰 안 재화 **공허 조각**: 의뢰 전투 승리마다 `BattleData.shard_reward`(일반 20, 보스 50 — 보스는 새 `battles/boss_battle.tres`), 결과 창에 "공허 조각 +N", 의뢰가 끝나면 0. 상점 노드 → **상점 화면**: 파티(살아 있는 파티원) 캐릭터 카드 5장·소비 아이템 3개를 겹치지 않게 진열해 구매(카드 50, 아이템 30), **카드 제거**(75)·**카드 강화**(60, 원래 카드의 강화 중 최대 3개에서 고름, 강화한 카드는 다른 강화로 바꾸기). 가격 고정, 값은 `shop/shop_data.tres`. 덱 변경은 **의뢰 덱**(`BattleUnit.run_deck`)에만, 유닛 원본 덱은 그대로. 나가면 노드 클리어. 가방 아이템은 끌어서 **버리기** 칸에 놓으면 버림(상점·전투) | `Scripts/shop/`, `Scripts/cards/card_pool.gd`, `Scripts/stage/wallet.gd`, `Scripts/ui/shop_screen.gd`, `Scenes/ui/shop_screen/`, 설계 `docs/superpowers/specs/2026-11-17-shop-design.md` |
| 전투 보상 목록 (2026-11-19) | 의뢰 전투 승리 → 결과 창에 보상 줄(공허 조각 / 아이템 / 카드 추가)을 **클릭해서 챙김**(슬더스식). 조각 자동 지급·받기 버튼 없앰. 아이템은 가방이 가득 차면 바꿀 칸 고르기·취소. **카드 보상 새로 추가**: 살아 있는 파티원 카드 중 3장 → 1장 골라 주인의 의뢰 덱으로(넘어가기 가능). 보스는 조각만. "계속"은 언제든, 안 챙긴 보상은 사라짐. 카드 후보 뽑기는 상점과 같은 함수(`CardPool.pick_party_cards`) | `Scripts/stage/battle_reward.gd`, `Scripts/ui/battle_screen.gd`, 씬 `ResultOverlay/Box/RewardList`·`ResultOverlay/CardPick`, 설계 `docs/superpowers/specs/2026-11-19-battle-rewards-design.md` |
| 그림 추가 (코드에서 아직 안 씀) | 캐릭터 10명 일러스트·픽셀 아트(`mo_liang` 은 일러스트만), 배경 5장, 공허 지도 | `Art/characters/`, `Art/backgrounds/`, `Art/ui/void_map.png` |
| 전투 캐릭터 크기 줄임 (2026-11-28) | 사용자 결정: `unit_token.tscn` 의 Sprite 기본 배율 0.2 → 0.14 (0.1 은 너무 작고, 0.18(홍연 = 석등 높이)과의 중간). 유닛별 `battle_scale` 은 그대로, 상태 이펙트도 그림의 자식이라 같이 줄어듦. 신사 정원 격자판 위쪽 모서리 높이 맞춤·적 격자판 좌우 대칭 | `Scenes/ui/battle_screen/unit_token.tscn`, `Scenes/backgrounds/shrine_garden.tscn` |
| 바닥 그림자 (2026-11-28) | 유닛마다 자기 그림을 검게 눌러 바닥에 눕힌 그림자 — 지금 동작·칸을 그대로 따라감, **해·달 위치에서 방향 자동**(해 → 발밑 쪽, 해가 없으면 발밑에 짧게). 부품 `ground_shadow.tscn`(GroundShadow, 그림의 자식, 빛 안 받음). BattleMood "그림자" 슬라이더: 색·길이·끝 흐림·바닥 기울기(세로 곱, 0.1~2)·해 없을 때 길이. 신사 정원 값: 색 (0.08,0.03,0.06,0.6), 길이 1.0, 흐림 0.5, 기울기 1.5. 카드 연출 Actor 에도 연출 큐가 붙임. 보이는 해·달은 BattleMood 가 기억해 두고 해·달이 옮겨지거나·숨겨지거나·빠지거나·순서가 바뀌거나·새로 들어올 때만 다시 찾음 (그림자는 매 프레임 위치만 읽음). 나중: 석등·도리이는 따로 그린 그림에 같은 부품, 연출 "공중 높이" 키 (설계 `2026-11-28-ground-shadow-design.md`) | `Scripts/backgrounds/ground_shadow.gd`, `Scenes/backgrounds/parts/ground_shadow.tscn`, `Scripts/backgrounds/battle_mood.gd`, `Scripts/ui/performance_queue.gd` |
| 하루 순환 (2026-11-28) | 전투 중 실제 초 단위로 시각이 흐르고(순수 그래픽), 시간대 프리셋 낮(12)·노을(18)·저녁(20)·밤(0) 값을 섞어 무드에 넣음. 해(6~18시)·달(18~6시)은 화면 위 가장자리를 왼쪽 밖 → 오른쪽 밖으로 지나가며 원반 1/3 만 보임, 그림자·빛줄기가 따라감. BattleMood "시간대": `presets`(배경별로 복제해 바꿔 끼움 — 신사 정원은 `moods/time_of_day/shrine_garden/dusk.tres`)·`time_of_day`(에디터 미리보기)·`time_flows`·`day_length_sec`(기본 240초, 인스펙터에서). 의뢰 전투는 시작 시각 무작위(전역 randf, 전투 시드와 무관), F6 은 배경에 정한 시각(신사 정원 17.5). **에디터에서 `time_of_day` 를 끌어 미리 본 뒤에는 17.5 로 되돌리고 저장** (12-02 에 23.54 로 저장돼 테스트 3개가 실패했던 것을 12-03 에 되돌림). 보스 전투도 신사 정원 배경(산 신사 안 씀). 주의: MCP 로 프리셋 배열을 넣으면 에디터 크래시 → 인스펙터로 (설계 `2026-11-28-day-cycle-design.md`) | `Scripts/backgrounds/time_of_day_preset.gd`, `Scripts/backgrounds/battle_mood.gd`, `moods/time_of_day/`, `Scripts/ui/battle_screen.gd` |
| 해·달 반원 궤도 + 먼 빛줄기 (2026-12-01) | 사용자 요청: 해·달이 직선이 아니라 **반원(화면 너비로 늘인 타원)** 으로 — 지평선 높이(`BattleMood.sky_horizon_y`, 기본 700, 배경 그림 뒤라 산 뒤로 뜨고 짐) 화면 밖에서 떠서 한가운데(12시·0시)에 위 가장자리(원반 1/3 보임), 끝에서는 천천히 오르내림. **빛줄기는 해·달과 분리**: 해·달에서 나오지 않고 모든 빔이 나란히 화면 위 바깥(y -100)에서 들어와 닿는 곳까지 — 해·달은 실제로는 아주 높이 있다고 보고 **거의 똑바로 위에서** 내려옴 — 해·달이 옆으로 간 만큼만 살짝 기울고(화면 너비 반에서 최대 `MoodRays.max_tilt_deg` 12도, 높이는 안 씀), 해·달이 없으면 똑바로 아래. **은은하게, 레퍼런스 영상(용사주식회사 10:02~) 참고**: 공중의 빛 기둥은 거의 안 보이고 땅 가까이가 밝게 — 빔 위쪽 = `beam_alpha`×0.15, 길이 80% 지점에서 가장 밝고(`beam_alpha` 0.3), 닿는 곳에서 0. 빔 폭 넓게(위 200·아래 420). **닿는 곳이 조금씩 바뀜**: 해·달이 옆으로 가면 높은 틈새(`pivot_height` 700px)를 지나는 빛처럼 반대쪽으로 밀리고, 게임 중엔 빔마다 따로 좌우로 흔들림(`sway_px` 40, `sway_period` 11초부터 빔마다 길게, 에디터에선 안 흔들림) | `Scripts/backgrounds/battle_mood.gd`, `Scripts/backgrounds/mood_rays.gd` |
| 버프 상태 (2026-12-02) | 노션 버프 상태 DB 구현 (탈진·혈안 제외): 광폭·낮잠·예리함·불굴·면역·재생·반격·집중·쇠약·방해·은신·보호·취약·치유 감소·균열·가속·둔화·속박·약화·봉인 3종 `.tres`, 출혈 반감, 피의 갈망 → 광폭. 지속 시간 = 주인 차례 수, 줄어드는 페이즈는 상태마다 트리거. 받는/주는 피해·회복·방어도 배율, 흡혈, 불굴, 면역, 은신, 봉인, 방해(아군만)는 `StatusData` 칸, 진짜 스탯은 `StatModifier`(+`ModKind.SET`). 상태를 거는 카드는 아직 없음. 혈갑·혈안은 홍연 재설계 때 (설계 `2026-12-02-buff-statuses-design.md`) | `Scripts/statuses/status_data.gd`, `Scripts/battle/battle.gd`, `Scripts/cards/effects/hp_threshold_status_effect.gd`, `statuses/data/` |
| 상태 아이콘 (2026-12-02) | 전투 상태 패널의 상태 글자 줄 → 아이콘 칸(32×32, HFlowContainer). 그림은 `StatusData.icon`(비면 분류 색 네모 버프 파랑·디버프 빨강·패시브 회색 + 이름 첫 글자), 오른쪽 아래 수치(수치 안 쓰는 상태는 없음), 마우스 올리면 Godot 툴팁에 설명 상자(카드 키워드 툴팁 모양) — 올린 순간 만들어서 `StatusInstance.notes`(추가 설명 줄, 혈안의 고른 본능 등)도 바로 보임. 아이콘 그림은 아직 없음 (설계 `2026-12-02-status-icons-design.md`) | `Scripts/ui/status_icon.gd`, `Scenes/ui/battle_screen/status_icon.tscn`, `status_tooltip.tscn`, `Scripts/ui/unit_status_row.gd` |
| 화면 설정 (2026-11-28) | 타이틀 "설정"·사무소 설정 버튼·전투 ESC(취소할 게 없을 때만, 떠 있는 동안 전투 일시정지) → 설정 창. **화면 모드**(창 / 전체화면 = 테두리 없는 전체화면)와 **창 크기**(16:9 — 1280×720·1366×768·1440×810·1536×864·1600×900·1920×1080 중 모니터 해상도에 들어가는 것, 사용자 결정: 16:9 만, 1920×1080 까지, 1080p 모니터에서도 1920×1080 창 — 제목 표시줄이 보이게 맨 위에 붙임)를 고르면 바로 적용·저장(`user://settings.cfg`). 파일이 없으면 프로젝트 설정 그대로, 저장 크기가 모니터보다 크면 들어가는 가장 큰 크기로. 전체화면에선 창 크기 비활성. 에디터에 끼워진 게임·헤드리스에선 창을 안 건드림. 배치 기준 1920×1080·`canvas_items`+`expand` 는 그대로 | `Scripts/settings/`(`DisplaySettings`, autoload `GameSettings`), `Scenes/ui/settings_panel/`, `Scripts/ui/settings_panel.gd` |
| 타이틀·사무소·의뢰 게시판 v7 양피지 UI (2026-12-02, `feat/ui-v7`) | Figma v7 '양피지 핀보드'를 사무소·의뢰 게시판에 적용 (전투는 그대로). SVG 29개를 같은 이름·크기로 교체 + 새 `Art/ui/requests/dossier_paper.svg`(게시판 자세히 칸의 종이 바탕, `Detail/DossierPaper` 맨 앞), 글꼴 고운바탕·개구·Special Elite, 색 상수 `UiPaletteV7`(잉크 231A12·세피아 5E4326·양피지 DCC89A·바랜 양피지 A8916A·밀랍 7E2A1E·청록 2F5C55·놋쇠 B08A4A). 사무소 전용 테마 `Scenes/ui/office_theme.tres`(OfficeScreen 에 붙임): 기본 글꼴 고운바탕, Label 잉크, TitleKo·PanelTitle·PrimaryButton 고운바탕 볼드, MonoLabel·StatusText·TitleEn·PanelTitleEn·MonoNumber 세피아, PrimaryButton 글자 양피지, GhostButton 세피아 테두리, PanelContainer 양피지 판(설정 창). 어두운 나무 레일 글자·줄·자금판은 양피지색, 연보라 줄·글자는 밀랍·세피아로 다시 칠함. **타이틀·메인 메뉴도 같은 날 v7 로**: TitleScreen 에 같은 테마를 붙이고 Logo/Menu 형식을 고운바탕 볼드·양피지(영문 놋쇠)로, 타이틀 SVG 10개(어둠 그라데이션·로고 뒤판·마름모·화살표·저장 카드판) 색을 v7 로, 선택 띠는 레일의 양피지 띠(커피 얼룩만 뺌), `main_menu_item.gd` 는 `UiPaletteV7`(선택 = 밀랍 번호·잉크 이름). 예전 `UiPalette` 는 쓰는 곳 없이 남겨 둠 | `Scenes/ui/office_theme.tres`, `Scenes/ui/office_screen/`, `Scenes/ui/title_screen/`, `Art/ui/title/`·`Art/ui/main_menu/`, `Scripts/ui/ui_palette_v7.gd`, `Art/ui/office/`·`Art/ui/requests/`, `Art/fonts/gowun_batang·gaegu·special_elite/` |
| 의뢰 수락 → 공허 지도 진입, 메일함식 게시판, 늘어나는 사무소 화면 (2026-12-03, `feat/request-accept`) | 사용자 결정: "의뢰 수락"은 **수락 표시만**(`StageRun.accepted_codes`, 다시 누르면 "수락 취소"), 의뢰 시작은 **공허 지도**(레일 02, 새 `void_map.tscn`)에서 수락한 의뢰 핀을 골라 "공허로 진입". 성공한 의뢰는 수락에서 빠지고 실패·도주는 남음. 게시판: 종류 탭 크게 4개(전체/본편/사이드/반복, `RequestData.Kind.SIDE` 추가), 수락 보기(모두/수락함/미수락), 정렬 버튼(기본/난이도/번호/제목, 누를 때마다 다음). 어느 정렬이든 수락한 의뢰가 맨 앞에 청록 띠 + "✓ 수락함". 카드 목록 스크롤. 사무소: 레일이 화면 높이를 채우고(하루 마치기는 아래 고정) 메뉴는 스크롤, 패널은 화면 가운데 기준, 자금 HUD 는 오른쪽 위 기준 — 1920×1080 보다 큰 비율에서도 잘리지 않음. 핀 자리 `RequestData.map_position`(0~1, 기본 가운데 — 겹치면 아래로 내림). 지도 그림은 자리만(종이) | `Scripts/requests/request_data.gd`, `Scripts/stage/stage_run.gd`, `Scripts/ui/requests_board.gd`·`request_card.gd`·`void_map.gd`·`office_screen.gd`, `Scenes/ui/office_screen/`, 테스트 `tests/ui/test_void_map.gd` 등 |
| 스테이지 지도 v7 양피지 (2026-12-03, `feat/stage-map-v7`) | 슬더스식 지도에 v7 적용: 사무소 테마, 어둡게 깐 사무소 그림 위에 지도 종이(`%MapSheet`, 스크롤과 같이 움직이는 NinePatch `dossier_paper.svg`), 노드 = 잉크 테두리 둥근 밀랍 도장(`%Body` Panel 의 StyleBoxFlat 을 복제해 종류 색 — 전투 밀랍·엘리트 녹주황·이벤트 청록·상점 놋쇠·휴식 올리브·보스 검붉은 자주·시작 세피아), 커서 = 밀랍 빨강 동그라미, 선 = 옅은 세피아 잉크(갈 수 있는 길 밀랍, 지나온 길 진한 잉크), "← 사무소로" 양피지 글자 | `Scenes/ui/stage_map/`, `Scripts/ui/stage_map.gd`·`stage_node_view.gd` |
| 광역 범위 = 화면 기준 (2026-12-04) | 사용자 결정: 카드·소비 아이템 `area` 오프셋은 **전투 화면에 보이는 대로**(+x = 화면 오른쪽). 웹 에디터 5×5 를 보이는 대로 그리면 됨. 적 격자는 화면에서 좌우가 뒤집혀 있어 `Battle.area_targets` 가 적 편에서만 x 를 뒤집음 (적 대상 "뒤 1칸" = `(1, 0)`). 좌우 대칭이 아닌 기존 범위(향로 휘두르기 `(2, ±1·0)`)는 적에게 쓰면 방향이 반대가 됨 | `Scripts/battle/battle.gd`, `tests/battle/test_battle_grid.gd` |
| 홍연 카드 1단계 (2026-12-04, `feat/hongyeon-cards-1`) | 웹에서 새로 만든 홍연 덱 적용. 시작 덱 타격 2·방어 2·할퀴기, 패시브 피의 갈망·낮잠. 할퀴기·덧난 상처·흡혈·사혈·광란·광기의 문턱과 강화 17종 동작 (눈뜨는 피·본능의 발톱·하품·덮치기·핏빛 표식 계열은 효과 없음 — 2단계 혈안, 3단계 본능, 4단계 새 전투 규칙). 새 부품: 최종 피해 추가, 준 피해 기록, 카드 피해 고정 보너스 상태 칸, 대상의 상태 수치 값(`Who.TARGET`), 기록 값, 잃은 HP 단계 값, 수치 2배, SP 얻기, 조건부 묶음, HP 소모 비용, 개전(덱 맨 위). 새 상태 문턱 3종·수혈·들끓는 피 | `Scripts/cards/`(effects·costs·values·keyword_rules), `Scripts/battle/battle.gd`·`battle_deck.gd`, `cards/data/홍연/`, `statuses/data/`, `entities/units/hongyeon.tres`, 테스트 `tests/data/test_hongyeon_cards.gd` |
| 홍연 2단계 혈안 (2026-12-05, `feat/hongyeon-cards-1`) | 혈안 패시브: 수치 = 본능 코인(카드 HP 피해·받은 HP 피해·내 출혈 HP 피해마다 +1, 광폭 +1, 레벨 4 면 멈춤), 내 DRAW_PHASE 에 3→4→5→6 코인으로 레벨업, 레벨 효과 미몽·반개·개안·충혈·혈안(숨은 상태, 쌓임). 툴팁에 다섯 단계 줄 + 지금 단계 금색. 새 부품: 피해 이벤트 `hp_damage`, 트리거 HP 피해만·카드만, `LevelUpEffect`/`LevelStep`, `LoseHpEffect`, 대상 상태별 주는 피해 %, `LevelBelowCondition`, `HasStatusCondition.of`, `StatusData.hidden`. 패시브는 수치 0 이어도 보임. 본능 카드 고르기는 3단계 | `Scripts/cards/effects/`·`conditions/`, `Scripts/battle/battle.gd`, `Scripts/ui/status_icon.gd`·`unit_status_row.gd`, `Scenes/ui/battle_screen/status_tooltip.tscn`, `statuses/data/blood_eye.tres` 외 5개, 테스트 `tests/data/test_blood_eye.gd`·`tests/cards/test_level_up_effect.gd` |
| 홍연 3단계 본능 (2026-12-05, `feat/hongyeon-cards-1`) | 혈안 레벨업마다 본능 3장 중 1장 고르기 (회색 반투명 판 + 본능 카드, 고를 때까지 입력 막힘). 후보 1장은 가장 많이 쓴 빌드(`CardData.build`, Godot 칸)에서. 본능 10종 (무리의 본능은 4단계), 본능의 발톱 (레벨+1)회·하품 계열 미몽 드로우·피의 막·잠꼬대·눈뜨는 피(무료 레벨업). 새 부품: `InstinctData`, `RepeatEffect`, `StatusLevelValue`, `EnemyStacksSumValue`, `RemoveStatusEffect`, `DEATH_PREVENTED`, 처치자 있는 `UNIT_DIED`, 트리거 분류 필터, 최대 수치·수치당 주는 피해·조건 상태 칸 | `Scripts/instincts/`, `Scripts/battle/battle.gd`·`battle_session.gd`, `Scripts/ui/instinct_card.gd`, `Scenes/ui/battle_screen/instinct_card.tscn`·`battle_screen.tscn`, `instincts/hongyeon/`, `statuses/data/instinct_*.tres`, 테스트 `tests/battle/test_instinct_pick.gd`·`tests/data/test_hongyeon_instincts.gd`·`tests/ui/test_instinct_pick_overlay.gd` |
| 홍연 4단계 표식·덮치기 (2026-12-08, `feat/hongyeon-marks`) | 핏빛 표식 계열: 새 상태 "표식: 출혈"(맞을 때마다 출혈, 라운드당 3회, 라운드 끝에 사라짐, 출혈 피해로는 발동 안 함), 짙은 표식(출혈 2)·사냥감 표식(+ 공격받는 피해 +20%)·피 냄새(대상 행으로 이동 + 드로우). 덮치기 계열: 카드를 끌어 내 진영 칸(2칸 이내)을 고르면 이동 후 그 행 맨 앞 적 공격(적 없으면 이동만), 몰아세우기(밀어내기, 막히면 출혈 4)·달려들기(칸당 +25%)·무리 사냥(다른 아군이 친 적 +60%). 본능 무리의 본능(다른 아군이 치면 표식). 새 부품: `CardData.dash_range`, `keep_higher_stacks`, `max_triggers_per_round`, `damage_taken_percent_attacks`, `only_with_actor`, `Filter.ACTOR_IS_OTHER_ALLY`, `by_applier`, `PushEffect`, `MoveToTargetRowEffect`, `HitThisRoundCondition`, `RecordedValue.plus` | `Scripts/battle/battle_movement.gd`·`battle_card_play.gd`·`battle.gd`, `Scripts/cards/effects/`·`conditions/`, `Scripts/ui/battle_screen.gd`, `statuses/data/mark_bleed.tres`·`prey_mark.tres`·`instinct_pack.tres`, `cards/data/홍연/덮치기.tres`·`핏빛 표식.tres`, 설계 `docs/superpowers/specs/2026-12-08-hongyeon-marks-pounce-design.md` |
| 의뢰별 전투 배경 (2026-12-04, `feat/parallax-bg`) | `RequestData.background`(PackedScene, `@tool` 로 바꿔 MCP 로 만들 수 있게): 의뢰 전투(일반·엘리트·보스)는 의뢰 배경, 비면 전투 데이터 배경 (`StageRun.battle_background`). 예시 의뢰 8개 = 배경마다 하나 — 산 신사 2장·신사 정원(사이드)·성 5장(잠김)·네온 도시(하수도 3장 긴급)·광산(광산촌)·공장 마을(항구 창고)·푸른 궁전 4장(잠김, 옛 "동부 장터의 소문" 자리)·보라 방(사이드). 공허 지도 핀은 의뢰마다 다른 `map_position` 으로 흩어 놓음 (예전엔 모두 0.5,0.5 라 목록처럼 쌓였음). 새 배경 6개의 격자판도 바닥에 맞춤 (성은 2026-12-05 분수 그림을 지우고 넓은 바닥에 다른 배경과 같은 판, 네온 도시·공장 마을은 길 위) | `Scripts/requests/request_data.gd`, `Scripts/stage/stage_run.gd`, `requests/` |
| 의뢰별 적 (2026-12-04, `feat/parallax-bg`) | `RequestData.battle`·`boss_battle`(BattleData): 의뢰의 일반·엘리트 전투와 보스 전투, 비면 시험 전투 (`StageRun.battle_data`). `battles/requests/` 에 적 폴더마다 일반·보스 2개(14개) — 앞줄 가운데 큰 적, 뒷줄 위아래 두 마리. 배경 → 적: 산 신사·신사 정원 → mountain_shrine, 성 → lilac_castle, 보라 방 → void_mirror, 푸른 궁전 → dream_cathedral, 광산 → amethyst_mine, 공장 마을 → industrial_rift, 네온 도시 → neon_street. 의뢰 적 글도 실제 적 이름으로. 보스 전용 적은 아직 없음(같은 3마리, 조각 50). `BattleData`·`BattleSlot` 에 `@tool` | `Scripts/requests/request_data.gd`, `Scripts/stage/stage_run.gd`, `battles/requests/`, `requests/` |
| 캐릭터 스프라이트·의뢰별 파티 (2026-12-05, `feat/character-sprites`) | 128×128 7칸 시트(idle 4·hit 1·attack 2): 브람(새 그림, 큰 원본 시트를 잘라 128 로 — 공격 카드 punch·uppercut 은 attack 그림, guard·victory_pose 그림은 없어짐)·세리안·주인공·첫 사무소 카스퍼 홀트·웨스 브랜트·이네스 할버. 새 다섯 명은 공용 카드 4종 ×2, 스탯 기본값(임시). `RequestData.party` 로 의뢰마다 파티: 성 = 홍연·브람, 광산 = 주인공+첫 사무소 셋(이 의뢰에만), 나머지는 홍연·브람·세리안·주인공 섞음. F6 시험 전투는 성 배경·성 적·홍연·브람 | `Art/characters/`, `entities/units/`, `requests/`, `battles/test_battle.tres`, `Scripts/stage/stage_run.gd` |
| 게시판 수락 스크롤·idle 8장 (2026-12-05, `feat/character-sprites`) | 의뢰를 수락하면 목록이 맨 아래로 구르던 문제: 다시 그릴 때 옛 카드를 목록에서 바로 빼고, 맨 앞 카드면 맨 위로. 캐릭터 6명 idle 을 장마다 두 번씩 8장·10fps 로 (홍연과 같은 장 수·속도, 한 바퀴 0.8초 그대로) | `Scripts/ui/requests_board.gd`, `entities/units/*_frames.tres` |
| 전투 배경 패럴랙스 (2026-12-04, `feat/parallax-bg`) | 레이어마다 `ParallaxDepth` 스크립트: 마우스 위치(+아주 느린 흔들림)에 따라 움직임. 격자판이 놓인 **바닥 = strength 0(고정)**, **가로로만**(사용자 결정 — 세로는 바닥과 맞닿은 레이어가 들떠 보임), 뒤 레이어는 양수(마우스 쪽, 하늘 28·먼 것 16~18·벽 8), 앞 레이어는 음수(반대쪽). 시험 전투 배경 = 산 신사(BattleMood·해·달·빛줄기·바닥 안개 추가, 공통 프리셋 낮·노을·저녁·밤, 에디터 미리보기 시각 10, 공기원근은 봉우리), 신사 정원 하루 길이 44초 → 240초(빨라서 햇빛이 떨려 보였음). 움직이는 만큼 레이어를 키워 가장자리가 비지 않음. 새 배경 씬 6개(성·네온 도시·광산·공장 마을·푸른 궁전·보라 방) + 산 신사 5겹으로, 신사 정원은 먼 레이어만. 그림 `Art/backgrounds/battle/<배경>/<배경>_<순서>_<이름>.png` — 공장 마을은 가짜 투명(흰 체커)을 지웠고, 푸른 궁전·보라 방 앞 레이어는 통짜 그림이라 수평선 위를 부드럽게 잘라 냄. 새 씬의 격자판은 12-04 에 바닥에 맞춤, 의뢰 배경으로 연결됨 | `Scripts/backgrounds/parallax_depth.gd`, `Scenes/backgrounds/*.tscn`, 테스트 `tests/backgrounds/test_parallax_depth.gd` |

## UI 뼈대 작업 기록 — 타이틀 · 메인 메뉴 · 사무소 (2026-11-21, `feat/ui-frame` → `main` 바로 머지, 2026-11-24)

Figma `Project Void UI Wireframes` › **v6 · 연보라 사이드 패널** 기준. 설계 `docs/superpowers/specs/2026-11-21-ui-frame-design.md`, 계획 `docs/superpowers/plans/2026-11-21-ui-frame.md`.

- 범위 (사용자 결정): 공용 테마(연보라 팔레트) · 타이틀 → 메인 메뉴(T-A/T-B) · 사무소(00-A, 왼쪽 레일 7개 + 오른쪽 위 자금·설정 HUD + 패널 자리) · 패널 7개는 빈 틀. 다음 차례는 의뢰 게시판. 메인 메뉴·사무소 배경 그림은 사용자가 준비
- 끝남: Figma 그림 15개(`Art/ui/title·main_menu·office/`), 스크립트(`ui_palette`, `menu_cursor`, `notice_label`, `main_menu_item`, `title_screen` 새로 씀, `rail_menu_item`, `office_panel`, `office_screen`), 테스트, **의뢰가 끝나면 시작 화면 대신 사무소로** (`StageRun.OFFICE_SCENE`)
- 글꼴 4종 `Art/fonts/` (Noto Serif KR · Noto Sans KR · Cormorant Garamond · IBM Plex Mono, OFL)
- 2026-11-21 테마·씬 완료: `Scenes/ui/void_theme.tres`(프로젝트 설정 `gui/theme/custom`, Label 변형 11개·PrimaryButton·GhostButton), `title_screen/main_menu_item.tscn`, `title_screen/title_screen.tscn`(uid 유지), `office_screen/rail_menu_item.tscn`·`office_panel.tscn`·`office_screen.tscn`. 타이틀 → 새 게임 → 사무소 → 의뢰 게시판 "시험 의뢰 출발" → 스테이지 지도
  - 만드는 법: 숫자·색·노드는 GoPeak MCP, MCP 가 못 하는 것(테마의 글꼴·StyleBox, 씬 인스턴스 넣기)만 에디터에서 손으로. 그라데이션은 씬 안 리소스 대신 **SVG 그림**(`Art/ui/title/*.svg`, `Art/ui/office/rail_*.svg` 등)으로 만들어 TextureRect 에 늘려 씀
  - 글꼴 변형: `Art/fonts/cormorant_garamond/cormorant_garamond_semibold_italic.tres`(wght 600), `Art/fonts/ibm_plex_mono/ibm_plex_mono_medium_wide.tres`(자간 2)
  - 배경 그림(사용자 제작): `Art/backgrounds/screens/title.png`(타이틀 키 아트)·`office.png`(사무소) — 2026-11-25 전 이름 `main_screen`·`lobby_screen`. 스토리에 따라 바꿀 `_void` 판도 같이 넣어 둠 — 바꾸는 기능은 스토리 진행 상태가 생기면
  - `title_screen.gd` 버그 수정: 삼항식 안 배열이 타입 없는 Array 라 `Array[CanvasItem]` 에 못 넣어 실행 시 멈추던 것
- 2026-11-21 사용자 피드백 반영: 타이틀은 **클릭**으로도 시작(화면 전체 루트가 클릭을 먼저 받아서 `_gui_input` 에서 처리), 메뉴 확인은 **엔터·스페이스·E**. 새 게임에서 엔터를 누르면 나던 오류(장면이 바뀌어 트리에서 빠진 뒤 `get_viewport()` 가 null) 수정 — 입력 처리 표시를 먼저 하고 실행. 메뉴 줄 클릭도 같은 순서로. **스테이지 지도·전투 화면에 "← 사무소로" 버튼**: 확인 없이 의뢰를 끝내고 사무소로 (`StageRun.leave_run`, 결과는 실패와 같음)
- 테스트 (2026-11-24 머지 직전): 847개 중 846 통과. 실패 1개 `test_performance_stage_view.gd::test_slowmo_ends_by_itself`(이번 작업과 무관한 연출 화면 창 쪽, 단독 실행해도 실패). `test_card_performance.gd::test_looping_perform_still_finishes` 는 가끔 실패(시간에 따라 달라짐)
- 주의: 이어하기·불러오기는 저장 기능 전까지 비활성, 자금·하루·배지 숫자는 시스템이 없어 자리만. Figma 와 픽셀 단위 비교·다듬기는 아직

## 의뢰 스테이지 작업 기록 (2026-11-07~10, `main` 머지 — PR #3)

- 2026-11-08: 사무소 허브, 로스터, 캐릭터 페이지, 카드 공방, 공허 지도, 파티 선택, ESC 메뉴, 비스듬한 전투 격자, 브람 덱·유닛을 만들었다가 **전부 되돌림** (`3a823f6`). 씬·데이터를 에디터가 아니라 헤드리스 스크립트로 만들었기 때문. 지금은 코드가 없고 git 기록에만 있음 (`eedcfb6`~`dd22343`). 그림 파일만 다시 넣음 (`f899b9c`)
- 2026-11-09: 머지 전 정리 — 생성기 "첫 열은 모두 전투" 규칙 추가, `CLAUDE.md` 1층 규칙을 새 규칙으로 수정, `title_screen.gd`·`stage_map.gd`·`stage_node_view.gd` 를 `Scripts/ui/` 로 이동, 잘리던 지도를 화면 가운데로 옮기고 노드 글자 가운데 정렬
- 2026-11-09: `feat/office-hub` 를 `main` 에 머지 (PR #2)
- 2026-11-10: 의뢰 진행 복구 (`feat/stage-run`). 로직·테스트·씬은 `0c84bcc` 에서 가져옴. 씬 3개(`stage_map`, `stage_node_view`, `room_screen`)는 예전에 Godot 이 저장한 파일을 그대로 되살린 것
- MCP 주의: 에디터가 켜져 있어도 같은 씬을 연달아 고치면 마지막 변경만 남고, `add-input-action` 은 입력 설정을 문자열로 잘못 저장함. MCP 로 고친 뒤에는 파일을 확인할 것

남은 문제:

- 노션 1층 설계는 2026-11-07 기록 기준으로 아직 3줄×5칸·휴식 규칙 그대로
- 기획 결정 필요: 파티 위치를 다음 전투로 이어갈지(지금은 이어짐), 대신 맞기를 브람 자신에게 쓸 수 있게 둘지(지금은 SP 만 쓰고 효과 없음)
- 의뢰 파티가 비면 전투 화면이 만피 새 아군을 만듦. 지금은 도달할 수 없지만 파티 선택을 넣을 때 막아야 함

## 전투 시스템 (카드·효과·턴) — 완료

- 설계: [docs/superpowers/specs/2026-11-03-card-effect-system-design.md](superpowers/specs/2026-11-03-card-effect-system-design.md)
- 구현 계획: [docs/superpowers/plans/2026-11-03-card-effect-system.md](superpowers/plans/2026-11-03-card-effect-system.md)
- 브랜치: `feat/battle-system` (`main` 머지 — PR #1)

| # | 단계 | 상태 | 커밋 |
|---|---|---|---|
| 1 | 공통 타입 (편, 스탯, 이벤트, 상수) | ✅ 완료 | `e5a97a1` |
| 2 | 이벤트 관리자 (구독 순서, 처리 중 해제, 연쇄 상한 10) | ✅ 완료 | `227818c` |
| 3 | 데이터 구조, 유닛 스탯(% → 고정값), 상태 중첩, 배율 | ✅ 완료 | `308a28c` |
| 4 | 격자·근접·광역, 피해(방어도 → HP, 스태미너), 상태 부여·제거 | ✅ 완료 | `6c558d9` |
| 5 | 효과 부품 (피해, 방어도, 회복, 상태, 수치 변경, 전용 스크립트) | ✅ 완료 | `2e3f1e9` |
| 6 | 카드 사용 (조건, SP·상태 비용, 대상, 카드 대체, 소멸 → 제외) | ✅ 완료 | `9d9b3dc` |
| 7 | 덱과 턴 진행 (속도 순, 즉시 재정렬, 드로우, 라운드 방어도 초기화, 전투 종료) | ✅ 완료 | `fda7b7f` |
| 8 | 상태 트리거 (출혈·혈갑·핏방울), 패시브·장비 | ✅ 완료 | `8f85a76` |
| 9 | 이동 (이동속도만큼, 유닛 칸 통과 불가) | ✅ 완료 | `85bbc28` |
| 10 | 적 행동 (일반 적 1장, 보스 순서대로) | ✅ 완료 | `fca12d6` |

## 계획과 다르게 정한 것

- 전투 Task 1: 브랜치·GUT 설치·문서 커밋은 카드 가져오기 작업 때 이미 끝나 있어서 건너뜀
- 전투 Task 3: `CardData`와 비용·조건·효과 기반 클래스는 카드 가져오기 작업 때 이미 만들어져 있어서, 새로 만들지 않고 기존 파일에 필요한 부분만 더함
- 전투 Task 3: 상태·보정·트리거의 선택형 칸(스탯 종류, 이벤트 등)은 숫자 대신 드롭다운으로 보이게 함 — 에디터에서 `.tres`를 만들기 쉽게
- 전투 Task 3: 상태·장비 데이터에 화면용 이름·설명 칸 추가

- 전투 Task 4: 죽은 유닛에게는 피해·회복·방어도가 들어가지 않음. 회복 이벤트의 수치는 실제로 회복된 양

- 2026-11-04 규칙 변경 (사용자 결정): 속도 = 최소~최대 범위, 라운드마다 행동마다 굴림 / 행동 횟수 스탯 추가, 행동 하나 = 온전한 차례 / 속도 보정은 굴린 값에 / 격자 크기는 전투마다(행 공통, 열은 편마다). Task 1·3·4 코드와 Task 7·9 계획에 반영 (`c3de9c7`)

- 전투 Task 5: 상태 부여 수치가 0 이하로 계산되면 걸지 않음. 회복은 공격 스탯 기준만(고정값 회복 없음)

- 전투 Task 6 (사용자 요청): 제외 더미 추가. 키워드에 카드 Effects 처럼 **규칙 부품 목록(Rules)**을 두고, `ExileAfterUseRule`(사용 후 제외)이 있는 키워드가 붙은 카드는 사용 후 제외로 감. 소멸 키워드에 이 부품을 넣어 사용. Godot 쪽 칸이라 다시 가져와도 유지
- 전투 Task 6: 카드 대체는 손패에서만, 사용 후에는 원래 카드가 묘지·제외로 감

- 2026-11-04: 에디터 크래시(총 5회) 유력 원인 — `auto_reload` 플러그인이 에디터가 직접 저장한 씬(@tool 갤러리)까지 강제로 다시 불러옴. 플러그인 끔

- 전투 Task 7: 드로우 페이즈에 죽은 유닛(출혈 등)은 대기 페이즈 없이 차례가 끝남. 한쪽이 전멸하면 다음 차례 없음

- 2026-11-04 (사용자 결정): 행동 중 드로우는 덱이 비면 못 뽑음(버린 더미를 섞는 건 드로우 페이즈뿐)

- 전투 Task 8: 패시브 상태는 전투 시작 시 수치 0으로 붙음 (핏방울처럼 쌓는 패시브가 0부터 세도록)
- 2026-11-04 (사용자 결정): 상태로 생긴 피해는 아무도 준 것이 아님 — 건 유닛은 기억만(필터 "주인이 건 상태"로 쓸 수 있음), 스태미너 회복·치명 없음 / 장비는 착용하면 항상 적용(유닛 생성 시부터, 전투 밖에서도)

- 2026-11-04 (사용자 확정): 핏방울 = 적이 받은 출혈 피해 전부만큼 쌓임 (누가 걸었든). 트리거 필터 "대상이 주인의 적" 추가

- 전투 Task 9: 이동 규칙은 `Scripts/battle/battle_movement.gd` 로 분리 (battle.gd 600줄 제한). 죽은 유닛은 길을 막지 않음

- 전투 Task 10: 적 행동은 `Scripts/battle/enemy_ai.gd` 로 분리
- 2026-11-05 (사용자 결정): 적이 뽑은 카드를 못 쓰면 한 장 더 뽑아서 사용(보스는 순서상 다음 카드). 적 원거리 대상 = 아군 어그로 비율 가중 랜덤(모두 0이면 균등)

- 2026-11-05 리뷰 반영: 죽은 유닛의 상태 트리거는 반응하지 않음 / 같은 유닛으로 다음 전투를 열면 스태미너·방어도 리셋, 장비 외 상태 제거, 패시브 새로 시작, HP 는 유지 / 패시브(태그 PASSIVE)는 수치 0 이 되어도 사라지지 않음

- 2026-11-16 코드 리뷰 반영: HP 는 항상 0 ~ 최대 HP (`BattleUnit.hp` setter). 넘치는 피해를 받아도 피해 이벤트 도중 HP 가 음수가 아니고, 최대 HP 를 올리던 상태가 사라지거나 수치가 줄면 현재 HP 도 최대까지 내려감. 테스트 `tests/battle/test_battle_unit.gd`, `test_battle_damage.gd`
- 2026-11-16 코드 리뷰 반영: 카드 가져오기 — 웹 에디터에서 카드(키워드)를 지우고 같은 폴더에 같은 이름으로 새로 만든 뒤 가져오면 새 파일이 지워지던 문제 수정. zip 에 없는 파일을 저장 전에 먼저 지움 (`addons/card_importer/card_importer.gd`)
- 2026-11-16 코드 리뷰 반영: 상태 수치 소모 비용(`StatusCost`)에 손패 미리보기 추가 — 핏방울 소모 카드처럼 소모량에 비례하는 카드의 손패 숫자가 0 으로 나오던 문제 (`BlockCost` 에는 이미 있었음)
- 2026-11-16 코드 리뷰 반영: 아군이 자기 차례에 죽으면(반사 피해 등) 그 차례를 바로 끝내고 다음 차례로 (`BattleSession._pass_if_dead`, 엔드 페이즈 없이) / 전원 행동 횟수가 0 인 라운드는 다음 라운드로 넘김, 100 번 연속이면 멈춤 (`Battle.next_turn`, `BattleTypes.EMPTY_ROUND_LIMIT`) — 전에는 둘 다 전투가 멈추거나 죽은 캐릭터의 차례 종료를 직접 눌러야 했음
- 2026-11-16 코드 리뷰 반영: 줌 펀치가 겹치면 앞의 줌이 끝나면서 확대 중심을 되돌려 화면이 튀던 문제 — 새 줌이 시작되면 앞의 줌을 멈춤 (`battle_screen.gd` `_on_zoom`)

- 2026-11-05: `battle.gd` 분리 — 덱 규칙은 `battle_deck.gd`, 카드 사용은 `battle_card_play.gd` (이동 `battle_movement.gd`, 적 행동 `enemy_ai.gd` 와 같은 방식). battle.gd 508줄

## 구조 변경

- 2026-12-16: 실패하던 테스트 7개 정리 (게임 동작은 그대로). 늘 실패하던 3개는 씬 값에 맞춤(할퀴기 적중 자리 = 대상에서 (128, −30), 표식 눈빛 자리 (18, −124), 표식 씬 기본 자세 = `mark`). 가끔 실패하던 4개(피격 불똥·임팩트·찌그러짐·반복 연출)는 프레임이 길면 확인할 순간이 지나가던 것 — 기다린 뒤가 아니라 신호가 온 순간에 확인
- 2026-11-24: `feat/ui-frame`(테마·타이틀·메인 메뉴·사무소)을 PR 없이 `main` 에 머지 (`main` 의 문서 커밋 2개를 먼저 합치고 fast-forward). 메인 씬은 그대로 `title_screen.tscn`, 의뢰가 끝나면 시작 화면 대신 사무소로. 팀원의 `hongyeon` 브랜치(홍연 그림 교체)는 `feat/ui-frame` 위에서 만든 것이라 머지해도 충돌 없음
- 2026-11-21: 브랜치 정리 — `feat/shop`(카드 연출·소비 아이템·상점·전투 보상·연출 타임라인·피격 반응)을 `main` 에 fast-forward 머지. 그 안에 다 들어 있던 `feat/bram-sprites`·`feat/card-performance` 와 `feat/shop` 은 로컬·원격 모두 삭제. 지금 브랜치는 `main` 하나
- 2026-11-19: 전투 화면 씬에 월드 묶음 `World`(Background·AllyGrid·EnemyGrid)·`WorldFront`(PerformanceLayer·FloatLayer) 추가 — 연출 카메라가 UI 를 빼고 움직이게. 노드는 모두 `%이름` 으로 찾으므로 경로 영향 없음. 헤드리스로 씬을 고칠 때는 원래 PackedScene 에 `pack` 하고 `--editor` 모드로 저장해야 uid 가 유지됨
- 2026-11-17 (코드 리뷰 반영): ① 전투가 끝나도 `Battle` 이 메모리에서 안 풀리던 것 — 되돌아가는 참조(`BattleUnit.battle`, `StatusInstance.owner·applier`, 규칙 객체 4개의 `.battle`)를 약한 참조(WeakRef)로. ② 상점에서 산 뒤 강화한 카드도 원래 카드의 동작 이름을 씀(`CardPool.find_base`). ③ 아이템 특수 효과 피해의 전투 기록이 "(상태)" 대신 아이템 이름. ④ 안 쓰는 `StageRun.Room.SHOP` 삭제. ⑤ 폴더의 `.tres` 찾기(.remap 처리)를 `Scripts/util/res_dir.gd`(`ResDir.tres_paths`) 하나로 — 카드 목록·키워드·소비 아이템·카드 갤러리. ⑥ 카드 갤러리의 덱 제목·카드 줄을 씬의 숨긴 틀(`SectionTitleTemplate`·`CardRowTemplate`)에서 복제. ⑦ 오래된 주석 정리. 전투 화면 스크립트(1186줄) 나누기는 보류
- 2026-11-09: 캐릭터 후보 그림 35장을 `Art_src/` 에서 뺌 (게임에 안 쓰는 그림, 저장소 밖 로컬 폴더 `C:\C\ProjectVoid_Assets` 에 보관)
- 2026-11-07: 메인 씬을 시작 화면으로 지정 (`project.godot`)
- 2026-11-04: 게임 스크립트를 모두 `Scripts/` 폴더로 옮김 (`Scripts/battle`, `Scripts/cards`, `Scripts/statuses`, `Scripts/ui`). 씬·데이터·테스트·플러그인은 제자리
- 2026-11-06: 전투 배경 = 배경 씬. `BattleData.background`(PackedScene) → 전투 화면이 `Background/BackgroundLayer` 에 붙임. 배경 씬은 `Scenes/backgrounds/` (첫 배경: `mountain_shrine.tscn`, 겹 1장). 패럴랙스·마우스 따라 움직이기는 나중에 배경 씬 안에서
- 2026-11-06: 씬을 모두 `Scenes/` 로 옮김 (`ui/…` → `Scenes/ui/…`). 그림은 `Art/` (characters/<이름>, enemies/<이름>, ui, backgrounds, vfx), 원본 `.aseprite`·`.psd` 는 `Art_src/` (`.gdignore`). 카드 그림은 카드 가져오기가 관리하므로 `cards/art/` 그대로. 빈 `battle/` 폴더 삭제
- 2026-11-05: 프로젝트 기본 해상도 1920×1080 (창은 1600×900), Figma 목업 기준에 맞춤
- 2026-11-05: 리소스 안에 리소스가 필요한 데이터와 화면 씬은 에디터를 끈 상태에서 Godot 헤드리스 스크립트로 저장 (MCP 로는 중첩 리소스를 못 넣음)
- 2026-11-04: Godot 에디터가 두 번 꺼진 원인 — 에디터가 켜진 동안 바깥에서 리소스 파일을 바꾸거나 옮김, 같은 프로젝트로 두 번째 Godot 을 띄워 테스트. 테스트는 이제 프로젝트 복사본에서 실행

## 나중에 할 일
- **배경 640×360 · 캐릭터 한 칸 64×64 고정** (2026-12-18 결정, 신사 정원에 적용). 홍연의 현재 그림과 조명용 맵은 기준으로 보존한다. 나머지 배경·캐릭터와 128px 기준 이펙트의 전환, 연출 씬의 오프셋과 정수 배율(1080p 3배·1440p 4배·4K 6배) 점검이 남아 있다.
- **전투 배경 꾸미기 다음 단계** (2026-12-22, 유튜브 분석): 웅덩이 반사는 끝냄. 비·번개도 끝냄. 신사 정원·산 신사 공중 입자도 끝냄. 두 신사의 깊이 안개도 끝냄. 신사 정원은 산 신사로 합침. 산 신사 석등 그림자·빗소리·천둥소리도 끝냄, 앞 전경은 해 보고 뺌. 추천 순서 = 나머지 6개 배경에 시간대·후처리·입자·깊이 안개 → 상태별 배경 교체. 자세한 내용·색 값·작업 방법은 `docs/notes/2026-12-22-background-polish-ideas.md`
- 탑다운 사무소·큰 칸 지도 다음 단계 (2026-12-15): 방·가구·칸 그림, 주인공 4방향 걷기 그림, 결정·잠식 상태 아이콘, 밸런스(결정 하나만 정화해도 이득이 되는지), 휴식에서 카드 강화, 엘리트·수호자 전용 적
- **의뢰 진행 방식 검토** (2026-12-28, 제안만 해 둠 — 정한 것 없음): 지금은 핵으로 직행하는 게 가장 좋은 플레이 (봇 40판씩, 의뢰 8개 모두 100% 성공). 핵만 세게 하면 지금 지도 그대로도 정화할수록 유리해진다. 추천 = 산 신사 의뢰 하나를 먼저 완성형으로 (일반·엘리트·수호자·핵 전투를 따로). 자세히: `docs/notes/2026-12-28-request-flow-review.md`
- 소비 아이템 다음 단계: 스탯 버프 아이템, 의뢰 밖(사무소) 인벤토리, 아이템 그림·전용 연출
- 상점 다음 단계: 장비 강화, 이벤트에서 얻는 공허 조각, 상점 그림·연출.

- ~~전투 데이터 리소스~~ → 2026-11-05 `BattleData` 로 완료
- 전투 화면 다음 단계: 대상에 화살표를 올렸을 때 예상 피해(28 → 23), 적 의도 표시(규칙 미정), 그림·연출, 홍연 고유 카드 효과(수치·지속 턴·속박 기획 필요)
- 유닛 스탯 가져오기: 유닛 스탯은 노션 등장인물 표에서 먼저 고친다 (2026-11-04 결정). 노션 → `entities/units/*.tres` 가져오기 툴을 만들어 스탯만 덮어쓰고 덱·패시브·장비 연결은 유지 (카드 가져오기와 같은 방식). 그전까지는 노션 값을 인스펙터에 직접 옮겨 적는다

## 기획 미정 (구현은 자리만 마련)

- 브람 임시 규칙 (2026-11-09, 노션 확정 전): HP·SP·공격·방어는 노션이 0 이라 기본값(100·3·10·10). 갈고리 걸기는 브람과 같은 행의 맨 앞 칸으로, 차 있으면 피해만. 돌 던지기·내려찍기는 쉴드 0 이면 사용 불가, 치명 없음. 대신 맞기는 상대의 공격만(상태 피해 제외). 도발은 다른 행의 근접 공격도 끌어옴. "1턴간"은 브람의 다음 차례 시작까지

- 홍연의 HP·SP·공격·방어·속도 (노션에 0 / 1~10 으로 미정 → 예시 데이터는 기본값 사용)
- 피의 갈망의 정확한 수치 (예시 데이터는 잃은 HP 1%당 공격 +0.5%), 회복·혈갑 흡수 비율

- 스태미너가 0일 때 걸리는 상태의 효과
- 방어도 초기화의 예외 상황
- 각 상태(출혈, 혈갑 등)의 구체적인 수치 감소 규칙
