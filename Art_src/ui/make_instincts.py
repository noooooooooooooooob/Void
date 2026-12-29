# -*- coding: utf-8 -*-
"""본능 카드의 그림을 만든다 (원래 크기 56×50, 도트 하나 = 1픽셀).

홍연의 동작 한 장을 검은 그림자로 바꾸고, 눈·머리카락의 발광 그림만 그대로 남긴다. 바탕은 비어 있다 —
붉은 바탕색은 씬(instinct_card.tscn)의 Band 노드가 칠한다 (마우스를 올리면 밝아져서).
결과: Art_src/ui/1x/instincts/<본능 id>.png  →  upscale.py instincts 가 3배로 키워 Art/ui/ink/instincts/ 에 넣는다.
실행: python Art_src/ui/make_instincts.py
"""
import os
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.join(HERE, '..', '..', 'Art', 'characters', 'hongyeon')
OUT = os.path.join(HERE, '1x', 'instincts')
INK = (11, 11, 14, 255)
W, H, UNIT = 56, 50, 64  # 그림 크기, 캐릭터 그림 한 장의 크기

# 본능 id → (동작, 몇 번째 장). 첫 장이 0
POSES = {
    'fang': ('claws', 5), 'night_prowl': ('claws', 14), 'bristling': ('claws', 1), 'blood_scent': ('harqui', 2),
    'fresh_blood': ('frenzy', 9), 'hunger': ('rip', 2), 'taste_of_blood': ('mark', 6), 'enduring_beast': ('yawn', 3),
    'undying_heart': ('bloodlet', 4), 'wound_power': ('ult', 5), 'pack': ('claws', 10),
}


def frame(motion, i, part=''):
    """동작 그림에서 한 장 (게임 그림은 2배로 저장돼 있다)"""
    im = Image.open(os.path.join(ART, motion, 'hongyeon_%s%s.png' % (motion, part))).convert('RGBA')
    im = im.resize((im.width // 2, im.height // 2), Image.NEAREST)
    return im.crop((i * UNIT, 0, i * UNIT + UNIT, UNIT))


def shadow(motion, i, alpha=255):
    """검은 그림자 + 발광, 그리고 그림자가 차지하는 네모"""
    mask = frame(motion, i).getchannel('A').point(lambda v: 255 if v > 90 else 0)
    out = Image.new('RGBA', (UNIT, UNIT), (0, 0, 0, 0))
    out.paste(Image.new('RGBA', (UNIT, UNIT), INK[:3] + (alpha,)), (0, 0), mask)
    out.alpha_composite(frame(motion, i, '_emission'))
    return out, mask.getbbox()


def put(canvas, motion, i, dx=0, dy=0, alpha=255):
    """그림자를 가운데에 놓는다. 서 있는 그림은 무릎 아래가 잘리고, 낮거나 뜬 그림은 바닥에 붙인다"""
    s, (l, t, r, b) = shadow(motion, i, alpha)
    top = 6 if b > 60 else 66 - b
    layer = Image.new('RGBA', canvas.size, (0, 0, 0, 0))
    layer.paste(s, (W // 2 - (l + r) // 2 + dx, top - 12 + dy))
    canvas.alpha_composite(layer)


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, (motion, i) in POSES.items():
        im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        if name == 'pack':  # 무리: 뒤에 둘이 더 있다
            put(im, motion, i, -15, -9, 120)
            put(im, motion, i, 15, -9, 120)
        put(im, motion, i)
        im.save(os.path.join(OUT, name + '.png'), optimize=True)
    print('본능 그림', len(POSES))


if __name__ == '__main__':
    main()
