# 홍연 궁극기 "핏빛 비" 연출 설계

2026-12-28. 시안 `ult_a5_swing_castle.gif`(a3 + 휘두르기로 idle 복귀)를 사용자가 확정, 동작 그림도 사용자가 리터치했다. 이 문서는 **연출만** 다룬다.

## 하는 것
- `UnitData.ultimate_performance` (홍연) = `Scenes/performances/hongyeon/hongyeon_blood_rain.tscn`. F6 연출 미리보기의 ★ 로 본다
- 흐름 (초): 0 주변 흐려지고 어두워짐 → 0.30 가슴을 쥐고 피가 모임 → 1.00 멈추고 눈 번쩍 → 1.42 하늘로 쏨, 흑백(빨강만 남음) → 2.52 첫 방울 → 투둑투둑 점점 잦아짐 → 3.47 빗줄기 시작 → 4.47 휘두르며 폭우 → 5.67 옅은 비로 남음
- 동작 `ult` 12장 (리터치본 `hongyeon_ult_swing.aseprite`, 맵은 `hongyeon_ult_swing_maps.aseprite`)

## 하지 않는 것 (규칙이 정해진 뒤)
- 게이지, 비가 이어지는 차례 수, 출혈·회복 효과, 실제 전투에서 쓰기 → `2026-12-28-hongyeon-blood-rain-rules-design.md`
- 비가 그치는 연출. 지금은 연출이 끝나도 비가 남고, 전투를 새로 시작하면 사라진다

## 방법 비교
1. **연출 씬 안에 공통 층을 둔다 (고름)**: 배경 씬을 고치지 않아도 어느 배경에서나 나온다. 바닥 모양만 배경마다 알려 준다
2. 배경의 `Rain`·`WetFloor` 를 붉게: 산 신사에만 있어 나머지 배경에서는 안 나온다
3. 통째로 구운 영상·시트: 유닛 자리와 배경이 매번 달라 맞지 않는다

## 부품
- `UltimateFocus` (`ultimate_focus.tscn`): 궁극기 공통 시작 — 유닛만 빼고 배경·UI 를 흐리고 어둡게(사용자 결정). 다른 캐릭터 궁극기도 쓴다. UI 는 노드를 옮기지 않고 그리기만 잠깐 한 묶음으로 바꾼다
- `BloodShot` (`blood_shot.tscn`): 모이는 피와 하늘로 쏘는 피
- `BloodRain` (`blood_rain.tscn`): 흑백, 방울, 빗줄기, 핏물, 붉은 기. 모두 `time` 하나로 정해진다
- `FloorArea`: 배경 씬의 숨은 Polygon2D (그룹 `floor_area`). 핏물이 고이는 바닥 모양. 2D 화면에서 꼭짓점을 끌어 고친다. 없으면 화면 아래쪽 전체
- `CardPerformance.stay`: 연출이 끝나도 남길 노드. 대기열이 연출 층 맨 뒤로 옮기고, 새 연출이 또 남기거나 전투를 새로 시작하면 지운다

## 구현하며 맞춘 것 (2026-12-28)

- 캡처(HDR)는 선형색이라 sRGB 로 바꿔 시안과 비교했다. 배경 어둡기 `UltimateFocus` 재질 `dim` 0.65, UI `dim` 0.6 (조금만 옅게)
- 원래 어두운 배경(밤)은 덜 어둡게 한다 — 검은 옷이 배경에 묻히지 않게 (`ultimate_focus.gdshader` 의 `bright`)
- `Actor/Lift` = 조명을 안 받는 원래 그림을 0.55 로 겹쳐 밤에도 홍연이 보이게. 0.35초에 켜지고 5.0~5.7초에 사라짐
- 헤드리스에서 나오는 `custom_samplers` 오류 한 줄은 이번 셰이더와 상관없음 (빼도 나옴)
- **원래 날씨는 걷힌다** (사용자 결정): 핏빛 비는 날씨를 바꾸는 것이라, 1.42초(하늘로 쏨)부터 1초에 걸쳐 배경의 비와 날씨 아이콘이 사라진다 (첫 방울 2.52초 전). 연출 키 `CardPerformance.clear_weather(time)` → `BattleScreen._clear_weather`. 화면만 바꾸는 키이고, 날씨 효과는 궁극기 규칙을 만들 때 `Battle.set_weather(핏빛 비)` 로 바꾼다
