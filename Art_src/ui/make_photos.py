# -*- coding: utf-8 -*-
"""보드에 붙는 사진을 게임 그림으로 만든다 (원래 크기, 도트 하나 = 1픽셀).

1. 의뢰 게시판·공허 지도의 장소 사진: 전투 배경과 적 그림으로 (PHOTOS)
2. 일지의 지나온 장면 사진: 컷신 배경으로 (SCENES)

의뢰마다 두 장:
  <장소>.png       210×128  그 장소의 바닥에 적들이 서 있는 사진 (의뢰서와 장소 쪽지, 아래쪽이 늘 보인다)
  <장소>_note.png   96×36   멀리서 본 풍경 (게시판의 쪽지)
결과: Art_src/ui/1x/requests/  →  upscale.py 가 3배로 키워 Art/ui/ink/requests/ 에 넣는다.
배경이나 적 그림을 바꾸면 다시 돌리고, 새 의뢰는 PHOTOS 에 한 줄을 더한 뒤 의뢰 데이터(RequestData)의 사진 칸에 넣는다.

장면마다 한 장: Art_src/ui/1x/journal/<장면>.png 176×99 → 일지(journal.tscn)의 사진 칸(picture)에 넣는다.
실행: python Art_src/ui/make_photos.py  그다음 python Art_src/ui/upscale.py requests journal
"""
import os
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.join(HERE, '..', '..', 'Art')
OUT = os.path.join(HERE, '1x', 'requests')
JOURNAL = os.path.join(HERE, '1x', 'journal')
W, H = 640, 360           # 배경 한 장 (도트)
BIG, NOTE = (210, 128), (96, 36)
FOOT = 150                # 사진 띠에서 적의 발이 닿는 높이
TALL, SHORT = 58, 44      # 도트로 줄일 적의 키: 앞의 둘 / 셋째
SHRINE = ('shrine_garden/cracked_komainu', 'shrine_garden/vengeful_miko', 'shrine_garden/paper_lantern')
B = 'backgrounds/battle/'


def foes_of(folder, *names):
    return tuple('enemies/%s/%s/%s_idle' % (folder, n, n) for n in names)


# 장소: (배경 겹들, 띠를 자르기 시작하는 높이, 적 그림 셋, 정체를 모르는 적인가, 풍경 사진으로 자를 자리)
PHOTOS = {
    'mountain_shrine': (['mountain_shrine/mountain_shrine_' + n for n in ('1_sky', '2_peaks', '3_clouds', '4_terrace')], 96,
                        SHRINE, False, (205, 8, 640, 198)),
    'neon_city': (['neon_city/neon_city_' + n for n in ('1_sky', '2_far', '3_street', '4_floor')], 120,
                  foes_of('neon_street', 'neon_thug', 'sign_mimic', 'umbrella_assassin'), False, (100, 10, 535, 200)),
    'shrine_garden': (['shrine_garden_far', 'shrine_garden_near'], 110,
                      SHRINE, False, (0, 10, 435, 200)),
    'purple_room': (['purple_room/purple_room_1_far', 'purple_room/purple_room_2_floor'], 110,
                    foes_of('void_mirror', 'afterimage', 'rift_watcher', 'void_hound'), True, (100, 0, 535, 190)),
    'mines': (['mines/mines_1_cavern', 'mines/mines_2_floor'], 100,
              foes_of('amethyst_mine', 'forge_golem', 'crystal_miner', 'crystal_tick'), False, (100, 0, 535, 190)),
    'factory_town': (['factory_town/factory_town_1_skyline', 'factory_town/factory_town_2_street'], 100,
                     foes_of('industrial_rift', 'steam_brute', 'factory_wraith', 'smog_blob'), False, (100, 10, 535, 200)),
    'blue_palace': (['blue_palace/blue_palace_1_far', 'blue_palace/blue_palace_2_floor'], 100,
                    foes_of('dream_cathedral', 'reflected_knight', 'mirror_priest', 'lantern_wisp'), False, (100, 0, 535, 190)),
    'castle': (['castle/castle_1_sky', 'castle/castle_2_islands', 'castle/castle_3_walls', 'castle/castle_4_floor'], 100,
               foes_of('lilac_castle', 'hollow_guard', 'fountain_gargoyle', 'withered_rose'), False, (100, 10, 535, 200)),
    # 첫 원정: 전투 배경과 적 그림이 Art/expedition 에 있다
    'village': (['../../expedition/square'], 92,
                ('expedition/void_hound', 'expedition/rift_watcher', 'expedition/void_hound'), False, (100, 0, 535, 190)),
}

# 일지의 사진: 컷신 배경 그림
SCENES = {'orphanage': 'orphanage_night', 'first_office': 'first_office_inside', 'train': 'train_carriage'}


def art(path):
    return Image.open(os.path.join(ART, path + '.png')).convert('RGBA')


def place(layers):
    """배경 겹을 모두 합친 한 장 (640×360)"""
    im = Image.new('RGBA', (W, H), (185, 166, 200, 255))
    for name in layers:
        a = art(B + name)
        im.alpha_composite(a if a.size == (W, H) else a.resize((W, H), Image.BOX))
    return im


def foe(path, third):
    """적의 첫 장. 64 도트 시트는 그대로 자르고, 크게 그린 그림은 도트로 줄인 뒤 먹 테두리를 두른다"""
    a = art(path)
    dots = a.height == 64
    if dots:
        a = a.crop((0, 0, 64, 64))
    a = a.crop(a.getchannel('A').point(lambda v: 255 if v > 90 else 0).getbbox())
    if dots:
        return a
    h = SHORT if third else TALL
    a = a.convert('RGBa').resize((round(a.width * h / a.height), h), Image.BOX).convert('RGBA')
    m = a.getchannel('A').point(lambda v: 255 if v > 120 else 0)
    a.putalpha(m)
    big = Image.new('L', (a.width + 2, a.height + 2))
    big.paste(m, (1, 1))
    out = Image.new('RGBA', big.size)
    out.paste((20, 18, 26, 255), (0, 0), big.filter(ImageFilter.MaxFilter(3)))
    out.alpha_composite(a, (1, 1))
    return out


def print_paper(im, k):
    """오래된 사진: 채도를 k 만큼 빼고 따뜻하게"""
    grey = im.convert('L').convert('RGB')
    im = Image.blend(im.convert('RGB'), grey, k)
    return im.point([min(255, int(v * c * .96 + 8)) for c in (1.06, .98, .84) for v in range(256)])


def main():
    os.makedirs(OUT, exist_ok=True)
    for key, (layers, top, foes, unknown, view) in PHOTOS.items():
        back = place(layers)
        im = back.crop((0, top, W, top + 178))
        shade = Image.new('RGBA', im.size)
        d = ImageDraw.Draw(shade)
        spots = [(352 + i * 52 - (12 if foes is SHRINE and i == 2 else 0), FOOT - (6 if i == 1 else 0)) for i in range(3)]
        for x, y in spots:
            d.rectangle((x - 14, y - 2, x + 14, y + 1), fill=(10, 8, 14, 110))
        im.alpha_composite(shade)
        for i, path in enumerate(foes):
            f = foe(path, i == 2)
            if unknown:   # 아직 정체를 모르는 적은 그림자로만
                dark = Image.new('RGBA', f.size, (14, 10, 20, 255))
                dark.putalpha(f.getchannel('A'))
                f = dark
            x, y = spots[i]
            im.alpha_composite(f, (x - f.width // 2, y - f.height))
        photo = im.crop((292, 156 - BIG[1], 292 + BIG[0], 156)).convert('RGB')
        photo = Image.blend(photo, Image.new('RGB', BIG, (216, 168, 96)), .1)
        photo.save(os.path.join(OUT, key + '.png'))
        # 풍경: 넓게 잘라 줄이고 도트를 또렷하게
        small = back.crop(view).convert('RGB').resize((NOTE[0], 42), Image.BOX).filter(ImageFilter.UnsharpMask(1, 60, 0))
        print_paper(small.crop((0, 3, NOTE[0], 39)), .3).save(os.path.join(OUT, key + '_note.png'))
    os.makedirs(JOURNAL, exist_ok=True)
    for key, name in SCENES.items():
        im = art('backgrounds/cutscenes/' + name).convert('RGB').resize((176, 99), Image.BOX).filter(ImageFilter.UnsharpMask(1, 50, 0))
        print_paper(im, .3).save(os.path.join(JOURNAL, key + '.png'))
    print('사진', len(PHOTOS) * 2 + len(SCENES))


if __name__ == '__main__':
    main()
