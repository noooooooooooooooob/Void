"""먼 산 누각의 창문 불빛 지도를 만든다 (설계 docs/superpowers/specs/2026-12-25-shrine-night-windows-and-ambience-design.md).

사용: 프로젝트 폴더에서 python Art_src/backgrounds/mountain_shrine/make_peak_windows.py
먼 산 그림이나 뎁스맵을 바꾸면 다시 돌린다. 결과 2_peaks_windows.png 의 채널:
- R = 창문의 밝기 (멀수록 어둡다), G = 켜지는 순서 (0 = 가장 먼저), B = 창문 둘레의 번지는 빛
"""
import numpy as np
from PIL import Image
from scipy import ndimage as nd

P = "Art/backgrounds/battle/mountain_shrine/mountain_shrine_"
img = np.array(Image.open(P + "2_peaks.png").convert("RGBA")).astype(int)
depth = np.array(Image.open(P + "2_peaks_depth.png").convert("L")) / 255
r, g, b, a = (img[..., i] for i in range(4))
rng = np.random.default_rng(3)

# 1. 창문 찾기: 붉은 벽 옆의 노란 칸(그림에서 이미 불 켜진 창)과 종이 창
wall = nd.binary_dilation((r - g > 45) & (a > 0) & (r > 90), iterations=2)
lit = (r > 195) & (g > 170) & (r - b > 45) & wall
paper = (r > 150) & (r - b > 8) & (r - b <= 45) & (r - g < 40) & (g > 130) & wall & ~lit


def windows(mask, share):
    """mask 에서 창문만 한 덩어리를 share 비율만큼 고른다"""
    label, _ = nd.label(mask)
    out = []
    for i, s in enumerate(nd.find_objects(label), 1):
        high, wide = s[0].stop - s[0].start, s[1].stop - s[1].start
        if wide <= 4 and high >= 2 and rng.random() < share:
            out.append(label == i)
    return out


# 2. 노란 창은 모두 먼저 켜지고, 종이 창은 절반쯤만 나중에 켜진다
chosen = [(m, 0.0, 0.55) for m in windows(lit, 1.0)] + [(m, 0.45, 1.0) for m in windows(paper, 0.45)]
core = np.zeros(r.shape)
owner = np.zeros(r.shape, int)
order = [0.0]
for i, (m, first, last) in enumerate(chosen, 1):
    core[m] = 0.45 + 0.55 * depth[m].mean()
    owner[m] = i
    order.append(rng.uniform(first, last))

# 3. 번지는 빛은 가장 가까운 창문과 같이 켜진다
_, (ny, nx) = nd.distance_transform_edt(owner == 0, return_indices=True)
source = np.zeros(r.shape)
for m, _, _ in chosen:
    source[m] = core[m] / np.sqrt(m.sum())  # 작은 창문의 빛도 너무 약해지지 않게
near, wide = (nd.gaussian_filter(source, size) for size in (1.3, 4.5))
halo = 0.45 * near / near.max() + 0.55 * wide / wide.max()  # 창문 바로 둘레 + 넓게 퍼지는 빛
out = np.dstack([core, np.array(order)[owner[ny, nx]], halo / halo.max()])
Image.fromarray((out * 255).astype(np.uint8)).save(P + "2_peaks_windows.png")
print("창문", len(chosen), "곳")
