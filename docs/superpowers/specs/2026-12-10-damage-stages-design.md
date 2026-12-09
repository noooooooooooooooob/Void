# 피해 계산 단계 이름 붙이기 — 설계 (2026-12-10)

노션 「Slay the Spire 2 구조 분석」 6절 3번 (StS2 의 Modify 단계: Additive → Multiplicative → Cap). 사용자 선택 2026-12-10: **A (이름만 붙이기) + 손패 숫자 수정**.

## 왜
피해 계산이 `DamageEffect` 와 `Battle.apply_damage` 에 흩어져 있어 새 규칙을 어디에 넣을지 코드에서 안 보였다.

## 무엇
- 새 `DamageCalc` (`Scripts/battle/damage_calc.gd`, static): 단계 enum `Stage` + 순서 `ORDER` + 단계마다 함수.
  ① BASE 공격 × % / 고정 → ② CARD_BONUS 들끓는 피 → ③ MULTIPLIER → ④ CRIT → ⑤ ROUND 내림·최소 1 → ⑥ GUARD 대신 맞기 → ⑦ PERCENT 주는·받는 % → ⑧ FINAL_BONUS 피 터뜨리기 → ⑨ BLOCK
- ①~⑤ 는 `DamageEffect`, ⑥~⑨ 는 `Battle.apply_damage` 가 이 함수들을 순서대로 부른다. 계산 결과는 그대로.
- 동작 변경 하나: 손패 피해 숫자(`DamageEffect.preview_amount`)에 ②(들끓는 피)를 넣는다 — 전엔 실제 피해만 올랐다.

## 비범위 (B 안)
상태가 데이터로 단계를 고르는 구조(Additive/Multiplicative/Cap 훅)는 필요한 카드가 생길 때.
