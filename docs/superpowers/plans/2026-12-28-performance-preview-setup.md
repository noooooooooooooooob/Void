# 연출 미리보기 무대 고르기·궁극기 버튼 구현 계획

**Goal:** F6 연출 미리보기에서 캐릭터·카드·상대·칸·배경을 고르고, 상태 줄 ★ 로 궁극기 연출을 본다.
**Spec:** `docs/superpowers/specs/2026-12-28-performance-preview-setup-design.md`

## Global Constraints
- 화면 노드는 씬에 만든다. 씬은 에디터를 끈 채 Godot 이 저장하고 uid 를 유지한다
- 새 화면 글은 `i18n/ui.csv` 키로 (미리보기 씬은 개발용이라 제외). 스크립트 주석은 한국어로
- 원본 `UnitData`·`BattleData` 는 바꾸지 않는다

## Review Focus
- 재생 중 ★ 를 다시 누름 → 무시
- 연출이 없는 카드 + 반복 → 끝났다고 알리고 간격을 두고 반복 (무한 루프·멈춤 없음)
- 배경을 바꾼 뒤 재생 → 새 전투 화면에서도 끝 신호가 온다
- 캐릭터를 바꾸면 카드 목록도 그 캐릭터 것으로

### Task 1: 상태 줄 ★ 버튼
- `UnitData.ultimate_performance: PackedScene`
- `UnitStatusRow`: `%UltimateButton`(기본 숨김), `show_ultimate()`, `signal ultimate_pressed(unit)`
- `BattleScreen`: `var show_ultimate := false`, `signal ultimate_requested(unit)`, 아군 줄에만
- Test: `tests/ui/test_battle_parts.gd`
- [x] 테스트 → 실패 확인 → 구현 → 통과

### Task 2: 미리보기 고르기·덮치기·궁극기
- `PerformancePreview`: `cards_for(unit, dir)`, `%ActorList` `%ActorCellList` `%TargetCellList` `%BackgroundList` `%Notice`, `play_ultimate()`
- Test: `tests/performances/test_performance_preview.gd`
- [x] 테스트 → 실패 확인 → 구현 → 통과 → 화면 캡처 확인 → 전체 테스트
