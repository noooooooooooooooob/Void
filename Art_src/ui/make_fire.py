# -*- coding: utf-8 -*-
"""휴식 방의 모닥불: 정지 그림 한 장(src/fire.png, 26×28)에서 타오르는 네 장을 만든다 (원래 크기, 도트 하나 = 1픽셀).

돌과 장작은 그대로 두고 불꽃(FLAME 줄까지)만 바꾼다: 혀끝을 옆으로 눕히고, 좌우를 뒤집고, 조금 낮춘다.
결과: 1x/things/fire.png 104×28 (네 장이 옆으로) → rest_room.tscn 의 Fire (Sprite2D, Hframes 4, "burn" 애니메이션)
실행: python Art_src/ui/make_fire.py  그다음 python Art_src/ui/upscale.py things/fire
"""
import os
from PIL import Image, ImageOps

HERE = os.path.dirname(os.path.abspath(__file__))
FLAME = 17                # 이 줄 위가 불꽃
LEFT, RIGHT = 4, 21       # 불꽃이 들어 있는 열
# 장마다: 뒤집는가, 줄마다 옆으로 미는 정도 (위에서부터 [줄 수, 도트]), 위에서 깎는 줄 수
FRAMES = (
    (False, ((17, 0),), 0),
    (False, ((5, 1), (12, 0)), 1),
    (True, ((17, 0),), 0),
    (True, ((5, -1), (12, 0)), 2),
)


def flame(base, flip, shifts, cut):
    """불꽃만 그린 그림 한 장"""
    part = base.crop((LEFT, 0, RIGHT, FLAME))
    if flip:
        part = ImageOps.mirror(part)
    out, y = Image.new('RGBA', base.size), 0
    for rows, dx in shifts:
        out.alpha_composite(part.crop((0, y, part.width, y + rows)), (LEFT + dx, y))
        y += rows
    if cut:  # 가운데쯤에서 cut 줄을 빼서 낮춘다
        low = Image.new('RGBA', base.size)
        low.alpha_composite(out.crop((0, 0, base.width, 7)), (0, cut))
        low.alpha_composite(out.crop((0, 7 + cut, base.width, FLAME)), (0, 7 + cut))
        out = low
    return out


def main():
    base = Image.open(os.path.join(HERE, 'src', 'fire.png')).convert('RGBA')
    logs = base.copy()
    logs.paste((0, 0, 0, 0), (0, 0, base.width, FLAME))
    sheet = Image.new('RGBA', (base.width * len(FRAMES), base.height))
    for i, f in enumerate(FRAMES):
        one = logs.copy()
        one.alpha_composite(flame(base, *f))
        sheet.paste(one, (i * base.width, 0))
    sheet.save(os.path.join(HERE, '1x', 'things', 'fire.png'), optimize=True)
    print('모닥불', sheet.size)


if __name__ == '__main__':
    main()
