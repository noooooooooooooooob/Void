# 홍연 핏빛 비 연출 구현 계획

**Spec:** `docs/superpowers/specs/2026-12-28-hongyeon-blood-rain-performance-design.md`

## Review Focus
- 연출 중 화면이 닫힘·전투 재시작 → UI 그리기 묶음이 원래대로, 남은 비가 지워짐
- 바닥 모양이 없는 배경 → 화면 아래쪽 전체에 핏물
- 같은 연출을 두 번 → 비가 겹치지 않음
- 히트스톱·배속 → 모두 `time` 으로 그려 같이 멈춤

- [x] 1. 동작 `ult`: 그림·맵 → frames 2개에 12장 (`tests/performances/test_hongyeon_blood_rain.gd`)
- [x] 2. `CardPerformance.stay` 와 `PerformanceQueue.clear_stay()`
- [x] 3. `UltimateFocus`
- [x] 4. `BloodShot`·`BloodRain`·`FloorArea` 8개 배경
- [x] 5. 연출 씬, 홍연 `ultimate_performance` 연결, 시안과 나란히 비교
