# 빗소리·천둥소리

## 결정
- 소리 파일은 **합성** (`Art_src/audio/make_weather_sounds.py`). PixelLab 은 지금 요금제에서 소리를 못 만듦. 마음에 드는 녹음이 생기면 `Audio/weather/` 파일만 바꾼다
- 음량은 설정 창의 효과음 음량(`StageRun.sound.effects`)을 따른다

## 빗소리 (`Rain/Sound`)
- 비가 오는 동안 이어짐. 세기의 제곱근에 비례 (약한 비도 들리고 폭우는 크게), 2초에 걸쳐 커지고 작아짐. 비가 0 이면 멈춤
- 기본 크기 `Rain.sound_volume` (dB)

## 천둥 (`Lightning/Thunder`)
- 번개가 친 뒤 0.5~2.5초에 울림. 빨리 울리면 가까운 천둥(크게), 늦으면 먼 천둥(작게)
- 비가 그치면 아직 안 울린 천둥은 취소, 이미 울리는 것은 끝까지. 설정에서 화면 번쩍임을 끄면 번개가 안 치므로 천둥도 없음
- 기본 크기 `Lightning.thunder_volume` (dB)

에디터에서는 소리를 내지 않는다. 테스트 `tests/backgrounds/test_weather_sound.gd`
