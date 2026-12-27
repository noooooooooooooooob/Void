"""광란의 피 꼬챙이 그림을 만든다 (2026-12-28).
blood_spear.png  : 96x96 칸, 12열 18줄
  0줄 = 뭉침 5장 (핏덩어리가 커지며 출렁임, 각도 공통)
  1~17줄 = 각도 0~64도, 4도 간격 (오른쪽 아래로 기움). 늘어남 3 · 굳는 반짝임 1 · 완성 1 · 빛 훑기 2 · 깨짐 5
64px 격자에 그린 뒤 nearest 2배. 돌리거나 늘리면 픽셀이 깨지므로 각도를 미리 그려 둔다.
실행: python make_blood_spear.py <나갈 폴더>
"""
import sys, math, random
from PIL import Image
OUTDIR = sys.argv[1]
W, H, R, D, K, O = (255,248,245,255), (255,127,131,255), (255,36,57,255), (182,40,51,255), (116,24,38,255), (58,8,20,255)
S = 48; C = S/2
ANGLES = tuple(range(0, 65, 4))

def outline(px, w, h):
    for (x, y) in list(px):
        for a, b in ((1,0), (-1,0), (0,1), (0,-1)):
            q = (x+a, y+b)
            if q not in px and 0 <= q[0] < w and 0 <= q[1] < h: px[q] = O
    return px

def blob(r, ph):
    """출렁이는 핏덩어리. 왼쪽 위가 밝다"""
    px = {}
    for y in range(S):
        for x in range(S):
            dx, dy = x+.5-C, y+.5-C; a = math.atan2(dy, dx); d = math.hypot(dx, dy)
            q = r*(1+.16*math.sin(a*3+ph)+.10*math.sin(a*2-ph*1.7))
            if d <= q:
                l = (-dx-dy)/max(r, 1)
                px[(x, y)] = R if l > .15 else D if l > -.75 else K
    if r >= 3:
        x, y = int(C-r*.45), int(C-r*.45); px[(x, y)] = W; px[(x+1, y)] = H
    return outline(px, S, S)

def spear(ang, front, back, width, wet=False, white=False, sweep=None):
    """결정 창. front·back = 가운데에서 앞끝·뒤끝까지, width = 가장 굵은 곳의 반. 면 4개로 나눠 깎인 느낌을 낸다"""
    c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang)); px = {}
    for y in range(S):
        for x in range(S):
            dx, dy = x-C, y-C; u, v = dx*c+dy*s, -dx*s+dy*c
            if not -back <= u <= front: continue
            m = -2.5                                    # 가장 굵은 자리 (조금 뒤쪽)
            t = (front-u)/(front-m) if u > m else (u+back)/(m+back)
            hw = width*(t**.75 if wet else t)
            if abs(v) > max(hw, .5): continue
            if white: col = W
            elif wet: col = R if v < -hw*.2 else D
            elif u > m: col = (W if u < 5 else H) if -1.0 < v <= -.1 and u < front*.6 else R if v < .4 else D if hw < 1.3 else K
            else: col = R if v < -.6 else D if v < .5 else K
            if sweep is not None and not white and abs(u-v*1.2-sweep) < 1.7: col = W
            px[(x, y)] = col
    return outline(px, S, S)

def shatter(ang, k, seed=5):
    """깨짐: 큰 결정 조각 6개가 벌어지고 잔 핏방울이 떨어진다. k = 1~5"""
    rng = random.Random(seed); c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang)); px = {}; dots = {}
    for i in range(6):
        u = -10+i*5; side = 1 if i % 2 else -1; vx, vy = rng.uniform(-1.3, .3), side*rng.uniform(.8, 1.6)-.3
        x, y = C+u*c+vx*k*1.6, C+u*s+vy*k*1.6+.25*k*k; L = (2.9, 2.5, 1.9, 1.3, 0)[k-1]; t = rng.uniform(0, 3.14)
        for b in range(-5, 6):
            for a in range(-5, 6):
                p, q = a*math.cos(t)+b*math.sin(t), -a*math.sin(t)+b*math.cos(t)
                if L and abs(p)/L+abs(q)/(L*.55) <= 1:      # 비스듬한 마름모 조각
                    z = (int(x)+a, int(y)+b)
                    if 0 <= z[0] < S and 0 <= z[1] < S: px[z] = W if k == 1 and q < 0 else R if q < .3 else D
    for i in range(18):
        u = rng.uniform(-11, 18); vx, vy = rng.uniform(-2, 1.6), rng.uniform(-2.2, 1.2)
        x, y = int(C+u*c+vx*k*1.4), int(C+u*s+vy*k*1.4+.3*k*k)
        if k == 5 and i % 2: continue
        for b in range(2 if i % 3 == 0 and k < 5 else 1):
            if 0 <= x < S and 0 <= y+b < S: dots[(x, y+b)] = R if k < 4 else D
    return {**dots, **outline(px, S, S)}

def save(name, w, h, rows):
    s = Image.new("RGBA", (w*max(map(len, rows)), h*len(rows)))
    for j, row in enumerate(rows):
        for i, px in enumerate(row):
            for (x, y), v in px.items(): s.putpixel((i*w+x, j*h+y), v)
    s.resize((s.width*2, s.height*2), 0).save(f"{OUTDIR}/{name}.png")

rows = [[blob(r, p) for r, p in ((1.2, 0), (2.0, 1.4), (2.7, 2.9), (3.2, 4.3), (3.5, 5.7))]]
for a in ANGLES:
    rows.append([spear(a, 8, 6, 2.8, wet=True), spear(a, 14, 9, 2.2, wet=True), spear(a, 19, 11, 1.8, wet=True),
        spear(a, 21, 12, 1.7, white=True), spear(a, 21, 12, 1.7), spear(a, 21, 12, 1.7, sweep=-3), spear(a, 21, 12, 1.7, sweep=7)]
        + [shatter(a, k) for k in range(1, 6)])
save("blood_spear", S, S, rows)
