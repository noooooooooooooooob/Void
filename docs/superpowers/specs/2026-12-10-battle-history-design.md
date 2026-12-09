# 전투 기록 하나로 통일 — 설계 (2026-12-10)

노션 「Slay the Spire 2 구조 분석」 6절 2번 (StS2 의 CombatHistory). 사용자 승인 2026-12-10.

## 왜
기능마다 따로 세던 기록(`BattleUnit.round_attackers`, `BattleUnit.build_counts`)을 기록 하나에 쌓고, 조건·규칙이 거기에 물어보게 한다. 새 "이번 라운드/전투에 ~했으면" 카드가 생겨도 변수를 늘리지 않고 질문 함수만 더한다.

## 범위
- 새 `BattleHistory` (RefCounted, `Scripts/battle/battle_history.gd`) — `Battle.history`. `start_battle` 이 비우고, `start_round` 가 라운드 번호를 올린다.
- 기록 2종, 둘 다 **이벤트를 내기 전에** 적는다:
  - 카드 사용: 행위자 · 실제로 쓴 카드(대체·강화 반영) · 라운드
  - 피해: 행위자 · 대상 · 출처 · 수치 · 라운드 (`apply_damage` 에서, 대신 맞기 반영 뒤 대상 기준 — 지금 round_attackers 와 같은 자리)
- 질문: `attackers_this_round(target)` (출처가 카드이고 행위자가 있는 피해의 행위자, 겹치지 않게, 처음 친 순서) / `build_counts(unit)` (이번 전투, 빌드 "none" 제외)
- `round_attackers`·`build_counts` 변수는 지우고 쓰는 곳(피해 처리·카드 사용·본능 후보·`HitThisRoundCondition`)을 기록으로.

## 비범위
- 새 범용 조건, 기록 화면 표시, `StatusInstance.triggers_this_round`(상태의 사용 횟수라 기록이 아님).

## 완료 조건
게임 동작 변화 없음. 기존 테스트 + 자동 플레이 스모크 통과.
