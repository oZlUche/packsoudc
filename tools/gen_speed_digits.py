"""倍速键的字 assets/ui/replay/speed_<1|2|4> 与 speed_digit_<1|2|4>{,_hover,_pressed}.png。
跑法：python3 tools/gen_speed_digits.py　底用 speed_1，抹掉中间的字，再写同色同描边的字。
罗马那套上下连成横梁（作者 2026-12-30 选的），免得 2 倍看着像暂停键。"""
from PIL import Image

DIR = "assets/ui/replay/"
INK = (117, 219, 211, 255)
RIM = (48, 36, 26, 255)
GLYPHS = {   # 每格 2×2 像素
    1: ["..##..", ".###..", "####..", "..##..", "..##..", "..##..", "..##..", "######"],
    2: [".####.", "######", "##..##", "...###", "..###.", ".###..", "######", "######"],
    4: ["...##.", "..###.", ".####.", "##.##.", "######", "######", "...##.", "...##."],
}


def roman(n):
    """罗马数字：上下两道横梁连住所有竖笔。返回要涂的像素。"""
    cells = set()

    def bar(x0, x1, y0, y1):
        cells.update((x, y) for x in range(x0, x1) for y in range(y0, y1))
    left, right = {1: (15, 26), 2: (11, 29), 4: (9, 32)}[n]
    bar(left, right, 12, 14)
    bar(left, right, 27, 29)
    for x in {1: (19,), 2: (14, 23), 4: (11,)}[n]:
        bar(x, x + 3, 12, 29)
    if n == 4:
        for y in range(14, 27):
            t = (y - 14) / 12
            for w in range(3):
                cells.add((round(17 + 4 * t) + w, y))
                cells.add((round(27 - 4 * t) + w, y))
    return cells


def digit(n):
    return {(15 + 2 * c + i, 13 + 2 * r + j) for r, row in enumerate(GLYPHS[n]) for c, ch in enumerate(row) if ch == "#" for i in (0, 1) for j in (0, 1)}


for st in ("", "_hover", "_pressed"):
    base = Image.open(f"{DIR}speed_1{st}.png").convert("RGBA")
    dy = 1 if st == "_pressed" else 0
    face = base.getpixel((12, 22 + dy))
    for x in range(14, 29):
        for y in range(9, 33):
            base.putpixel((x, y), face)
    for name, glyph in (("speed_digit", digit), ("speed", roman)):
        for n in GLYPHS:
            im = base.copy()
            cells = {(x, y + dy) for x, y in glyph(n)}
            for x, y in cells:
                for i in (-1, 0, 1):
                    for j in (-1, 0, 1):
                        if (x + i, y + j) not in cells:
                            im.putpixel((x + i, y + j), RIM)
            for c in cells:
                im.putpixel(c, INK)
            im.save(f"{DIR}{name}_{n}{st}.png")
