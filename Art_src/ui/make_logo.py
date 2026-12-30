# -*- coding: utf-8 -*-
"""시작화면의 제목 글자를 만든다: 공허가 "공허"(영어는 "Void") 글자를 갉아 먹은 모양.

결과: Art_src/ui/1x/title/logo.png(한국어) · logo_en.png(영어)  →  upscale.py title 이 3배로 키운다.
실행: python Art_src/ui/make_logo.py
언어를 더하려면 LOGOS 에 한 줄을 더하고, 시작화면 씬의 루트 인스펙터 logos 에 그림을 넣는다.
"""
import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
FONT = os.path.join(HERE, '..', '..', 'Art', 'fonts', 'hahmlet', 'hahmlet_variable.ttf')
W, H = 640, 360  # 도트 화면 크기 (갉아 먹은 자국은 이 화면의 자리로 정한다)
INK, WHITE = (11, 11, 14), (233, 236, 236)
BOX = (30, 40, 260, 200)  # 화면에서 잘라 낼 자리

# 파일 이름: 글자 크기, [(글, y, 뜯어 먹은 자리 [(가운데 x, y, 반지름)])]
LOGOS = {
    'logo': (66, [('공허', 56, [(36, 68, 14), (54, 119, 11), (154, 54, 13), (112, 122, 7)]), ('정화자', 124, [])]),
    'logo_en': (50, [('Void', 66, [(38, 68, 14), (84, 109, 11), (172, 64, 10)]), ('Purifier', 126, [])]),
}


def noise(seed, scale):
    """0~1 부드러운 잡음 (도트 격자)"""
    r = np.random.RandomState(seed)
    g = r.rand(H // scale + 3, W // scale + 3)
    y, x = np.mgrid[0:H, 0:W]
    x0, y0 = x // scale, y // scale
    tx, ty = x / scale - x0, y / scale - y0
    tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
    top = g[y0, x0] * (1 - tx) + g[y0, x0 + 1] * tx
    low = g[y0 + 1, x0] * (1 - tx) + g[y0 + 1, x0 + 1] * tx
    return top * (1 - ty) + low * ty


def word(text, size, y):
    """글자가 찍힌 도트 (True/False). 왼쪽 끝은 늘 x = 40"""
    font = ImageFont.truetype(FONT, size)
    font.set_variation_by_axes([900])

    def draw(s, w):
        im = Image.new('L', (w, size * 2))
        d = ImageDraw.Draw(im)
        d.fontmode = '1'  # 안티에일리어싱 없음
        d.text((6, 4), s, font=font, fill=255)
        return im
    im = draw(text, int(math.ceil(font.getlength(text))) + 12)
    box = im.getbbox()
    top = draw('한', size * 3).getbbox()[1]  # 줄의 높이는 한글 기준
    out = Image.new('L', (W, H))
    out.paste(im.crop(box), (40, y + box[1] - top))
    return np.asarray(out) > 0


def main():
    yy, xx = np.mgrid[0:H, 0:W]
    wobble = (noise(9, 17) - .5) * 7 + (noise(10, 7) - .5) * 5 + (noise(11, 3) - .5) * 2.4
    half = tuple(int(round(a * .55 + b * .45)) for a, b in zip(INK, WHITE))
    for name, (size, lines) in LOGOS.items():
        out = np.zeros((H, W, 4), 'uint8')
        for text, y, bites in lines:
            glyph = word(text, size, y)
            far = np.full((H, W), 99.)
            for cx, cy, r in bites:
                far = np.minimum(far, np.hypot(xx - cx, yy - cy) - r + wobble)
            out[glyph & (far >= 2)] = (*WHITE, 255)
            out[glyph & (far >= 0) & (far < 2)] = (*half, 255)  # 자국의 가장자리 한 줄은 반쯤 어둡다
        Image.fromarray(out).crop(BOX).save(os.path.join(HERE, '1x', 'title', name + '.png'))


if __name__ == '__main__':
    main()
