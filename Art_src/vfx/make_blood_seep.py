"""홍연 사혈: 튀었다가 손으로 돌아오는 피 (Art/vfx/blood_seep.png). 저장소 맨 위에서 python Art_src/vfx/make_blood_seep.py
48x48 논리 픽셀을 2배로 키워 가로 15장, 30fps. 가운데 = 움켜쥔 손. 꼬리가 가는 줄기가 튀어 나갔다가 휘어 돌아온다."""
import math
from PIL import Image
from stream_brush import stroke
N, C, COUNT = 48, 23.5, 15
PAL = [(62, 10, 26, 255), (116, 24, 38, 255), (182, 40, 51, 255), (238, 60, 70, 255)]
# 각도(도), 가장 멀리 간 거리, 굵기, 늦게 출발하는 정도
DROPS = [(-165, 14, .6, .0), (-120, 19, .9, .05), (-86, 16, .6, .1), (-54, 20, .9, .0), (-14, 15, .6, .08), (28, 18, .9, .04), (100, 14, .6, .1), (155, 18, .6, .03)]


def at(d, u):
    """u 0 → 1 동안 나갔다가 휘어 돌아오는 자리"""
    ang, far, _, _ = d
    out = math.sin(math.pi * min(max(u, 0), 1) ** .7)
    a = math.radians(ang + 75 * max(0, u - .35))
    return C + math.cos(a) * (3 + far * out), C + math.sin(a) * (3 + far * out)


sheet = Image.new("RGBA", (N * 2 * COUNT, N * 2))
for f in range(COUNT):
    im = Image.new("RGBA", (N, N))
    for d in DROPS:
        u = ((f + .6) / COUNT - d[3]) / .86
        if 0 < u < 1:
            pts = [at(d, u - k * .034) for k in range(12) if u - k * .034 >= 0]
            if len(pts) > 1:
                stroke(im, pts, d[2] * (1 if u < .75 else .75), PAL, 3 if u < .8 else 2)
    sheet.paste(im.resize((N * 2, N * 2), 0), (f * N * 2, 0))
sheet.save("Art/vfx/blood_seep.png")
