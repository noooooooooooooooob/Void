"""꼬리로 갈수록 가늘고 어두워지는 핏줄기 붓 (2026-12-28). 모여드는 이펙트 그림(각성·주먹·사혈)이 같이 쓴다."""
import math


def dot(im, x, y, col):
    x, y = round(x), round(y)
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), col)


def stamp(im, x, y, r, col):
    """둥근 붓 자국. 반지름 0.7 아래는 1픽셀"""
    if r < .7:
        return dot(im, x, y, col)
    n = math.ceil(r)
    for j in range(-n, n + 1):
        for i in range(-n, n + 1):
            if i * i + j * j <= r * r + .3:
                dot(im, round(x) + i, round(y) + j, col)


def stroke(im, pts, w, pal, hot):
    """pts[0] = 머리(가장 밝고 굵음), 마지막 = 꼬리. pal = 어두운 색 → 밝은 색, hot = 머리 색 번호"""
    path = []
    for (x, y), (x2, y2) in zip(pts, pts[1:]):
        m = max(1, int(math.hypot(x2 - x, y2 - y) / .7))
        path += [(x + (x2 - x) * f / m, y + (y2 - y) * f / m) for f in range(m)]
    n = len(path)
    for i in range(n - 1, -1, -1):          # 꼬리부터 그려 머리가 위에 오게
        k = i / max(n - 1, 1)
        r = w * (.6 + k * 3.3) if k <= .12 else w * max(0, math.sin(math.pi * min(1, .5 + k * .5))) ** .8
        stamp(im, *path[i], r, pal[max(0, hot - int(k * 2.6))])
