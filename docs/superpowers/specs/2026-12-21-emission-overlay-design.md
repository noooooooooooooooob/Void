# 발광(Emission) 겹침 그림 설계 (2026-12-21)

## 왜
전투 배경은 분위기 조명(`battle_mood`)·등불(`lantern_light`)로 어둡다. 홍연의 머리 줄기·넥타이·소매·금장식은 어둠 속에서도 원래 색으로 빛나 보여야 한다. Aseprite 에서 `Emission` 그룹(Emit_Hair·Tie·Cuffs·Gold)을 이미 만들었다.

## 목표 / 비목표
- 목표: 발광 그림이 조명을 무시하고 원래 색으로 보인다. 유닛 박스·카드 연출·에디터 연출 미리보기 세 곳 모두
- 목표: 본체 그림의 동작·프레임·좌우 반전·기준점을 그대로 따라간다
- 비목표: 잔상(Afterimage)·번짐(Smear)에 발광 넣기, 빛 번짐(bloom), 발광 세기 애니메이션
- 반목표: 발광이 본체와 한 프레임이라도 어긋나 보이는 것

## 방법 (검토한 것)
- **겹친 스프라이트 (채택, 사용자 선택)**: 본체 그림의 자식 AnimatedSprite2D 가 조명 무시로 발광 그림을 그린다
- 셰이더로 합치기: 캔버스 셰이더 결과는 조명에 곱해져서 "조명 무시" 부분을 만들 수 없음 → 제외
- 발광 그림을 이름 규칙(`<그림>_emission.png`)으로 자동 찾기: 리소스가 안 보이는 마법이라 에디터 우선 원칙과 안 맞음 → 제외

## 설계
- 데이터: `UnitData.battle_emission_frames: SpriteFrames` (없어도 됨). 동작 이름·장 수·길이는 `battle_frames` 와 같게, 그림만 발광 시트
- 홍연: `Art/characters/hongyeon/idle/hongyeon_idle_emission.png` (512×128, 64px 그림 2배) → `entities/units/hongyeon_emission_frames.tres` (idle 8장, attack·harqui·mark 는 본체처럼 idle 첫 장)
- 노드: `EmissionOverlay` (AnimatedSprite2D, 씬 `Scenes/ui/battle_screen/emission_overlay.tscn`, 스크립트 `Scripts/ui/emission_overlay.gd`)
  - 본체 그림의 자식 → 위치·크기·modulate·보이기를 부모에게서 물려받음
  - 매 프레임(그리고 부모 frame_changed·animation_changed 때) 부모의 animation·frame·frame_progress·flip_h·flip_v·offset·centered·texture_filter 를 복사
  - 자기 sprite_frames 에 그 동작이 없거나 비면 숨김
  - 재질: `CanvasItemMaterial` light_mode = UNSHADED, blend = MIX (내 판단: 밝은 조명에서 Add 는 원래 색보다 하얗게 날아감). `use_parent_material` 끔
  - 세기: `strength` (0~1, self_modulate 알파). 기본 1
- 붙는 곳
  - `unit_token`: `Sprite` 자식. `_setup_sprite` 에서 유닛의 `battle_emission_frames` 를 넣음
  - `card_performance`: `%Actor` 자식. `play(frames, emission_frames = null)`, `performance_queue` 가 행위자의 발광 그림을 넘김. 연출 씬 3개(hongyeon_attack·harqui·mark)의 Actor 에 노드 추가
  - `stage_view` (에디터 미리보기): 행위자·아군 그림에 같은 노드

## 빌더에게 맡김
- 복사 시점(_process vs 신호)의 세부, 테스트 구성
