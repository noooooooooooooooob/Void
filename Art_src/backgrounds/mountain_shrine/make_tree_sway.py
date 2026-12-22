"""산 신사 앞마당 그림에서 나무 잎을 골라 작은 다발로 나눈 지도를 만든다 (TreeSway 가 씀).

프로젝트 폴더에서: python Art_src/backgrounds/mountain_shrine/make_tree_sway.py
앞마당 그림을 바꾸면 make_cloth_and_shadow.py 다음에 다시 돌린다. 결과 4_terrace_leaves.png:
R = 다발마다 다른 무작위 값, G = 다발 가운데의 x (0~360 → 0~255), B = 잎이면 255
"""
import numpy as np
from PIL import Image, ImageFilter

P = "Art/backgrounds/battle/mountain_shrine/mountain_shrine_4_terrace"
art = np.array(Image.open(P + "_no_cloth.png").convert("RGBA")).astype(int)
r, g, b, a = (art[..., i] for i in range(4))
H, W = a.shape
y, x = np.mgrid[:H, :W]
solid = a > 0
tree = (x < 350) & (y < 92)  # 나무가 있는 곳


def grow(m, size):
    return np.array(Image.fromarray((m * 255).astype("uint8")).filter(ImageFilter.MaxFilter(size))) > 127


def shrink(m, size):
    return np.array(Image.fromarray((m * 255).astype("uint8")).filter(ImageFilter.MinFilter(size))) > 127


# 1. 가지·줄기: 갈색. 붉은 줄은 따로
red = solid & (r > 90) & (g < r * 0.6)
wood = solid & tree & (g < r * 0.82) & (r > 42) & ~red
wood &= np.array(Image.fromarray((wood * 255).astype("uint8")).filter(ImageFilter.BoxBlur(1))) > 75  # 외딴 점 빼기
trunk = grow(shrink(wood, 5), 13)  # 굵은 줄기 둘레의 이끼는 잎이 아니다

# 2. 잎: 푸른 픽셀 덩어리와 그 둘레의 어두운 외곽선
green = solid & tree & (g >= r - 2) & (g > b)
green = grow(shrink(green, 3), 3)
leaf = solid & tree & grow(green, 5) & ~wood & ~red & ~trunk
leaf &= ~(grow(wood, 3) & ~green)  # 가지의 외곽선은 가지에 남긴다

# 3. 다발: 5픽셀 안팎의 삐뚤빼뚤한 칸
rng = np.random.default_rng(7)
cells = np.stack(np.meshgrid(np.arange(-1, W // 5 + 2), np.arange(-1, H // 5 + 2)), -1).reshape(-1, 2)
centers = (cells + 0.15 + 0.7 * rng.random(cells.shape)) * 5.0
lucky = rng.integers(0, 256, len(cells))
out = np.zeros((H, W, 3), "uint8")
for yy, xx in np.argwhere(leaf):
    k = ((centers - (xx + 0.5, yy + 0.5)) ** 2).sum(1).argmin()
    out[yy, xx] = lucky[k], np.clip(centers[k, 0] / 360 * 255, 0, 255), 255
Image.fromarray(out).save(P + "_leaves.png")
print("잎", leaf.sum(), "픽셀")
