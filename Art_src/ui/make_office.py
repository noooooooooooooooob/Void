# -*- coding: utf-8 -*-
"""사무소에 쓰는 그림 두 가지를 만든다. 실행: python make_office.py → 1x/ 에 저장, 그다음 upscale.py board office

1. 보드 바탕 (src/board.png → 1x/board/board.png)
   화면이 16:9 보다 넓거나 높으면 9조각의 가운데와 테두리를 이어 붙여 늘린다. 이어지는 자리가 줄로 보이지 않게
   가운데의 오른쪽 끝과 아래쪽 끝을, 처음 부분을 뒤집은 것과 점점이 섞는다. 16:9 에서는 원래 그림과 거의 같다.
2. 벽 액자 속 지도 둘 (Art/expedition 의 큰 지도 → 48×48 도트)
"""
import os
import random
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
EDGE = 27  # 9조각에서 늘어나지 않는 테두리 (도트). office_panel.tscn 의 Patch Margin 81px 과 같다
FADE = 40  # 섞는 폭 (도트)
CHART = (140, 0, 500, 360)  # 큰 지도 그림에서 지도가 있는 네모


def blend(im, along_x):
    """가운데의 끝 FADE 줄을, 끝으로 갈수록 처음 줄(뒤집음)로 더 많이 바꾼다"""
    w, h = im.size
    src, out, rnd = im.load(), im.copy(), random.Random(5)
    put = out.load()
    end = (w if along_x else h) - EDGE
    for k in range(FADE):
        a = end - 1 - k  # 바꿀 줄
        b = EDGE + k     # 처음에서 같은 거리만큼 떨어진 줄
        for o in range(h if along_x else w):
            if rnd.random() < 1 - (k + .5) / FADE:
                if along_x:
                    put[a, o] = src[b, o]
                else:
                    put[o, a] = src[o, b]
    return out


def main():
    board = Image.open(os.path.join(HERE, 'src', 'board.png')).convert('RGB')
    blend(blend(board, True), False).save(os.path.join(HERE, '1x', 'board', 'board.png'))
    out = os.path.join(HERE, '1x', 'office')
    os.makedirs(out, exist_ok=True)
    for big, small in (('decapolis', 'city'), ('outskirts', 'outskirts')):
        im = Image.open(os.path.join(HERE, '..', '..', 'Art', 'expedition', big + '.png')).convert('RGB')
        im.crop(CHART).resize((48, 48), Image.BOX).save(os.path.join(out, 'wall_%s.png' % small))


if __name__ == '__main__':
    main()
