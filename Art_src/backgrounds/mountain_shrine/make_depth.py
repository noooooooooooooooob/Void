"""산 신사 뎁스맵을 만든다: 석등을 선 자리의 바닥 거리로 물리고, 바닥은 안쪽으로 갈수록 더 멀게 편다.

프로젝트 폴더에서: python Art_src/backgrounds/mountain_shrine/make_depth.py
입력: shrine_garden_near_depth.png (받은 뎁스맵, 밝을수록 가까움) + 4_terrace_casters.png (석등·바닥 구분.
      make_cloth_and_shadow.py 가 만든다). 둘 중 하나를 바꾸면 다시 돌린다
결과: 4_terrace_depth.png
"""
import numpy as np
from PIL import Image

D = "Art/backgrounds/battle/"
P = D + "mountain_shrine/mountain_shrine_4_terrace"
FLOOR_AT_LANTERN = 166  # 석등이 선 줄의 바닥 밝기
FOG_FREE = 217          # 이 밝기부터 안개가 없다 (재질 near_depth 0.85)
RECEDE = 40             # 바닥 안쪽 끝을 더 멀게 하는 양 (사용자 결정)

depth = np.array(Image.open(D + "shrine_garden_near_depth.png").convert("L")).astype(int)
casters = np.array(Image.open(P + "_casters.png").convert("RGB")).astype(int)
H, W = depth.shape
y, x = np.mgrid[:H, :W]

# 1. 받은 뎁스맵에서 석등(216~245)과 그 뒤 난간·바위·나무(150~215)는 발밑 바닥(166)보다 가깝게 되어 있다
floor = casters.sum(2) > 700
lantern = (casters[..., 2] > 127) & ~floor
window = (depth < 150) & (y > 140) & (y < 152) & (((x > 38) & (x < 54)) | ((x > 594) & (x < 608)))
lantern |= window  # 석등 창문 구멍도 석등으로
behind = ~floor & ~lantern & (depth > 150) & (y < 205)
out = depth.copy()
out[behind] = 150 + np.round((depth[behind] - 150) * 14 / 60).astype(int).clip(0, 14)  # 순서는 두고 석등 뒤로
out[lantern] = FLOOR_AT_LANTERN + 2

# 2. 앞뒤 순서가 안 바뀌게 전체를 다시 편다. 가까운 바닥은 그대로
out = np.interp(out, [0, FLOOR_AT_LANTERN, FOG_FREE, 255], [0, FLOOR_AT_LANTERN - RECEDE, FOG_FREE, 255])
Image.fromarray(np.round(out).astype(np.uint8)).save(P + "_depth.png")
