"""상태 기호 중 새로 그린 것 (흰 도트 그림). 실행: python make_icons.py → 1x/icons/ 에 저장, 그다음 upscale.py icons"""
import os
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ICONS = {
    # 집중: 초점 괄호
    'focus': ['##.....##', '#.......#', '...###...', '..##.##..', '..#...#..', '..##.##..', '...###...', '#.......#', '##.....##'],
    # 무리의 본능: 늑대 얼굴
    'pack': ['#.......#', '##.....##', '#########', '##.###.##', '#########', '.#######.', '..##.##..', '...###...', '....#....'],
    # 광폭(상태 칸용): 다리가 짧은 짐승 머리. 원래 기호는 11칸이라 밑줄에 닿는다
    'beast_s': ['#........#', '##......##', '###....###', '.########.', '#..####..#', '##.####.##', '##########', '.########.', '..#.##.#..', '..#.##.#..'],
    # 글쇠 이름: 버튼 오른쪽에 붙는 작은 글씨 (Galmuri7 모양)
    'esc': ['###..###..###', '#...#....#...', '#...#....#...', '###..##..#...', '#......#.#...', '#......#.#...', '###.###...###'],
}


def main():
    out = os.path.join(HERE, '1x', 'icons')
    for name, rows in ICONS.items():
        w, h = max(map(len, rows)), len(rows)
        im = Image.new('RGBA', (w, h))
        for y, row in enumerate(rows):
            for x, c in enumerate(row):
                if c == '#':
                    im.putpixel((x, y), (255, 255, 255, 255))
        im.save(os.path.join(out, name + '.png'))


if __name__ == '__main__':
    main()
