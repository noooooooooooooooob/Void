# 산 신사 먼 산의 폭포 흐름

## 목적
뒷배경이 멈춘 그림으로 보이지 않게, 먼 산의 폭포가 아래로 흐른다.

## 방식
- 폭포 자리 지도 `mountain_shrine_2_peaks_falls.png` (`make_waterfall_mask.py`): R 폭포, G 빠르기 (가까운 폭포가 빠름)
- 먼 산 재질 `mood_haze.gdshader` 가 그 자리 안에서만 밝은 줄·어두운 줄을 그림 픽셀 한 칸씩 내린다. 물 그림 자체는 그대로 두므로 (밀거나 휘지 않으므로) 찢어지지 않고 폭포 모양도 안 바뀐다
- 공기원근의 흐림·먼 산 묻힘이 줄에도 같이 걸려 멀리 있는 물로 보인다
- `fall_strength`(줄의 진하기, 기본 0 = 안 흐름)·`fall_speed`(가장 빠른 폭포의 초당 칸)는 `Peaks` 재질에서 정한다

테스트 `tests/backgrounds/test_waterfall.gd`
