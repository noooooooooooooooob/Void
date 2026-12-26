# 산 신사 석등 유닛 그림자 (`LanternShadow`)

밤에 석등 불빛을 받은 유닛의 그림자가 석등 반대쪽 바닥으로 생긴다.

## 사용자 결정
- 진하기 0.7
- 앞 전경 단풍 가지는 만들어 보고 뺌 (2026-12-24). 앞 전경은 다시 넣지 않는다

## 방식
- 가까울수록 진하고 짧고, 멀수록 옅고 길다. 낮에는 없음. 석등 일렁임을 따라 진하기가 조금 변함
- 석등이 둘이라 유닛마다 그림자도 둘 (`lamp_index` 0·1). 가장 가까운 하나만 쓰면 가운데를 지날 때 방향이 튄다
- 물품마다 `MoodLight.unit_shadow`(진하기, 부품 기본 0 = 없음)·`unit_shadow_range`(px)
- 해·달 그림자(`GroundShadow`)와 그림 복사 부분은 `SpriteShadow` 로 같이 쓴다. 전투 유닛과 연출 Actor 둘 다에 붙는다

테스트 `tests/backgrounds/test_lantern_shadow.gd`
