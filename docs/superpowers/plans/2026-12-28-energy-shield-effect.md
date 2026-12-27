# 에너지 쉴드 이펙트 구현 계획

**목표:** 쉴드를 얻을 때·쉴드가 막을 때 에너지 막을 보여 주고, 끝날 때까지 다음 행동을 막는다.
**구조:** 전투 로직은 막은 양만 이벤트에 적는다. 전투 화면이 단계 결과·hit 때 `ShieldEffect` 를 띄우고, `PerformanceQueue` 의 hold 가 이펙트가 지워질 때까지 `is_busy()` 를 유지한다.
**설계:** `docs/superpowers/specs/2026-12-28-energy-shield-effect-design.md`
**제약:** 얻을 때 0.8초 / 막을 때 0.25초 / 픽셀 2.8px / 테두리 없음 / 숫자는 그대로. 씬은 Godot 이 저장한다. 테스트·헤드리스는 복사본에서.

## 놓치기 쉬운 것 (각 작업의 테스트에 넣음)
- 이펙트가 중간에 지워지거나 전투를 다시 시작해도 대기가 풀린다 (작업 2·4)
- 연출 씬이 막보다 늦게 끝나도 `drained` 는 한 번 (작업 2)
- 불굴로 버틴 피해를 막은 것으로 세지 않는다 (작업 1)
- 행위자가 없는 피해(출혈)의 맞은 쪽 (작업 4)
- 이펙트를 비우면 지금과 똑같이 바로 처리 (작업 4)

## 작업 1: 막은 양
- [x] `BattleEvent.blocked: int`, `Battle.apply_damage` 가 DEALT·TAKEN 에 채움. 테스트 `tests/battle/test_battle_damage.gd`
- [x] `PerformanceStep.blocked_units()`, `block_gained_units()` → `Array[BattleUnit]` (중복 없음)

## 작업 2: 대기
- [x] `PerformanceQueue.hold() -> int`, `release(id)`, `hold_until_freed(node)`, `drop_holds()`. `is_busy()` = 연출 중이거나 hold 가 있음. 테스트 `tests/ui/test_battle_screen_shield.gd`

## 작업 3: 부품
- [x] `ShieldEffect.play_gain(body: Vector2)`, `play_block(body: Vector2, side: float)`, 셰이더, 씬. 테스트 `tests/performances/test_shield_effect.gd`
- [x] `UnitToken.body_rect() -> Rect2` (보이는 픽셀만의 전역 사각형)

## 작업 4: 전투 화면
- [x] `BattleScreen.shield_effect`, 얻을 때 = 단계 결과, 막을 때 = hit 키마다 (연출이 없으면 결과 때, 접촉 장이 있으면 그때)
- [x] 성·산 신사 낮·밤 캡처 → **얻을 때 모양 사용자 확인**, 전체 테스트, `docs/progress.md`·`CLAUDE.md` 갱신
