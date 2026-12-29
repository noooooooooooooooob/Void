# 홍연 궁극기 핏빛 비 규칙 설계

2026-12-28, 사용자 결정. 연출은 `2026-12-28-hongyeon-blood-rain-performance-design.md`

## 규칙
- **혈안(레벨 4)이 되면 전투에 딱 한 번** 쓸 수 있다. 게이지·SP 비용 없음. 자기 차례의 카드 사용 페이즈에만, 본능 고르기가 남아 있으면 못 씀
- 쓰면 **날씨가 핏빛 비로 바뀐다**. 원래 날씨는 효과도 모습도 없어지고, 핏빛 비는 그 전투가 끝날 때까지 간다 (지속 턴 없음)
- 효과 (노션 홍연 페이지)
  - 피를 머금은 비: 아군의 공격 카드가 적에게 HP 피해를 주면 출혈 1
  - 비에 씻긴 상처: 출혈 걸린 적에게 준 피해의 10% 만큼 공격한 아군이 회복 (내림, 최소 1)
  - 피비린내: 모든 유닛(아군 포함)의 드로우 턴에 출혈 1
- 노션의 "즉시 혈안", "3턴 유지", "혈안이면 1턴 더"와 게이지는 이 결정으로 쓰지 않는다

## 정한 것 (구현하며)
- 피비린내는 `STANDBY_PHASE` 에 쌓인다: 있던 출혈이 `DRAW_PHASE` 에 먼저 터지고 그 뒤 1 이 쌓인다. 같은 이벤트에 두면 상태를 얻은 순서에 따라 결과가 달라진다
- 비에 씻긴 상처는 때리기 전에 출혈이 있던 적만 센다 (그 타격이 남기는 출혈은 다음 타격부터)
- 궁극기는 카드가 아니다: `BEFORE/AFTER_CARD_PLAYED` 대신 `ULTIMATE_STARTED/ENDED`. 카드 사용에 반응하는 상태·전투 기록에 영향 없음

## 부품
- `UnitData.ultimate`(CardData: 이름·설명·조건·효과를 담는 그릇, `entities/units/hongyeon/hongyeon_ultimate.tres`), 연출은 `UnitData.ultimate_performance`
- `Battle.can_use_ultimate(u)`·`use_ultimate(u)`, `BattleUnit.ultimate_used`(전투마다 초기화), `BattleSession` 에 같은 이름
- `SetWeatherEffect`(날씨 바꾸기 효과), `EventAmountValue.percent`
- `weather/blood_rain.tres` + 상태 `weather_blood_rain_ally`·`weather_blood_scent`
- 화면: 궁극기가 있는 아군의 상태 줄에 ★. 쓸 수 있을 때만 눌림, 툴팁에 이름과 설명
