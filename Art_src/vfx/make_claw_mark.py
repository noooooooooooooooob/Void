"""본능의 발톱 자국 그림을 만든다 (2026-12-28).
claw_mark.png  : 128x128 6장  = 긋기 3장 + 남은 자국 3장 (마지막 장으로 멈춰 있다가)
claw_mark_burst.png : 128x128 6장 = 쌓인 자국이 한꺼번에 터지며 사라짐
claw_rip.png   : 144x176 10장 = 마무리, 양손 세로로 내리찢기
64px 격자에 그린 뒤 nearest 2배. 실행: python make_claw_mark.py <나갈 폴더>
"""
import sys, math, random
from PIL import Image
OUT = sys.argv[1]
W, H, R, D, K = (255,248,245,255), (255,127,131,255), (255,36,57,255), (182,40,51,255), (116,24,38,255)

def line(px, w, h, x0, y0, x1, y1, bend, a, b, width, cols):
    """(x0,y0)→(x1,y1) 를 bend 만큼 휜 발톱 줄의 a~b 구간. 가운데가 굵고 끝이 뾰족하다. cols = 심지, 몸, 가장자리"""
    dx, dy = x1-x0, y1-y0; L = math.hypot(dx, dy); nx, ny = -dy/L, dx/L
    n = int(L*3)
    for i in range(n+1):
        t = i/n
        if t < a or t > b: continue
        o = math.sin(math.pi*t)*bend
        cx, cy = x0+dx*t+nx*o, y0+dy*t+ny*o
        u = (t-a)/max(b-a, .001)
        r = width*math.sin(math.pi*min(1, max(0, u*.92+.04)))**.7
        q = int(r)+1
        for yy in range(int(cy)-q, int(cy)+q+1):
            for xx in range(int(cx)-q, int(cx)+q+1):
                d = math.hypot(xx+.5-cx, yy+.5-cy)
                if d <= r and 0 <= xx < w and 0 <= yy < h:
                    c = cols[0] if d < r*.42 else cols[1] if d < r*.78 else cols[2]
                    old = px.get((xx, yy))
                    if old is None or cols.index(c) < old[1]: px[(xx, yy)] = (c, cols.index(c))

def sheet(name, w, h, frames):
    s = Image.new("RGBA", (w*len(frames), h))
    for i, px in enumerate(frames):
        for (x, y), v in px.items(): s.putpixel((i*w+x, y), v[0])
    s.resize((s.width*2, s.height*2), 0).save(f"{OUT}/{name}.png")

# 세 줄: 왼쪽 위 → 오른쪽 아래 (반대 손은 씬에서 좌우 반전)
L3 = [(20,10,46,42,-5), (12,16,42,52,-6), (8,27,32,57,-5)]
def three(a, b, width, cols):
    px = {}
    for k, (x0, y0, x1, y1, bend) in enumerate(L3):
        line(px, 64, 64, x0, y0, x1, y1, bend, a, b, width*(1.15 if k == 1 else .9), cols)
    return px
sheet("claw_mark", 64, 64, [
    three(0, .55, 2.6, (W,W,R)), three(0, 1, 3.0, (W,W,R)), three(.05, 1, 2.6, (W,H,R)),
    three(.04, .98, 2.1, (H,R,D)), three(.04, .97, 1.8, (R,R,D)), three(.05, .96, 1.6, (R,D,K))])

rng = random.Random(4)
def shards(px, k, n, col, w, h, pts):
    for i in range(n):
        x, y, vx, vy = pts[i]; X, Y = int(x+vx*k), int(y+vy*k+.12*k*k)
        for q in range(2 if k < 4 else 1):
            if 0 <= X+q < w and 0 <= Y < h: px[(X+q, Y)] = (col, 0)
pts = []
for i in range(16):
    x0, y0, x1, y1, _ = L3[i % 3]; t = rng.random(); s = rng.choice((-1, 1))
    pts.append((x0+(x1-x0)*t, y0+(y1-y0)*t, s*rng.uniform(1, 3.2), -s*rng.uniform(.5, 2.4)))
b = [three(0, 1, 2.8, (W,W,H)), three(0, 1, 3.8, (W,W,R)), three(.1, .95, 2.8, (W,H,R)), three(.25, .9, 1.9, (H,R,D)), three(.45, .85, 1.3, (R,D,K)), {}]
for k in range(1, 6): shards(b[k], k, 16 if k < 4 else 9, R if k < 4 else D, 64, 64, pts)
sheet("claw_mark_burst", 64, 64, b)

# 마무리: 손 하나에 세 줄씩, 위에서 아래로. 아래로 갈수록 안쪽으로 모인다
w, h = 72, 88
V = [(13,6,22,77,5), (21,2,28,84,4), (29,6,34,78,3), (43,6,38,78,-3), (51,2,44,84,-4), (59,6,50,77,-5)]
def rip(a, b, width, cols):
    px = {}
    for k, (x0, y0, x1, y1, bend) in enumerate(V):
        line(px, w, h, x0, y0, x1, y1, bend, a, b, width*(.95 if k in (1, 4) else .72), cols)
    return px
f = [rip(0, .5, 3.6, (W,W,R)), rip(0, 1, 4.6, (W,W,R)), rip(.05, 1, 4.4, (W,W,R)), rip(.12, 1, 3.7, (W,H,R)), rip(.2, 1, 3.0, (H,R,D)),
     rip(.3, 1, 2.5, (R,R,D)), rip(.42, .98, 2.0, (R,D,K)), rip(.55, .96, 1.6, (D,D,K)), rip(.68, .94, 1.3, (D,K,K)), {}]
pts = []
for i in range(30):
    x0, y0, x1, y1, _ = V[i % 6]; t = rng.uniform(.25, 1); s = -1 if i % 6 < 3 else 1
    pts.append((x0+(x1-x0)*t, y0+(y1-y0)*t, s*rng.uniform(1, 3.6), rng.uniform(-3.5, .5)))
for k in range(1, 10): shards(f[k], k, 30 if k < 5 else 16 if k < 8 else 8, R if k < 6 else D, w, h, pts)
sheet("claw_rip", w, h, f)
