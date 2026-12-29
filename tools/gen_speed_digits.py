"""倍速键的阿拉伯数字版 assets/ui/replay/speed_digit_<1|2|4>{,_hover,_pressed}.png。
跑法：python3 tools/gen_speed_digits.py　底用罗马那套 speed_1，抹掉中间的字，写上同色同描边的数字。"""
from PIL import Image

DIR = "assets/ui/replay/"
INK = (117, 219, 211, 255)
RIM = (48, 36, 26, 255)
GLYPHS = {   # 每格 2×2 像素
    1: ["..##..", ".###..", "####..", "..##..", "..##..", "..##..", "..##..", "######"],
    2: [".####.", "######", "##..##", "...###", "..###.", ".###..", "######", "######"],
    4: ["...##.", "..###.", ".####.", "##.##.", "######", "######", "...##.", "...##."],
}
for st in ("", "_hover", "_pressed"):
    base = Image.open(f"{DIR}speed_1{st}.png").convert("RGBA")
    dy = 1 if st == "_pressed" else 0
    face = base.getpixel((12, 22 + dy))
    for x in range(14, 27):
        for y in range(9, 33):
            base.putpixel((x, y), face)
    for n, rows in GLYPHS.items():
        im = base.copy()
        cells = {(15 + 2 * c + i, 13 + dy + 2 * r + j) for r, row in enumerate(rows) for c, ch in enumerate(row) if ch == "#" for i in (0, 1) for j in (0, 1)}
        for x, y in cells:
            for i in (-1, 0, 1):
                for j in (-1, 0, 1):
                    if (x + i, y + j) not in cells:
                        im.putpixel((x + i, y + j), RIM)
        for c in cells:
            im.putpixel(c, INK)
        im.save(f"{DIR}speed_digit_{n}{st}.png")
