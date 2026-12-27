"""반짝임 십자별 그림 (Art/vfx/glint_star.png). 저장소 맨 위에서 python Art_src/vfx/make_glint_star.py
9x9 논리 픽셀을 2배로 키움: 흰 가운데, 붉은 끝."""
from PIL import Image
ROWS = ["....d....", "....r....", "....h....", "...hwh...", "drhwwwhrd", "...hwh...", "....h....", "....r....", "....d...."]
COLORS = {".": (0, 0, 0, 0), "d": (158, 24, 42, 255), "r": (238, 60, 70, 255), "h": (255, 150, 130, 255), "w": (255, 240, 230, 255)}
im = Image.new("RGBA", (9, 9))
for y, row in enumerate(ROWS):
    for x, c in enumerate(row):
        im.putpixel((x, y), COLORS[c])
im.resize((18, 18), 0).save("Art/vfx/glint_star.png")
