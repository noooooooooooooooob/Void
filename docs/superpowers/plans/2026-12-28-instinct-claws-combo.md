# 본능의 발톱 연타 연출 구현 계획

**Goal:** 카드가 때리는 횟수만큼 할퀴기를 이어 재생하고 타격마다 숫자를 띄운다.

**Architecture:** 전투는 죽은 대상에게 버린 타격을 `HIT_SKIPPED` 이벤트로 알리기만 한다. `PerformanceStep.hits()` 가 타격을 순서대로 묶고, `CardPerformance` 가 그 수만큼 구간 애니메이션을 이어 재생하며, 전투 화면은 hit 키마다 그 타격의 숫자를 띄운다.

**Spec:** `docs/superpowers/specs/2026-12-28-instinct-claws-combo-design.md`

## Global Constraints

- 전투 규칙·피해량·코인·전투 기록은 그대로. `perform` 하나인 기존 연출도 그대로.
- 테스트는 프로젝트 복사본에서. 새 이벤트는 enum 맨 뒤에. 게임 스크립트는 한국어 주석.

## Review Focus

- 중간에 쓰러짐 → 끝까지 때리고 버린 타격은 HP·코인·기록을 바꾸지 않음 (Task 1)
- 내가 받은 반격 숫자는 타격 숫자와 따로 한 번만 (Task 3)
- hit 키가 모자란 씬 → 남은 숫자가 결과 때 뜸 (Task 3)
- 히트스톱이 풀린 뒤에도 구간 배속이 유지됨 (Task 2)
- 가운데 구간이 없는 씬 → 시작 뒤 바로 마무리하고 끝남 (Task 2)

### Task 1: 타격 세기

- [x] 테스트: `tests/cards/test_effects.gd` (버린 타격), `tests/performances/test_performance_step_hits.gd`
- [x] `BattleTypes.Event.HIT_SKIPPED`, `DamageEffect.skip(ctx)`, `RepeatEffect` 가 남은 회를 `skip`
- [x] `PerformanceStep.hits() -> Array` (타격마다 `Array[BattleEvent]`, 대상마다 k 번째끼리 묶음)

### Task 2: 구간 이어 재생

- [x] 테스트: `tests/performances/test_card_performance_combo.gd`
- [x] `CardPerformance`: `is_combo()`, `play(frames, emission, hits := 1)`, `hit_index`, `is_last_hit()`, `combo_first_time` 0.18, `combo_last_time` 0.12, `combo_strength` 0.4
- [x] `PerformanceQueue` 가 `step.hits().size()` 를 넘김

### Task 3: 타격마다 숫자

- [x] 테스트: `tests/ui/test_battle_screen_combo.gd`
- [x] `BattleScreen`: hit 키마다 그 타격의 숫자·막는 막, 중간 타격은 `combo_strength` 배에 히트스톱 없음, 결과 때 남은 숫자

### Task 4: 이펙트 (그림과 따로)

- [x] 연타 자국 (손마다 방향, 쌓임), 마무리 자국. 캡처해 사용자 확인

### Task 5: 그림과 씬 (PixelLab 무료분이 채워진 뒤)

- [x] 오른손·왼손·마무리 뽑기 → 다듬기 → 움직임 GIF 사용자 확인 → 노말·스페큘러·발광
- [x] `hongyeon_claws.tscn`, 카드 4장 연결, F6 미리보기에서 횟수를 볼 수 있게
- [x] 1·3·6회 캡처(성, 산 신사 밤), 전체 테스트, `CLAUDE.md`·`docs/progress.md`
