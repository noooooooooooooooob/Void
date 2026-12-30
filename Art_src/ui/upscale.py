# -*- coding: utf-8 -*-
"""Art_src/ui/1x/ 의 그림을 3배로 키워 Art/ui/ink/ 에 같은 폴더 모양으로 넣는다.

화면은 1920×1080 좌표, 그림은 640×360 도트라서 도트 하나 = 3픽셀이다. 미리 키워 두면
에디터에서 보이는 크기가 게임 크기와 같고 9조각 여백도 같은 단위로 적을 수 있다.
실행: python Art_src/ui/upscale.py [바꾼 것만: 폴더/이름 …]
"""
import os
import sys
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
# 종이와 핀의 그림자. 게임은 색을 빛의 양으로 섞어서 같은 투명도라도 옅어 보이므로 키울 때 진하게 바꾼다
SHADOW = {107: 178, 115: 187}
SRC, DST = os.path.join(HERE, '1x'), os.path.join(HERE, '..', '..', 'Art', 'ui', 'ink')


def main(only):
    n = 0
    for folder, _, files in os.walk(SRC):
        for f in sorted(files):
            if not f.endswith('.png'):
                continue
            rel = os.path.relpath(os.path.join(folder, f), SRC).replace('\\', '/')
            if only and not any(rel.startswith(o) for o in only):
                continue
            im = Image.open(os.path.join(SRC, rel)).convert('RGBA')
            if rel.startswith(('paper/', 'board/')):
                im.putalpha(im.getchannel('A').point([SHADOW.get(a, a) for a in range(256)]))
            out = os.path.join(DST, rel)
            os.makedirs(os.path.dirname(out), exist_ok=True)
            big = im.resize((im.width * 3, im.height * 3), Image.NEAREST)
            if big.getextrema()[3] == (255, 255):
                big = big.convert('RGB')
            big.save(out, optimize=True)
            n += 1
    print('3배로 키운 그림', n)


if __name__ == '__main__':
    main(sys.argv[1:])
