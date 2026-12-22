# 산 신사 나무 흔들림 (TreeSway)

## 목적
앞마당 그림에 그려진 큰 나무가 바람이 불 때마다 살짝 흔들리게 한다.

## 사용자 결정
- 가지와 잎은 다르게 움직인다. 잎이 가지에서 떨어지면 안 된다
- 깃발처럼 물결치면 안 된다. 가지는 **바람이 불 때마다 살짝씩** (끝이 1픽셀쯤, `branch` 1.5)

## 방식
- **가지**: 줄기에 붙은 자리(150, 60)를 축으로 통째로 한꺼번에 돈다. 바람 한 번 = 0.5초쯤 밀렸다가 작게 되돌며 약 4초 안에 멎음. 바람은 3.8초쯤마다, 간격과 세기는 매번 조금 다름
- **잎**: 5픽셀 안팎의 다발이 저마다 다른 세기의 바람에서 1픽셀 까딱인다. 원래 잎을 밑에 두고 그 위에 덮으므로 틈이 안 생긴다. 바람은 오른쪽 → 왼쪽
- 바람 계산은 `TreeSway`(스크립트), 그리기는 바닥 그림 재질 `depth_fog.gdshader`. 식 `tree_sway.gdshaderinc` 를 나무에 걸린 줄(`cloth_sway`)·바닥 그림자(`prop_shadow`)도 같이 써서 함께 움직인다 (`followers`)
- 잎 지도 `mountain_shrine_4_terrace_leaves.png` = `Art_src/backgrounds/mountain_shrine/make_tree_sway.py`. 앞마당 그림을 바꾸면 `make_cloth_and_shadow.py` 다음에 다시 돌린다

## 버린 방식
- 사인 물결 / 바람 무늬로 그림을 휘기 (godotshaders.com "2D Foliage Wind Effect", jess.codes, CC0): 이어진 그림을 휘면 약하게 해도 깃발·물속처럼 보임
- 잎 뭉치를 통째로 밀기: 가지에서 떨어져 보임

## 같이 고친 것
- 줄·깃발의 매단 줄이 화면 픽셀 사이에 걸칠 때(가지가 움직이거나 창 크기가 정수배가 아닐 때) 바닥 그림과의 틈으로 하늘이 비치던 하얀 선: 그 경계에서만 맨 윗줄로 채운다

## 확인
12·16·22시, 비 0.3 화면. 테스트 `tests/backgrounds/test_tree_sway.gd`
