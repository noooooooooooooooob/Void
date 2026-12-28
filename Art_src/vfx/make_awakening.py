"""홍연 각성(광기의 문턱) 이펙트 그림. 저장소 맨 위에서 python Art_src/vfx/make_awakening.py  (numpy, Pillow)
Art/vfx/awaken_back.png(홍연 뒤)·awaken_front.png(홍연 앞). 한 칸 320x240, 가로 8칸, 30fps, 발밑 = 칸 안의 (160, 180).
0초 = 모이기 시작, 0.38초(BURST) = 터짐. 1픽셀 = 캐릭터 그림 1픽셀이라 연출 씬에서는 배율 2.8 (캐릭터 2배 그림 x 1.4)."""
import numpy as np
from PIL import Image
from stream_brush import dot, stroke

W, H, CX, FY = 320, 240, 160, 180
BY = FY - 28                                  # 몸 가운데
BURST, COUNT, FPS = .38, 44, 30
PAL = [(12, 4, 8, 255), (74, 10, 28, 255), (150, 18, 42, 255), (255, 48, 64, 255), (255, 214, 200, 255)]
rng = np.random.default_rng(5)
Y, X = np.mgrid[0:H, 0:W].astype(float)
dx, dy = X - CX, Y - BY
R, T = np.hypot(dx, dy), np.arctan2(dy, dx)
STREAMS = [(a + rng.uniform(-.14, .14), rng.uniform(.6, 1.1), rng.random(), rng.choice([.8, 1.1, 1.5, 2.1]), rng.uniform(.7, 1.25))
           for a in np.linspace(-np.pi, np.pi, 34, endpoint=False)]
SPIKES = [(a + rng.uniform(-.12, .12), rng.uniform(.55, 1), rng.uniform(.05, .1)) for a in np.linspace(-np.pi, np.pi, 15, endpoint=False)]
SHARDS = list(zip(rng.uniform(-np.pi, np.pi, 60), rng.uniform(.4, 1, 60), rng.random(60)))


def ease(f):
    return f * f * (3 - 2 * f)


def noise1(x, seed, per):
    t = np.random.default_rng(seed).random(4096)
    i = np.floor(x).astype(int)
    f = ease(x - i)
    return t[i % per] * (1 - f) + t[(i + 1) % per] * f


def noise2(x, y, seed):
    t = np.random.default_rng(seed).random((64, 64))
    i, j = np.floor(x).astype(int), np.floor(y).astype(int)
    f, g = ease(x - i), ease(y - j)
    q = lambda a, b: t[a % 64, b % 64]
    return (q(i, j) * (1 - f) + q(i + 1, j) * f) * (1 - g) + (q(i, j + 1) * (1 - f) + q(i + 1, j + 1) * f) * g


def ground(img, b):
    """바닥을 타고 퍼지는 충격파 (납작한 고리, 고르지 않게 끊어짐)"""
    if b > .5:
        return
    gy = (Y - FY + 2) * 3.2
    q, rr = np.hypot(dx, gy), 150 * (1 - np.exp(-b * 7))
    n = noise1((np.arctan2(gy, dx) + np.pi) / (2 * np.pi) * 34, 11, 34)
    th = 15 * (1 - b / .5) * np.clip(n * 1.9 - .35 - b * .9, 0, 1.3)
    d = np.abs(q - rr * (.94 + .1 * n))
    for k, c in ((1.5, 2), (1, 3), (.5, 4)):
        img[d < th * k] = PAL[c]


def spikes(img, b):
    if b > .38:
        return
    g, inner = 1 - np.exp(-b * 16), max(0, b - .08) * 420
    for a, l, w in SPIKES:
        length = max(128 * l * g, 1)
        u, s = dx * np.cos(a) + dy * np.sin(a), np.abs(-dx * np.sin(a) + dy * np.cos(a))
        q = u / length
        wid = np.maximum(0, 1 - q) * length * w * (1 - b / .45) * np.clip(q * 5, .2, 1)
        m = (u > inner * l) & (q < 1)
        for k, c in ((1, 1), (.62, 2), (.28, 4 if b < .12 else 3)):
            img[m & (s < wid * k)] = PAL[c]


def petals(img, b):
    """꽃잎처럼 뻗는 폭발. 가운데부터 비면서 흩어진다"""
    if b > .36:
        return
    g = 1 - np.exp(-b * 17)
    tw = (T + np.pi) / (2 * np.pi) + R * .0009
    rad = (16 + 74 * g) * (.42 + noise1(tw * 17, 21, 17) ** 1.6 * .62 + noise1(tw * 41, 22, 41) * .22)
    q = R / rad
    st = noise1(tw * 60, 25, 60) * .45 + noise2(np.mod(tw, 1) * 38, R / 15 - b * 26, 26) * .55
    hole = np.clip((b - .05) / .27, 0, 1) ** .8 * 1.08
    heat = (1 - q) * 1.25 + .42 - b * 2.1 + (st - .5) * .55
    on = (q < 1) & (q > hole * (.72 + st * .5))
    img[on] = PAL[1]
    for t, c in ((.18, 2), (.52, 3), (.86, 4)):
        img[on & (heat > t)] = PAL[c]


def flame(img, b, dur=.85):
    """몸을 감싸는 검붉은 불꽃 (검은 외곽선)"""
    b0 = b - .08
    if not 0 < b0 < dur:
        return
    k, g = np.clip((dur - b0) / (dur * .55), 0, 1), 1 - np.exp(-b0 * 14)
    y = (FY - Y) / max(100 * g * (.5 + .5 * k), 1)
    sway = (noise1(Y / 11 + b * 16, 7, 4096) - .5) * 18 * np.clip(y, 0, 1)
    wd = 40 * g * (.45 + .55 * k) * np.clip(1.12 - y, 0, 1) ** .8 * (.62 + .5 * np.clip(y * 4, 0, 1))
    e = noise2(X / 6, Y / 10 + b * 28, 5) * .7 + noise2(X / 3, Y / 5 + b * 44, 6) * .3
    v = np.where((y >= 0) & (y < 1), np.clip(1.02 - np.abs(dx - sway) / np.maximum(wd, .1), 0, 1) * 1.15 - e * .74 - (1 - k) * .4, 0)
    o = v > 0
    big = o.copy()
    for s, ax in ((1, 0), (-1, 0), (1, 1), (-1, 1)):
        big |= np.roll(o, s, ax)
    img[big] = PAL[0]
    for t, c in zip((0, .14, .34, .6, .8), PAL):
        img[v > t] = c


def gather(im, u):
    """휘어 들어오는 줄기: 멀리서는 느리게, 몸에 가까울수록 빨라지고 길어진다"""
    for a, s, z, w, cv in STREAMS:
        p = u * 1.5 - z * .5
        if not 0 < p < 1.12:
            continue
        pts = []
        for k in range(14):
            pp = p - (.10 + .20 * min(p, 1)) * k / 13
            if pp < 0:
                break
            pp = min(pp, 1)
            r, th = (1 - pp ** 2.2) * 125 * s + 3, a + (1 - pp) ** 1.3 * 1.15 * cv
            pts.append((CX + np.cos(th) * r, BY + np.sin(th) * r * .82))
        if len(pts) > 2:
            stroke(im, pts, w * min(1, p * 3) * (1 if p < 1 else .6), PAL, 4 if p > .6 else 3)


def shards(im, b):
    """터질 때 튀는 줄기 (홍연 몸 위에는 그리지 않는다)"""
    for a, s, z in SHARDS:
        life = .35 + z * .6
        if b >= life:
            continue
        q, pts = b / life, []
        for k in range(9):
            bb = max(0, b - k * .009 * (1.3 - q))
            d = (1 - np.exp(-bb * 6)) * 140 * s
            x, y = CX + np.cos(a) * d, BY + np.sin(a) * d * .8 - max(0, bb - .25) * 50
            if abs(x - CX) > 15 or not FY - 68 < y < FY:
                pts.append((x, y))
        if len(pts) > 2:
            stroke(im, pts, (1.5 if z > .6 else .9) * (1 - q * .75), PAL, 4 if q < .25 else 3 if q < .6 else 2)


def bolts(im, f, n, length):
    """붉은 번개. 두 장마다 모양이 바뀐다"""
    r = np.random.default_rng(f // 2 + 500)
    for _ in range(n):
        a = r.uniform(-np.pi, np.pi)
        x, y = CX + np.cos(a) * 14, BY + np.sin(a) * 22
        for i in range(length // 5):
            a2 = a + r.uniform(-1.1, 1.1)
            x2, y2 = x + np.cos(a2) * 5, y + np.sin(a2) * 5
            for q in np.linspace(0, 1, 6):
                dot(im, x + (x2 - x) * q, y + (y2 - y) * q, PAL[4 if i < length / 12 else 3])
            x, y = x2, y2


def main():
    sheets = [Image.new("RGBA", (W * 8, H * ((COUNT + 7) // 8))) for _ in range(2)]
    for f in range(COUNT):
        t = f / FPS
        b = t - BURST + .001
        arr = np.zeros((H, W, 4), np.uint8)
        if b >= 0:
            for draw in (ground, spikes, petals, flame):
                draw(arr, b)
        back, front = Image.fromarray(arr), Image.new("RGBA", (W, H))
        if b < 0:
            gather(front, t / BURST)
            if t / BURST > .4:
                bolts(front, f, 2, 22)
        else:
            shards(front, b)
            if .1 < b < .75:
                bolts(front, f, 3 if b < .4 else 1, 38)
        for s, im in zip(sheets, (back, front)):
            s.paste(im, (f % 8 * W, f // 8 * H))
    sheets[0].save("Art/vfx/awaken_back.png", optimize=True)
    sheets[1].save("Art/vfx/awaken_front.png", optimize=True)


if __name__ == "__main__":
    main()
