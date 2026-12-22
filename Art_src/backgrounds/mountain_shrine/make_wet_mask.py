"""산 신사 테라스의 젖은 바닥 마스크를 만든다 (설계 docs/superpowers/specs/2026-12-22-wet-floor-reflection-design.md).

프로젝트 폴더에서 실행: python Art_src/backgrounds/mountain_shrine/make_wet_mask.py
결과: mountain_shrine_4_terrace_wet.png (테라스와 같은 640×360 격자, WetFloor 가 씀)
- R = 웅덩이 (0/255)
- G = 비가 오면 비치는 돌 (0/255). 이끼·낙엽·돌 틈은 0
- B = 뒤집는 기준선 y (픽셀 값 그대로)
테라스 그림이 바뀌면 PUDDLE_COLORS·AXES 를 맞춰 다시 만든다.
"""
import numpy as np
from PIL import Image
from scipy import ndimage

BASE = "Art/backgrounds/battle/mountain_shrine/mountain_shrine_4_terrace"
# 웅덩이에 쓰인 색 (물·하늘 반사·석등 반사)
PUDDLE_COLORS = ["8f8ea6", "a3a6c1", "b0b3cc", "c8cce0", "e6e9f5", "736770", "585157", "f6c772", "e2b875", "fff0c4"]
# 웅덩이마다 비칠 것을 고르는 기준선: 안쪽 칸 (x, y) → 기준선 y
AXES = {(120, 211): 185, (600, 275): 214, (150, 322): 205}
STONE_AXIS = 197   # 돌바닥 기준선 (난간 아래)
FLOOR_TOP = 200    # 이 줄부터 돌바닥

rgb = np.array(Image.open(BASE + ".png").convert("RGB")).astype(int)
h, w = rgb.shape[:2]

# 1. 웅덩이: 색으로 고르고 작은 틈을 메운 뒤, AXES 의 칸이 든 덩어리만
hit = np.zeros((h, w), bool)
for c in PUDDLE_COLORS:
    hit |= (rgb == [int(c[i:i + 2], 16) for i in (0, 2, 4)]).all(axis=2)
hit[:190] = False
labels, _ = ndimage.label(ndimage.binary_fill_holes(ndimage.binary_closing(hit, iterations=2)))

out = np.zeros((h, w, 3), np.uint8)
out[..., 2] = STONE_AXIS
puddle = np.zeros((h, w), bool)
for (x, y), axis in AXES.items():
    assert labels[y, x], f"웅덩이가 없음: {(x, y)}"
    blob = labels == labels[y, x]
    puddle |= blob
    out[blob, 2] = axis
out[puddle, 0] = 255

# 2. 돌: 색이 옅고(이끼·낙엽 아님) 너무 어둡지 않은(돌 틈 아님) 칸
stone = (rgb.max(axis=2) - rgb.min(axis=2) < 45) & (rgb.mean(axis=2) > 75) & ~puddle
stone[:FLOOR_TOP] = False
out[stone, 1] = 255

Image.fromarray(out).save(BASE + "_wet.png")
print("웅덩이", puddle.sum(), "돌", stone.sum())
