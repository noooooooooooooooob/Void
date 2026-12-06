# 캐릭터별 기본 카드 연출 (2026-12-06)

## 의도
타격·사격 같은 기본 카드, 고유·공용 카드 모두 카드마다 연출 씬을 만들지 않고, **쓰는 캐릭터의 분류별 기본 연출**을 재생한다.
첫 적용은 홍연 attack (10프레임 스트레이트 시트, `Art/characters/hongyeon/attack/`).

## 규칙 (사용자 결정)
- 카드에 연출 씬(`CardData.performance`)이 있으면 그것 (돌주먹처럼)
- 없으면 카드 분류에 맞는 행위자 `UnitData` 의 기본 연출
  - 공격 → `attack_performance` / 스킬 → `skill_performance` / 특수 → `special_performance`
- 그것도 없으면 지금처럼 제자리 동작(`CardData.animation`)만
- 근접·원거리 구분 없음 (사격도 홍연은 주먹)

## 내 판단 (사용자가 바꿀 수 있음)
- 적 전용(검정) 카드는 기본 연출 없음 — 공격·버프가 섞여 있어 어느 쪽도 어색할 수 있음
- 적도 같은 규칙 (적 `UnitData` 에 칸을 채우면 적용)
- 칸 3개로 둠 (사전보다 인스펙터에서 바로 보임)
- 연출 미리보기 창 목록은 그대로 (카드 전용 연출만)

## 접근 (검토한 것)
- A. 캐릭터에 "동작 이름 → 연출" 사전, 카드 `animation` 을 키로 — 기각: 사용자가 분류 기준을 원함
- B. 캐릭터에 분류별 칸 — **채택**
- C. 카드에 연출 키 칸 — 기각: 카드마다 같은 값을 넣게 됨

## 구현
- `UnitData` "전투 그림" 그룹에 `attack_performance`·`skill_performance`·`special_performance: PackedScene`
- `CardPerformance.scene_for(card, actor_data) -> PackedScene` (정적) 한 곳에서 고름. `PerformanceQueue`·`BattleScreen` 의 `card.performance` 검사가 이걸 쓴다
- 홍연 attack 연출 `Scenes/performances/hongyeon_attack.tscn` (돌주먹 본뜸)
  - 0~0.9초 `attack` 재생하며 대상 쪽으로 스텝 이동, 0.9초(주먹 뻗는 장) hit·show_results·카메라 줌, 잠깐 유지 후 복귀
  - 시트 마지막 장 1초 유지는 연출 길이로 끊음. 위치·타이밍 미세 조정은 에디터 ▶ 로
- `entities/units/hongyeon.tres` 의 `attack_performance` 에 연결

## 범위 밖
- 홍연 스킬·특수 연출 (그림 없음), 다른 캐릭터 연출
