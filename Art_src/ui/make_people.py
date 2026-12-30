# -*- coding: utf-8 -*-
"""사원 명부에 꽂히는 사진을 캐릭터 일러스트로 만든다 (화면에 보이는 크기 그대로. 도트로 바꾸지 않는다).

사람마다 두 장:
  <이름>.png        348×360  오른쪽 종이에 붙는 큰 사진
  <이름>_small.png  144×144  사진 벽의 작은 사진
결과: Art/ui/ink/people/  (다른 화면 그림과 달리 upscale.py 를 거치지 않는다)
전투 화면 왼쪽 아래의 상반신(배경 없음): Art/characters/<이름>/<이름>_bust.png  (보이는 크기 390×390 의 꼭 두 배)
화면의 얼굴 칸(배경 없음): Art/characters/<이름>/<이름>_face.png
일러스트(Art/characters/<이름>/<이름>_illust.png)를 바꾸면 다시 돌린다.
컷신 말풍선에 나오는 사람(TALKERS)은 말풍선용 그림도 만든다: Art/characters/<이름>/<이름>_talk.png
(말풍선에서 보이는 높이 320 의 꼭 두 배. 원본을 그대로 쓰면 5분의 1로 줄어 지글거리거나 흐려진다)
새 사원은 PEOPLE 에 한 줄(머리의 자리와 크기)을 더한 뒤, 유닛 데이터(UnitData)의 사진 칸 두 개에 넣고
가져오기 설정의 Mipmaps > Generate 를 켠다 (작은 창에서도 부드럽게).
실행: python Art_src/ui/make_people.py
"""
import os
import numpy as np
from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.join(HERE, '..', '..', 'Art')
OUT = os.path.join(ART, 'ui', 'ink', 'people')
BIG, SMALL = (348, 360), (144, 144)
TALKERS, TALK_HEIGHT = ['protagonist'], 640
BUST, BUST_HEAD = 780, 300         # 상반신 그림의 한 변, 그 안에서 머리의 높이
FACE = 240                         # 얼굴 그림의 한 변 (화면에서는 60~84)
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
# 얼굴 칸: (얼굴 가운데 x, y, 자를 한 변). x 는 너비, y 와 한 변은 높이에 대한 비율. 머리카락보다 눈·코·입이 크게 보이게
FACES = {
    'hongyeon': (.485, .15, .23),
    'protagonist': (.47, .165, .235),
    'serian': (.455, .115, .18),
    'bram_welburn': (.53, .085, .14),
    'favilla': (.487, .125, .18),
    'hayeon': (.53, .165, .23),
    'edmund': (.55, .125, .195),
    'julian_marceu': (.53, .085, .135),
    'cheongun': (.53, .13, .15),
    'mo_liang': (.50, .085, .135),
}
# 일러스트가 아직 없는 사람: 첫 원정의 단체 그림(Art/expedition/crew.png, 도트)에서 자를 자리.
# 이름: (작은 사진 x, y, 큰 사진 x, y). 도트가 깨지지 않게 작은 사진은 2배, 큰 사진은 3배로만 키운다
CREW = {
    'kasper_holt': (288, 76, 266, 82),
    'wes_brandt': (144, 10, 116, 22),
    'ines_halver': (454, 20, 434, 30),
}


def cutout(name, height):
    """일러스트를 이 높이로 줄인다 (투명한 가장자리는 잘라 낸다)"""
    im = Image.open(os.path.join(ART, 'characters', name, name + '_illust.png')).convert('RGBA')
    im = im.crop(im.getchannel('A').getbbox())
    # 오려 낸 가장자리에 남은 흰 띠를 한 겹 깎는다
    im.putalpha(im.getchannel('A').filter(ImageFilter.MinFilter(3)))
    return im.convert('RGBa').resize((round(im.width * height / im.height), height), Image.LANCZOS).convert('RGBA')


def portrait(name, w, h, head, drop):
    """사진 한 장. head = 사진 높이에서 머리가 차지하는 비율, drop = 머리를 가운데보다 내리는 비율"""
    x, y, tall, color = PEOPLE[name]
    im = cutout(name, round(h * head / tall))
    # 배경: 위로 갈수록 어두운 벽
    wall = np.array([int(color[i:i + 2], 16) for i in (0, 2, 4)])
    t = np.linspace(.34, 0, h)[:, None, None]
    back = np.broadcast_to(wall * (1 - t) + np.array(WALL_DARK) * t, (h, w, 3))
    out = Image.fromarray(back.round().astype('uint8')).convert('RGBA')
    left, top = round(im.width * x) - w // 2, round(im.height * (y - drop * tall)) - h // 2
    out.alpha_composite(im.crop((left, top, left + w, top + h)))
    return out.convert('RGB')


def bust(name):
    """배경 없는 상반신. 머리 크기를 모두 같게, 머리 꼭대기는 위에서 조금 내려온 곳에"""
    x, y, tall, _ = PEOPLE[name]
    im = cutout(name, round(BUST_HEAD / tall))
    out = Image.new('RGBA', (BUST, BUST))
    out.alpha_composite(im, (max(0, BUST // 2 - round(im.width * x)), 0), (max(0, round(im.width * x) - BUST // 2), max(0, round(im.height * y) - BUST_HEAD // 2 - 60)))
    return out


def face(name):
    """배경 없는 얼굴. 얼굴 칸의 바탕색이 비쳐 보인다"""
    x, y, side = FACES[name]
    im = cutout(name, round(FACE / side))
    out = Image.new('RGBA', (FACE, FACE))
    left, top = round(im.width * x) - FACE // 2, round(im.height * y) - FACE // 2
    out.alpha_composite(im, (max(0, -left), max(0, -top)), (max(0, left), max(0, top)))
    return out


def crew(name, big):
    """단체 그림에서 자른 사진"""
    sx, sy, bx, by = CREW[name]
    im = Image.open(os.path.join(ART, 'expedition', 'crew.png')).convert('RGB')
    x, y, (w, h), k = (bx, by, BIG, 3) if big else (sx, sy, SMALL, 2)
    return im.crop((x, y, x + w // k, y + h // k)).resize((w, h), Image.NEAREST)


def old_photo(im, k, warm):
    """오래된 사진: 채도를 k 만큼 빼고 따뜻하게"""
    a = np.asarray(im).astype(float)
    grey = (a @ np.array([.3, .59, .11]))[..., None]
    a = (a * (1 - k) + grey * k) * np.array(warm) * .96 + 8
    return Image.fromarray(a.clip(0, 255).astype('uint8'))


def main():
    os.makedirs(OUT, exist_ok=True)
    for name in list(PEOPLE) + list(CREW):
        # 큰 사진은 450 높이로 만든 뒤 아래쪽 360 만 쓴다 (머리 위의 빈 벽을 버린다)
        big = crew(name, True) if name in CREW else portrait(name, BIG[0], 450, .56, .16).crop((0, 450 - BIG[1], BIG[0], 450))
        small = crew(name, False) if name in CREW else portrait(name, *SMALL, .82, .04)
        old_photo(big, .10, (1.03, .99, .92)).save(os.path.join(OUT, name + '.png'))
        old_photo(small, .18, (1.04, .98, .88)).save(os.path.join(OUT, name + '_small.png'))
        print(name)
    for name in PEOPLE:
        bust(name).save(os.path.join(ART, 'characters', name, name + '_bust.png'))
    for name in FACES:
        face(name).save(os.path.join(ART, 'characters', name, name + '_face.png'))
    for name in TALKERS:
        cutout(name, TALK_HEIGHT).save(os.path.join(ART, 'characters', name, name + '_talk.png'))


if __name__ == '__main__':
    main()
