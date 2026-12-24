"""산 신사 앞마당 그림에서 깃발 3개·토리이의 회색 천·나무에 걸린 붉은 줄·토리이 밧줄의 술을 떼고, 바닥 그림자를 드리울 물체 모양을 만든다.

프로젝트 폴더에서: python Art_src/backgrounds/mountain_shrine/make_cloth_and_shadow.py
앞마당 그림(4_terrace)이나 뎁스맵을 바꾸면 다시 돌린다. 결과 3장:
- 4_terrace_no_cloth.png : 천을 뗀 앞마당 (뒤 난간·바위는 옆 픽셀로 메움)
- 4_terrace_cloth.png    : 천만
- 4_terrace_casters.png  : R 나무, G 토리이, B 석등, 노랑(R+G) 울타리, 흰색 = 바닥 (그림자가 깔리는 곳)
"""
import numpy as np
from PIL import Image

D = "Art/backgrounds/battle/"
P = D + "mountain_shrine/mountain_shrine_4_terrace"
art = np.array(Image.open(P + ".png").convert("RGBA"))
depth = np.array(Image.open(D + "shrine_garden_near_depth.png").convert("L")).astype(int)
H, W = depth.shape
y, x = np.mgrid[:H, :W]
solid = art[..., 3] > 0


def box(x0, y0, x1, y1):
    """x0~x1, y0~y1 (끝 포함)"""
    return (x >= x0) & (x <= x1) & (y >= y0) & (y <= y1)


def near(d):
    return abs(depth - d) < 18


# 1. 천: 뒤가 하늘인 곳은 칸 안 전부, 다른 물체와 겹친 곳은 거리(뎁스)나 색으로 가른다
brown = art[..., 0].astype(int) - art[..., 1] > 20  # 회색 난간과 가르기
left = box(105, 85, 120, 143) | (box(105, 144, 120, 157) & near(114)) | box(115, 144, 120, 154)
middle = box(385, 134, 400, 167) | (box(385, 168, 400, 179) & brown)
right = box(611, 38, 629, 137) | (box(611, 138, 629, 142) & near(122)) | box(626, 138, 628, 141) \
    | (box(630, 38, 631, 130) & near(122) & ~box(630, 66, 631, 70) & ~box(630, 120, 631, 124)) \
    | box(630, 117, 630, 119) | box(630, 125, 630, 126)
grey = box(507, 81, 516, 119)
# 나무에 걸린 줄: 가지 아래로 늘어진 부분만 (뒤가 하늘이라 메울 것이 없다). 산 신사 씬 TreeRopes 의 칸과 같다
ropes = box(10, 56, 14, 78) | box(29, 52, 35, 72) | box(57, 18, 64, 40) | box(107, 58, 110, 67) | box(119, 53, 122, 66) \
    | box(129, 53, 141, 82) | box(142, 66, 170, 98) | box(174, 66, 180, 86) | box(186, 66, 189, 76) \
    | box(201, 72, 204, 83) | box(233, 56, 236, 72) | box(244, 54, 248, 77)
# 토리이 밧줄에 늘어진 술과 짧은 끈 (밧줄 몸통은 양 끝이 묶여 있어 안 움직인다). 씬 ToriiTassels 의 칸과 같다
tassels = box(503, 84, 504, 92) | box(519, 90, 522, 101) | box(530, 96, 535, 110) | box(547, 92, 550, 105) \
    | box(558, 82, 562, 101)
cloth = solid & (left | middle | right | grey | ropes | tassels)

# 2. 천을 뗀 앞마당. 천 뒤에 난간·바위가 있던 자리만 메운다
base = art.copy()
base[cloth] = 0
rail = cloth & box(385, 168, 400, 179)
base[rail] = art[y[rail], x[rail] - 22]  # 난간 무늬가 되풀이되는 만큼 왼쪽에서
for yy, xx in np.argwhere(cloth & box(105, 146, 112, 157)):
    row = np.where(~cloth[yy] & solid[yy])[0]
    l, r = row[row < xx], row[row > xx]
    if len(l) and len(r) and r[0] - xx < 6:  # 양쪽이 바위면 바위
        base[yy, xx] = art[yy, r[0]]
only = art.copy()
only[~cloth] = 0

# 3. 그림자를 드리우는 물체와 바닥. 뎁스맵 밝기가 세로 줄과 맞으면 바닥
floor = (depth > 0) & (abs(195 + (depth - 163) * 1.7 - y) < 14) & (y > 187)
obj = (depth > 0) & ~floor & ~cloth
lantern = obj & (depth > 215) & (y > 120) & (y < 204)
tree = obj & ~lantern & (x < 345) & (y < 195) & ~((x >= 121) & (y > 150))
# 울타리: 가운데 난간과 거기 꽂힌 깃대·깃발. 살 사이로 하늘이 보이는 빈틈은 그림자에도 빈틈으로 남는다
fence = (solid & ~floor & ~lantern & ~tree & box(121, 124, 455, 190)) | (obj & (depth < 100) & box(456, 150, 461, 190))
torii = obj & ~lantern & ~fence & (x > 455) & (y < 200)
casters = np.dstack([tree | fence | floor, torii | fence | floor, lantern | floor]).astype(np.uint8) * 255

Image.fromarray(base).save(P + "_no_cloth.png")
Image.fromarray(only).save(P + "_cloth.png")
Image.fromarray(casters).save(P + "_casters.png")
