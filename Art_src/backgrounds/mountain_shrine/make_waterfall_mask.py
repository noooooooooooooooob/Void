"""산 신사 먼 산 그림에서 폭포 자리만 뽑는다 (설계 docs/superpowers/specs/2026-12-24-waterfall-design.md).

사용: 프로젝트 폴더에서 python Art_src/backgrounds/mountain_shrine/make_waterfall_mask.py
나가는 그림: mountain_shrine_2_peaks_falls.png — R = 폭포(255), G = 빠르기 (가까운 폭포일수록 큼). 먼 산 그림을 바꾸면 다시 돌린다
"""
from PIL import Image

ART = "Art/backgrounds/battle/mountain_shrine/mountain_shrine_2_peaks"
# 폭포마다 (왼쪽, 위, 오른쪽, 아래), 물이 시작되는 한 칸, 빠르기 (0~255)
FALLS = [((191, 105, 206, 143), (196, 110), 170), ((242, 162, 254, 197), (247, 168), 255),
         ((285, 124, 294, 161), (289, 130), 220), ((296, 124, 303, 160), (298, 130), 220),
         ((347, 95, 355, 125), (351, 100), 150), ((388, 120, 395, 141), (391, 125), 150),
         ((458, 148, 465, 169), (460, 152), 190), ((612, 146, 621, 158), (615, 152), 190),
         ((48, 130, 55, 147), (51, 135), 170)]

src = Image.open(ART + ".png").convert("RGBA").load()
out = Image.new("RGB", (640, 360))
px = out.load()


def is_water(x, y):
    """푸른 기가 도는 밝은 색 = 물 (바위는 붉은 기, 나무는 초록)"""
    r, g, b, a = src[x, y]
    return a == 255 and b - r >= 8 and g >= r and r + g + b > 480


for (left, top, right, bottom), start, speed in FALLS:
    # 시작 칸에서 이어진 물만 (옆의 구름·바위 얼룩은 빼고)
    todo, seen = [start], set()
    while todo:
        x, y = todo.pop()
        if (x, y) in seen or not (left <= x < right and top <= y < bottom) or not is_water(x, y):
            continue
        seen.add((x, y))
        todo += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    assert len(seen) > 30, ("폭포를 못 찾음", start, len(seen))
    for p in seen:
        px[p] = (255, speed, 0)
    print(start, len(seen), "칸")
out.save(ART + "_falls.png")
