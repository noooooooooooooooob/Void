# -*- coding: utf-8 -*-
"""HP 포션 그림에서 물약 색만 바꿔 다른 포션을 만든다 (1x/things/).

실행: python Art_src/ui/make_potions.py  →  python Art_src/ui/upscale.py things
"""
import os
from PIL import Image

HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), '1x', 'things')
# HP 포션의 물약 색 (밝은 → 어두운)
FROM = ['ea6f56', 'c23a2c', '80211d']
TO = {
    'sp_potion': ['ffd873', 'e39a22', '8f5410'],
    'rage_potion': ['b391e6', '7a52b3', '46296f'],
}


def rgb(s):
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


base = Image.open(os.path.join(HERE, 'hp_potion.png')).convert('RGBA')
for name, colors in TO.items():
    swap = dict(zip(map(rgb, FROM), map(rgb, colors)))
    im = base.copy()
    im.putdata([swap.get(p, p) for p in base.getdata()])
    im.save(os.path.join(HERE, name + '.png'))
