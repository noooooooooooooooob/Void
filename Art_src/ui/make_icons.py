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

# 큰 버튼 안의 글쇠 딱지: 꽉 찬 네모에서 글자를 도려낸다 (버튼 글자색으로 물들면 글자 자리에 버튼 색이 비친다).
# 맨 아래 1도트는 비워 둔다: 높이가 홀수 도트라야 버튼 가운데에 놓아도 반 도트씩 어긋나지 않는다
KEYS = {'key_esc': 'esc'}


def key(rows):
    w = max(map(len, rows)) + 8
    out = ['#' * w] * 3
    for row in rows:
        out.append('####' + ''.join('.' if c == '#' else '#' for c in row.ljust(w - 8, '.')) + '####')
    return out + ['#' * w] * 2 + ['.' * w]


def main():
    out = os.path.join(HERE, '1x', 'icons')
    ICONS.update({name: key(ICONS[of]) for name, of in KEYS.items()})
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
