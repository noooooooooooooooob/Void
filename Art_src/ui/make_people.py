# -*- coding: utf-8 -*-
"""사원 명부에 꽂히는 사진을 캐릭터 일러스트로 만든다 (원래 크기, 도트 하나 = 1픽셀).

사람마다 두 장:
  <이름>.png        116×120  오른쪽 종이에 붙는 큰 사진
  <이름>_small.png   48×48   사진 벽의 작은 사진
결과: Art_src/ui/1x/people/  →  upscale.py 가 3배로 키워 Art/ui/ink/people/ 에 넣는다.
일러스트(Art/characters/<이름>/<이름>_illust.png)를 바꾸면 다시 돌린다.
새 사원은 PEOPLE 에 한 줄(머리의 자리와 크기)을 더한 뒤, 유닛 데이터(UnitData)의 사진 칸 두 개에 넣는다.
실행: python Art_src/ui/make_people.py  그다음 python Art_src/ui/upscale.py people
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.join(HERE, '..', '..', 'Art')
OUT = os.path.join(HERE, '1x', 'people')
BIG, SMALL = (116, 120), (48, 48)
WALL_DARK = (0x4a, 0x3b, 0x2c)     # 사진 배경은 위로 갈수록 이 색에 가까워진다

# 이름: (머리 가운데 x, 머리 가운데 y, 머리 높이, 사진 배경색). 앞의 셋은 일러스트 크기에 대한 비율
PEOPLE = {
    'hongyeon': (.475, .135, .245, '8d7a5e'),
    'protagonist': (.50, .14, .255, '8f836a'),
    'serian': (.45, .095, .185, '7d7358'),
    'bram_welburn': (.515, .075, .15, '86765a'),
    'favilla': (.487, .105, .20, '8c8064'),
    'hayeon': (.525, .14, .25, '84745c'),
    'edmund': (.53, .11, .215, '948467'),
    'julian_marceu': (.51, .075, .145, '6f6750'),
    'cheongun': (.52, .10, .175, '978a6c'),
    'mo_liang': (.49, .075, .145, '7c7358'),
}
# 일러스트가 아직 없는 사람: 첫 원정의 단체 그림(Art/expedition/crew.png)에서 자를 자리. 이름: (작은 사진 x, y, 큰 사진 x, y)
CREW = {
    'kasper_holt': (284, 68, 262, 62),
    'wes_brandt': (140, 2, 112, 2),
    'ines_halver': (450, 12, 430, 10),
}


def fewer_colors(im, count=48, sat=3., rounds=14):
    """색 수를 줄인다. 붉은 머리칼 같은 진한 색이 묻히지 않게 채도에 무게를 둔다 (k-평균)"""
    rgb = np.asarray(im).reshape(-1, 3).astype(float)
    grey = rgb @ np.array([.3, .59, .11])
    f = np.c_[grey, (rgb[:, 0] - grey) * sat, (rgb[:, 2] - grey) * sat]
    rand = np.random.RandomState(1)
    some = f[rand.choice(len(f), 6000)]
    mid = some[rand.choice(len(some), 1)]
    for _ in range(count - 1):
        d = ((some[:, None] - mid[None]) ** 2).sum(2).min(1)
        mid = np.vstack([mid, some[rand.choice(len(some), p=d / d.sum())]])
    for _ in range(rounds):
        near = ((some[:, None] - mid[None]) ** 2).sum(2).argmin(1)
        mid = np.array([some[near == i].mean(0) if (near == i).any() else mid[i] for i in range(count)])
    near = np.concatenate([((f[i:i + 20000, None] - mid[None]) ** 2).sum(2).argmin(1) for i in range(0, len(f), 20000)])
    flat = np.array([np.median(rgb[near == i], 0) if (near == i).any() else [0, 0, 0] for i in range(count)])
    return Image.fromarray(flat[near].reshape(im.size[1], im.size[0], 3).astype('uint8'))


def dots(name, height):
    """일러스트를 height 도트 높이로: 넓게 평균 내고 색 수를 줄인다"""
    im = Image.open(os.path.join(ART, 'characters', name, name + '_illust.png')).convert('RGBA')
    im = im.crop(im.getchannel('A').getbbox())
    small = im.convert('RGBa').resize((round(im.width * height / im.height), height), Image.BOX).convert('RGBA')
    solid = small.getchannel('A').point(lambda v: 255 if v > 110 else 0)
    back = Image.new('RGBA', small.size, (30, 26, 30, 255))
    back.alpha_composite(small)
    out = fewer_colors(back.convert('RGB').filter(ImageFilter.UnsharpMask(1, 70, 0))).convert('RGBA')
    out.putalpha(solid)
    return out


def portrait(name, w, h, head, drop):
    """사진 한 장. head = 사진 높이에서 머리가 차지하는 비율, drop = 머리를 가운데보다 내리는 비율"""
    x, y, tall, color = PEOPLE[name]
    im = dots(name, round(h * head / tall))
    wall = tuple(int(color[i:i + 2], 16) for i in (0, 2, 4))
    out = Image.new('RGBA', (w, h), wall)
    d = ImageDraw.Draw(out)
    for k in range(6):   # 배경: 여섯 단으로 밝아진다
        t = .34 - .068 * k
        d.rectangle((0, h * k // 6, w, h * (k + 1) // 6), fill=tuple(round(a * (1 - t) + b * t) for a, b in zip(wall, WALL_DARK)))
    left, top = round(im.width * x) - w // 2, round(im.height * (y - drop * tall)) - h // 2
    out.alpha_composite(im.crop((left, top, left + w, top + h)))
    return out.convert('RGB')


def crew(name, big):
    """단체 그림에서 자른 사진"""
    sx, sy, bx, by = CREW[name]
    im = Image.open(os.path.join(ART, 'expedition', 'crew.png')).convert('RGB')
    if big:
        cut = im.crop((bx, by, bx + 124, by + 160))
        return cut.resize((BIG[0], 150), Image.BOX)
    cut = im.crop((sx, sy + 4, sx + 80, sy + 84))
    return cut.resize(SMALL, Image.BOX).filter(ImageFilter.UnsharpMask(1, 60, 0))


def old_photo(im, k, warm):
    """오래된 사진: 채도를 k 만큼 빼고 따뜻하게"""
    a = np.asarray(im).astype(float)
    grey = (a @ np.array([.3, .59, .11]))[..., None]
    a = (a * (1 - k) + grey * k) * np.array(warm) * .96 + 8
    return Image.fromarray(a.clip(0, 255).astype('uint8'))


def main():
    os.makedirs(OUT, exist_ok=True)
    for name in list(PEOPLE) + list(CREW):
        # 큰 사진은 150 도트 높이로 만든 뒤 아래쪽 120 만 쓴다 (머리 위의 빈 벽을 버린다)
        tall = crew(name, True) if name in CREW else portrait(name, BIG[0], 150, .56, .16)
        old_photo(tall, .16, (1.04, .99, .9)).crop((0, 150 - BIG[1], BIG[0], 150)).save(os.path.join(OUT, name + '.png'))
        small = crew(name, False) if name in CREW else portrait(name, *SMALL, .82, .04)
        old_photo(small, .3, (1.06, .98, .84)).save(os.path.join(OUT, name + '_small.png'))
        print(name)


if __name__ == '__main__':
    main()
