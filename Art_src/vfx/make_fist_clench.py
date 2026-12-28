"""홍연 덧난 상처: 주먹 쥐는 이펙트 그림 (Art/vfx/fist_clench.png). 저장소 맨 위에서 python Art_src/vfx/make_fist_clench.py
48x48 논리 픽셀을 2배로 키워 가로 8장. 30fps 기준 0~3 = 꼬리가 가는 붉은 줄기가 적 쪽(오른쪽)에서 휘어 손안으로 빨려 듦, 4 = 쥐는 순간 번쩍, 5~7 = 튀며 사라짐."""
import math
from PIL import Image
from stream_brush import stroke
N, C = 48, 23.5
DARK, DEEP, RED, HOT, WHITE = (62, 10, 26, 255), (158, 24, 42, 255), (238, 60, 70, 255), (255, 150, 130, 255), (255, 236, 224, 255)
ANG = [-74, -47, -26, -7, 13, 33, 57, 82]        # 빨려 드는 줄기 각도 (적이 있는 오른쪽 반만, 고르지 않게)
FAR = [21, 17, 20, 16, 21, 18, 20, 17]           # 시작 거리


def ray(im, ang, r0, r1, col, w=1):
    """중심에서 r0~r1 거리의 선. w = 굵기(px)"""
    a = math.radians(ang)
    for s in range(int(abs(r1 - r0) * 3) + 1):
        r = min(r0, r1) + s / 3
        for k in range(w):
            x, y = C + math.cos(a) * r - math.sin(a) * (k - (w - 1) / 2), C - math.sin(a) * r - math.cos(a) * (k - (w - 1) / 2)
            if 1 <= round(x) < N - 1 and 1 <= round(y) < N - 1:
                im.putpixel((round(x), round(y)), col)


def disc(im, r, col):
    for y in range(N):
        for x in range(N):
            if (x - C) ** 2 + (y - C) ** 2 <= r * r:
                im.putpixel((x, y), col)


def outline(im):
    """어두운 1픽셀 외곽선 (캐릭터 그림체와 맞춤)"""
    src = im.copy()
    for y in range(N):
        for x in range(N):
            if not src.getpixel((x, y))[3] and any(0 <= x + a < N and 0 <= y + b < N and src.getpixel((x + a, y + b))[3] for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                im.putpixel((x, y), DARK)


frames = []
for f in range(8):
    im = Image.new("RGBA", (N, N))
    if f < 4:                                      # 빨려 듦: 갈수록 가까이. 앞은 밝고 꼬리는 어둡게
        for i, (a, far) in enumerate(zip(ANG, FAR)):
            # 꼬리가 가는 줄기가 휘어 들어온다 (2026-12-28, 각성 연출과 같은 모양)
            t, pts = (f + 1 + (i % 3) * .35) / 4.7, []
            for k in range(14):
                u = t - .62 * k / 13
                r, th = far + 1 - (far - 4) * max(0, u) ** 1.3 - min(0, u) * 9, math.radians(a + (1 - u) * 58)
                if r > 23:
                    break
                pts.append((C + math.cos(th) * r, C - math.sin(th) * r))
            if len(pts) > 2:
                stroke(im, pts, (.9, .6, .6)[i % 3], [DARK, DEEP, RED, HOT], 3 if f >= 1 else 2)
    elif f == 4:                                   # 쥐는 순간: 작고 날카로운 섬광 (긴 가시 4 + 짧은 가시 4)
        for a, n in ((8, 20), (98, 15), (188, 12), (278, 15), (50, 10), (140, 8), (232, 8), (322, 10)):
            ray(im, a, 0, n * .55, RED, 3)
            ray(im, a, 0, n, RED)
            ray(im, a, 0, n * .7, WHITE)
        disc(im, 4.6, RED)
        disc(im, 3.6, WHITE)
        outline(im)
    else:                                          # 짧게 튀며 사라짐 (주먹이 보이게 가운데는 비움)
        k = f - 5
        for i, a in enumerate((8, 50, 98, 140, 232, 278, 322)):
            r = (9, 13, 16)[k] + (i % 2) * 2
            ray(im, a, r, r + (5, 3, 1)[k], (RED, RED, DEEP)[k])
            if k == 0:
                ray(im, a, r + 3, r + 5, HOT)
    frames.append(im)
sheet = Image.new("RGBA", (N * 2 * 8, N * 2))
for i, im in enumerate(frames):
    sheet.paste(im.resize((N * 2, N * 2), 0), (i * N * 2, 0))
sheet.save("Art/vfx/fist_clench.png")
