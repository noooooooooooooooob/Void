"""난간 너머 구름 그림을 좌우가 이어지는 띠로 만든다 (설계 docs/superpowers/specs/2026-12-24-cloud-drift-design.md).

사용: 프로젝트 폴더에서 python Art_src/backgrounds/mountain_shrine/make_cloud_strip.py
같은 구름을 어긋나게 세 겹 놓아, 한 겹의 끝과 빈틈을 다른 겹이 메운다. 구름 그림을 바꾸면 다시 돌린다
"""
from PIL import Image

ART = "Art/backgrounds/battle/mountain_shrine/mountain_shrine_3_clouds"
W, H = 640, 360
# 뒤에서 앞으로, 겹마다 (가로로 민 칸, 아래로 내린 칸). 맨 뒤 겹은 난간 높이의 빈틈과 이음매를 메우는 자리다.
# 양 끝의 높은 구름이 산을 다 가리지 않게 원래보다 낮춘다
LAYERS = [(525, 40), (320, 44), (0, 34)]

src = Image.open(ART + ".png").convert("RGBA")
out = Image.new("RGBA", (W, H))
for dx, dy in LAYERS:
    for turn in (-W, 0):
        layer = Image.new("RGBA", (W, H))
        layer.paste(src, (dx + turn, dy))
        out.alpha_composite(layer)
out.save(ART + "_strip.png")
