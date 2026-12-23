# 전투 배경 640×360 계획 (2026-12-22)

**Spec:** `docs/superpowers/specs/2026-12-22-battle-backgrounds-640-design.md`
**방식:** 사용자가 진행을 승인해 이 세션에서 바로 구현. 배경 하나 = 작업 하나.

## 배경마다 하는 일
- [x] 원본을 확대해 배치·색 읽기 → `Desktop\Art\Aseprite\Project Void\<배경>_640\` 에 그리기 코드
- [x] 층별 640×360 PNG, 알파 0/255, 1배·확대로 눈으로 확인
- [x] 테스트 `tests/backgrounds/test_blue_palace.gd`·`test_battle_backgrounds_640.gd`(나머지 다섯): 층 크기·Nearest·바닥 strength 0·배경 층 빈틈 없음 (먼저 실패 확인)
- [x] 씬에 연결 (Nearest), 격자판 자리 확인
- [x] 1920×1080 전투 화면 캡처, 마우스 왼쪽 끝·오른쪽 끝도 확인

## 순서
1. 푸른 궁전 → **사용자 확인**
2. 보라 방 3. 네온 도시 4. 성 5. 공장 마을 6. 광산 — 여섯 개 모두 넣음, 사용자 확인 대기
