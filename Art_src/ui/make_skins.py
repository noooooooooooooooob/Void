# -*- coding: utf-8 -*-
"""버튼·꼬리표·판의 9조각 그림을 만든다 (원래 크기, 도트 하나 = 1픽셀).

결과: Art_src/ui/1x/skins/*.png  →  upscale.py 가 3배로 키워 Art/ui/ink/skins/ 에 넣는다.
실행: python Art_src/ui/make_skins.py
테마(Scenes/ui/ink_theme.tres)의 StyleBoxTexture 가 이 그림을 쓴다. 그림 둘레 2도트는
마우스를 올렸을 때 나오는 테두리 자리라서 테마에서 expand margin 6 으로 바깥에 그린다.
"""
import math
import os
import random
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '1x', 'skins')
INK, WHITE, EDGE, LAMP, LAMP3 = '#0b0b0e', '#e9ecec', '#8d939d', '#ffb93c', '#b26b12'
BOX, LINE, OFF, OFF_EDGE = '#1c1e24', '#3a3d46', '#2b2d34', '#1d1f24'
B, P = 16, 2  # 덩어리 크기, 둘레 여백


def canvas(w=B, h=B, p=P):
    im = Image.new('RGBA', (w + p * 2, h + p * 2), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def box(d, x, y, w, h, c):
    if w > 0 and h > 0:
        d.rectangle((x, y, x + w - 1, y + h - 1), fill=c)


def ring(d, x, y, w, h, c, inner=INK):
    """덩어리 밖 2도트 테두리. 안쪽 1도트는 먹"""
    box(d, x - 1, y - 2, w + 2, h + 4, c)
    box(d, x - 2, y - 1, w + 4, h + 2, c)
    box(d, x - 1, y - 1, w + 2, h + 2, inner)


def block(name, fill, edge, hover=None, down=False):
    """큰 버튼: 모서리 1도트를 깎고 아래에 두께 3도트"""
    im, d = canvas()
    x = y = P
    if hover:
        ring(d, x, y, B, B, hover)
    if down:
        y += 1
    h = B - (1 if down else 0)
    eh = 2 if down else 3
    box(d, x + 1, y, B - 2, h, fill)
    box(d, x, y + 1, B, h - 2, fill)
    box(d, x, y + h - eh, B, eh - 1, edge)
    box(d, x + 1, y + h - 1, B - 2, 1, edge)
    im.save(os.path.join(OUT, name + '.png'))


def flat(name, fill, edge, hover=None, thin=False):
    """작은 버튼: 네모 덩어리 + 아래 2도트"""
    im, d = canvas()
    if hover and thin:
        box(d, P - 1, P - 1, B + 2, B + 2, hover)
    elif hover:
        ring(d, P, P, B, B, hover)
    box(d, P, P, B, B, fill)
    box(d, P, P + B - 2, B, 2, edge)
    im.save(os.path.join(OUT, name + '.png'))


def cut(d, x, y, w, h, c):
    """왼쪽 끝이 잘린 꼬리표 모양"""
    box(d, x + 3, y, w - 3, h, c)
    box(d, x + 2, y + 1, 1, h - 2, c)
    box(d, x + 1, y + 2, 1, h - 4, c)
    box(d, x, y + 4, 1, h - 8, c)


def tag(name, fill, edge, hole, hover=None, lift=0, h=16):
    """종이 꼬리표: 왼쪽에 끈 구멍. 그림자까지 들어 있다"""
    w = 24
    im = Image.new('RGBA', (w + 4, h + 5), (0, 0, 0, 0))
    sh = Image.new('RGBA', im.size, (0, 0, 0, 0))
    ds, d = ImageDraw.Draw(sh), ImageDraw.Draw(im)
    x, y = 1, 2 - lift
    box(ds, x + 2, y + 3, w - 1, h - 1, (20, 10, 7, 187))  # 게임은 빛의 양으로 섞으므로 시안(.45)보다 진하게
    if hover:
        cut(d, x - 1, y - 1, w + 2, h + 2, hover)
    cut(d, x, y, w, h, fill)
    box(d, x + 2, y + h - 2, w - 4, 2, edge)
    box(d, x + 3, y + h // 2 - 2, 2, 3, hole)
    Image.alpha_composite(sh, im).save(os.path.join(OUT, name + '.png'))


def panel(name, fill, line):
    """설명 쪽지·판: 1도트 테두리, 모서리 깎음"""
    im, d = canvas(12, 12, 1)
    box(d, 0, 1, 14, 12, line)
    box(d, 1, 0, 12, 14, line)
    box(d, 1, 1, 12, 12, fill)
    im.save(os.path.join(OUT, name + '.png'))


def bubble():
    """말풍선: 흰 덩어리에 먹 테두리 1도트, 안팎의 모서리를 깎음. 꼬리는 첫 줄이 상자의 테두리를 덮는다"""
    im, d = canvas(12, 12, 1)
    box(d, 0, 2, 14, 10, INK)
    box(d, 2, 0, 10, 14, INK)
    box(d, 1, 1, 12, 12, INK)
    box(d, 2, 1, 10, 12, WHITE)
    box(d, 1, 2, 12, 10, WHITE)
    im.save(os.path.join(OUT, 'bubble.png'))
    im, d = canvas(11, 8, 0)
    for i in range(8):
        box(d, i // 2, i, 11 - i, 1, INK)
        box(d, 1 + i // 2, i, 9 - i, 1, WHITE)
    im.save(os.path.join(OUT, '..', 'marks', 'bubble_tail.png'))


def frame(name, c, inner=None):
    """고른 카드 둘레 테두리 (가운데는 비어 있음)"""
    im, d = canvas(12, 12, 2)
    box(d, 1, 0, 14, 16, c)
    box(d, 0, 1, 16, 14, c)
    if inner:
        box(d, 1, 1, 14, 14, inner)
    box(d, 2, 2, 12, 12, (0, 0, 0, 0))
    im.save(os.path.join(OUT, name + '.png'))


def dashes(name, c, full=False):
    """종이에 그린 빈 칸: 3도트 긋고 2도트 띄우는 점선 (full = 이어진 줄). 가장자리는 테마에서 이어 붙인다"""
    im, d = canvas(7, 7, 0)
    for i in range(7):
        if full or i % 5 < 3:
            for x, y in ((i, 0), (i, 6), (0, i), (6, i)):
                box(d, x, y, 1, 1, c)
    im.save(os.path.join(OUT, name + '.png'))


def side(name, fill, edge, hover=None):
    """화면 가장자리의 넘기기 버튼: 종이 조각 + 아래 2도트 + 그림자. 왼쪽·위 1도트, 오른쪽·아래 2도트가 둘레 여백"""
    im, d = canvas(19, 19, 0)
    box(d, 2, 2, 16, 16, (20, 10, 7, 187))
    if hover:
        box(d, 0, 0, 18, 18, hover)
    box(d, 1, 1, 16, 16, fill)
    box(d, 1, 15, 16, 2, edge)
    im.save(os.path.join(OUT, name + '.png'))


def card_edge():
    """카드 둘레의 먹 1도트 (모서리 1도트는 깎음). 가운데까지 채워서 카드 종이의 바탕이 된다"""
    im, d = canvas(10, 10, 1)
    box(d, 1, 0, 10, 12, INK)
    box(d, 0, 1, 12, 10, INK)
    im.save(os.path.join(OUT, 'card_edge.png'))


def card_blot():
    """카드 뒷면 가운데의 먹 자국: 가장자리가 거친 둥근 얼룩과 튄 방울"""
    rnd = random.Random(7)
    n = 52
    im = Image.new('RGBA', (n, n), (0, 0, 0, 0))
    waves = [(k, rnd.uniform(0, 6.28), rnd.uniform(.5, 1.6)) for k in (3, 5, 8, 13, 21)]
    for y in range(n):
        for x in range(n):
            dx, dy = x + .5 - n / 2, y + .5 - n / 2
            a = math.atan2(dy, dx)
            r = 17.5 + sum(math.sin(k * a + p) * s for k, p, s in waves)
            if math.hypot(dx, dy) < r:
                im.putpixel((x, y), (11, 11, 14, 255))
    d = ImageDraw.Draw(im)
    for x, y, s in ((5, 15, 2), (45, 37, 3), (41, 8, 2), (9, 41, 1), (47, 24, 1), (20, 2, 1)):
        box(d, x, y, s, s, INK)
    im.save(os.path.join(OUT, '..', 'cards', 'back_blot.png'))


def intent():
    """적 머리 위 할 일 딱지: 먹 바탕, 흰 테두리(씬에서 종류 색으로 물들인다), 아래로 뾰족한 꼬리"""
    def save(im, name):
        im.save(os.path.join(OUT, '..', 'battle', name + '.png'))
    im, d = canvas(9, 9, 0)
    box(d, 1, 0, 7, 9, INK)
    box(d, 0, 1, 9, 7, INK)
    save(im, 'intent_back')
    im, d = canvas(9, 9, 0)
    for r in ((2, 1, 5, 1), (2, 7, 5, 1), (1, 2, 1, 5), (7, 2, 1, 5)):
        box(d, *r, '#ffffff')
    save(im, 'intent_edge')
    im, d = canvas(5, 3, 0)
    box(d, 0, 0, 5, 1, '#ffffff')
    box(d, 1, 0, 3, 2, '#ffffff')
    box(d, 2, 2, 1, 1, '#ffffff')
    box(d, 1, 0, 3, 1, INK)
    box(d, 2, 1, 1, 1, INK)
    save(im, 'intent_tail')


def pointer():
    """열려 있는 줄의 왼쪽에 붙는 세모 뿔 (흰색, 씬에서 물들인다)"""
    im, d = canvas(6, 11, 0)
    for j in range(6):
        box(d, 5 - j, j, 1, 11 - j * 2, '#ffffff')
    im.save(os.path.join(OUT, '..', 'marks', 'row_pointer.png'))


def dots():
    """종이 위 난이도 점 셋: 빈 점 / 켜진 점. TextureProgressBar 가 켜진 그림을 값만큼 왼쪽부터 덮는다"""
    for name, on in (('dots_off', False), ('dots_on', True)):
        im, d = canvas(25, 7, 0)
        for x in (0, 9, 18):
            c = '#8a2a1c' if on else '#b89b69'
            box(d, x + 1, 0, 5, 7, c)
            box(d, x, 1, 7, 5, c)
            if on:
                box(d, x + 2, 1, 2, 1, '#c65a48')
            else:
                box(d, x + 2, 1, 3, 5, '#dcc89a')
                box(d, x + 1, 2, 5, 3, '#dcc89a')
        im.save(os.path.join(OUT, '..', 'marks', name + '.png'))


def check_box():
    """종이 위 목표 줄 앞의 네모 칸"""
    im, d = canvas(8, 8, 0)
    box(d, 0, 0, 8, 8, '#54391d')
    box(d, 1, 1, 6, 6, '#e8d8b0')
    im.save(os.path.join(OUT, '..', 'marks', 'check_box.png'))


def photo_paper():
    """사진 둘레의 흰 인화지: 오른쪽과 아래에 그늘 1도트"""
    im, d = canvas(5, 5, 0)
    box(d, 0, 0, 5, 5, '#efe5cd')
    box(d, 4, 0, 1, 5, '#bfa981')
    box(d, 0, 4, 5, 1, '#a8906a')
    im.save(os.path.join(OUT, 'print.png'))


def cell(name, fill, edge):
    """음량 막대의 칸 하나: 12도트 + 사이 2도트. 테마가 옆으로 이어 붙인다"""
    im, d = canvas(14, 15, 0)
    box(d, 0, 0, 12, 13, fill)
    box(d, 0, 13, 12, 2, edge)
    im.save(os.path.join(OUT, name + '.png'))


def main():
    os.makedirs(OUT, exist_ok=True)
    pointer()
    intent()
    dots()
    check_box()
    photo_paper()
    block('button', WHITE, EDGE)
    block('button_hover', WHITE, EDGE, hover=LAMP)
    block('button_pressed', WHITE, EDGE, hover=LAMP, down=True)
    block('button_disabled', OFF, OFF_EDGE)
    block('lamp', LAMP, LAMP3)
    block('lamp_hover', LAMP, LAMP3, hover=WHITE)
    block('lamp_pressed', LAMP, LAMP3, hover=WHITE, down=True)
    flat('small', WHITE, EDGE)
    flat('small_hover', WHITE, EDGE, hover=LAMP)
    flat('small_on', LAMP, LAMP3)
    flat('small_on_hover', LAMP, LAMP3, hover=WHITE)
    flat('small_disabled', '#24262c', '#17181c')
    flat('quiet', BOX, '#6b717d')
    flat('quiet_hover', BOX, LAMP, hover=LAMP, thin=True)
    flat('quiet_on', LAMP, LAMP3)
    flat('quiet_disabled', BOX, '#2f323a')
    flat('seg', '#24262c', '#3f434d')
    flat('seg_hover', '#24262c', '#3f434d', hover=LAMP, thin=True)
    flat('seg_on', LAMP, LAMP3)
    cell('level_on', LAMP, LAMP3)
    cell('level_off', OFF, OFF_EDGE)
    canvas(1, 1, 0)[0].save(os.path.join(OUT, 'none.png'))  # 빈 그림: 음량 막대의 손잡이를 없앤다
    tag('tag', '#dcc89a', '#a8916a', '#6b4a30')
    tag('tag_hover', '#dcc89a', '#a8916a', '#6b4a30', hover=WHITE, lift=1)
    tag('tag_lamp_hover', '#dcc89a', '#a8916a', '#6b4a30', hover=LAMP, lift=1)
    tag('tag_on', LAMP, LAMP3, LAMP3, lift=1)
    tag('tag_near', LAMP, LAMP3, LAMP3, h=20)
    tag('tag_near_hover', LAMP, LAMP3, LAMP3, hover=WHITE, h=20)
    # 공허 지도의 이름표: 평소 / 올림 / 고름
    flat('map_tag', '#e8dcb9', '#a8916a')
    flat('map_tag_hover', '#e8dcb9', '#a8916a', hover=WHITE, thin=True)
    flat('map_tag_on', LAMP, LAMP3)
    # 일지의 넘기기 버튼: 평소 / 올림
    side('side', '#dcc89a', '#a8916a')
    side('side_hover', LAMP, LAMP3, hover=WHITE)
    # 사원 명부의 장비 칸: 비었음 / 착용함
    dashes('dashes', '#8a6d42')
    dashes('dashes_full', '#8a6d42', full=True)
    panel('tip', INK, LINE)
    panel('tip_strong', INK, '#5b5f6b')
    bubble()
    frame('select', LAMP, INK)
    frame('select_white', '#fff3d0', INK)
    card_edge()
    card_blot()


if __name__ == '__main__':
    main()
