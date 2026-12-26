"""난간 너머 구름 그림 한 장에서 좌우가 이어지는 띠 세 겹과 구름용 뎁스맵을 만든다 (설계 docs/superpowers/specs/2026-12-24-cloud-drift-design.md).

사용: 프로젝트 폴더에서 python Art_src/backgrounds/mountain_shrine/make_cloud_strip.py
구름 그림·먼 산 그림·뎁스맵·폭포 그림을 바꾸면 다시 돌린다. 결과 4장:
- 3_clouds_far.png   : 먼 겹 (중간 산 뒤). 가장 작고 명암이 약하다
- 3_clouds_mid.png   : 가운데 겹 (가까운 산 뒤)
- 3_clouds_strip.png : 앞 겹 (모든 산 앞)
- 3_clouds_depth.png : 먼 산 뎁스맵에서 폭포를 옆 절벽 거리로 고친 것 (원래 것은 폭포가 절벽보다 가까워 구름을 뚫고 나온다)
"""
import numpy as np
from PIL import Image, ImageFilter

P = "Art/backgrounds/battle/mountain_shrine/mountain_shrine_"
W, H = 640, 360
RAIL = 170  # 난간 윗대의 줄. 이 아래(살 사이)는 빈틈없이 구름이어야 한다
src = Image.open(P + "3_clouds.png").convert("RGBA")


def strip(im, places):
    """그림을 자리마다 (왼쪽 x, 맨 위 y) 놓은 띠. 끝을 넘은 부분은 반대쪽에서 이어진다"""
    out = Image.new("RGBA", (W, H))
    for x, y in places:
        for turn in (-W, 0, W):
            layer = Image.new("RGBA", (W, H))
            layer.paste(im, (x + turn, y))
            out.alpha_composite(layer)
    return out


def small(im, k):
    """k 배로 줄이고 색을 10개로 줄인다. 픽셀 한 칸의 크기는 다른 그림과 같다"""
    im = im.crop(im.getbbox())
    size = (round(im.width * k), round(im.height * k))
    a = np.array(im).astype(float)
    a[..., :3] *= a[..., 3:] / 255  # 투명한 곳의 색이 가장자리에 섞이지 않게
    a = np.dstack([np.array(Image.fromarray(a[..., c].astype(np.float32)).resize(size, Image.BOX)) for c in range(4)])
    rgb = (a[..., :3] / np.maximum(a[..., 3:] / 255, 1e-3)).clip(0, 255).astype(np.uint8)
    rgb = np.array(Image.fromarray(rgb).quantize(10, dither=Image.Dither.NONE).convert("RGB"))
    return Image.fromarray(np.dstack([rgb, (a[..., 3] >= 128).astype(np.uint8) * 255]))


def flat(im, k):
    """명암을 k 만큼 줄인다 (멀수록 흐릿하게). 공기 색은 셰이더가 시간대에 맞춰 섞는다"""
    a = np.array(im).astype(float)
    a[..., :3] = a[..., :3] * (1 - k) + a[a[..., 3] > 0][:, :3].mean(0) * k
    return Image.fromarray(a.round().astype(np.uint8))


# 1. 먼 겹과 가운데 겹
flat(strip(small(src, 0.5), [(10, 72), (330, 80)]), 0.45).save(P + "3_clouds_far.png")
flat(strip(small(src, 0.62), [(260, 100), (-60, 106)]), 0.3).save(P + "3_clouds_mid.png")

# 2. 앞 겹. 난간 살 사이의 빈틈은 원래 크기 구름으로 메운다 (메운 자리의 금은 난간 윗대가 가린다)
front = np.array(strip(small(src, 0.8), [(330, 128), (-30, 122), (560, 134)]))
fill = np.array(strip(src, [(384, 58), (368, 40), (80, 40), (480, 40), (200, 40), (560, 46), (320, 66), (0, 60)]))
hole = front[..., 3] == 0
hole[:RAIL] = False
front[hole] = fill[hole]
flat(Image.fromarray(front), 0.2).save(P + "3_clouds_strip.png")

# 3. 구름용 뎁스맵: 폭포와 그 둘레를 같은 줄 양옆 절벽 중 먼 쪽 거리로 바꾸고, 점처럼 튀는 칸을 없앤다
depth = np.array(Image.open(P + "2_peaks_depth.png").convert("L"))
falls = np.array(Image.open(P + "2_peaks_falls.png").convert("RGB"))[..., 0] > 0
falls = np.array(Image.fromarray(falls.astype(np.uint8) * 255).filter(ImageFilter.MaxFilter(7))) > 0
fixed = depth.copy()
for y in range(H):
    rock = np.nonzero(~falls[y])[0]
    for x in np.nonzero(falls[y])[0]:
        sides = [depth[y, s[i]] for s, i in ((rock[rock < x], -1), (rock[rock > x], 0)) if len(s)]
        sides = [v for v in sides if v > 0]
        if sides:
            fixed[y, x] = min(depth[y, x], min(sides))
Image.fromarray(fixed).filter(ImageFilter.MedianFilter(3)).save(P + "3_clouds_depth.png")
