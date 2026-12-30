# -*- coding: utf-8 -*-
"""전투 화면 양옆 유닛 줄의 바탕: 화면 끝에서 안쪽으로 그은 붓질 한 획 (1배 → Art_src/ui/1x/battle/).

한 획의 높이는 한 사람의 줄(72px = 24점)과 같고 위아래 끝도 붓질이라, 줄을 띄워 놓으면 한 획씩 따로 보인다.
기호를 펼쳐 줄이 길어지면 가운데(위아래 9점을 뺀 6점)가 되풀이된다 — 그 6점은 위아래가 이어지게 그린다.
오른쪽(적)은 왼쪽을 뒤집은 것. 만든 뒤 upscale.py 를 돌린다.
실행: python Art_src/ui/make_strokes.py
"""
import os
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '1x', 'battle')
W, H = 150, 24          # 점. 화면에서는 450×72
BODY = 122              # 먹이 꽉 찬 곳의 끝 (기호가 놓이는 폭보다 조금 길게)
EDGE = 9                # 위아래 끝 (9패치의 여백)


def stroke(seed):
    r = np.random.default_rng(seed)
    a = np.zeros((H, W), bool)
    # 1. 붓털: 한두 점 두께의 가닥마다 끝나는 곳이 다르다
    y = 0
    while y < H:
        thick = int(r.integers(1, 4))
        end = BODY + int(r.integers(-3, 20))
        a[y:y + thick, :end] = True
        # 마른 붓: 끝에서 한 번 끊겼다가 짧게 다시 나온다
        if r.random() < .55:
            gap = int(r.integers(2, 5))
            a[y, end + gap:min(end + gap + int(r.integers(3, 9)), W)] = True
        y += thick
    # 2. 위아래 끝: 안쪽으로 갈수록 얇아지고, 가장자리는 길게 끊긴 가닥
    for row, start in ((0, .62), (1, .84), (H - 1, .55), (H - 2, .8)):
        cut = int(BODY * start) + int(r.integers(-8, 9))
        a[row, cut:] = False
        for _ in range(2):
            x = cut + int(r.integers(3, 16))
            a[row, x:x + int(r.integers(4, 13))] = True
    # 3. 되풀이되는 가운데는 첫 줄과 끝 줄이 같다 (이어 붙인 자국이 없게)
    a[H - EDGE - 1] = a[EDGE]
    return a


for i, name in enumerate('abc'):
    a = stroke(31 + i * 7)
    for side, m in (('left', a), ('right', a[:, ::-1])):
        im = np.zeros((H, W, 4), np.uint8)
        im[..., :3] = 255          # 흰 그림. 색(먹)은 노드의 Self Modulate
        im[..., 3] = m * 255
        Image.fromarray(im).save(os.path.join(OUT, 'stroke_%s_%s.png' % (side, name)))
print('붓질 6장')
