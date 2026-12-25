"""搜索界面【再搜】那颗大键的三态图：底签取自 `take_all`，火漆换成一只沙漏（作者 12-25）。
    python3 tools/gen_search_again.py
"""
from pathlib import Path
from PIL import Image, ImageDraw

DIR = Path(__file__).resolve().parent.parent / "assets/ui/bronze"
K = 8                # 画大再缩
SEAL_END = 104       # 火漆占到哪一列；签身从这里往右照抄
PLATE_X = 54         # 签身往左补到火漆的中心
CENTER = (54, 50)
OUTLINE, WOOD, WOOD_HI, WOOD_LO = "#2a1a12", "#b07a35", "#dcae5c", "#7d5122"
GLASS, SHINE, SAND, SAND_LO = "#d5e3dc", "#f8fbf5", "#e9b445", "#c98a2b"


def hourglass() -> Image.Image:
    w, h = 64, 88
    im = Image.new("RGBA", (w * K, h * K))
    d = ImageDraw.Draw(im)

    def poly(points, fill):
        d.polygon([(x * K, y * K) for x, y in points], fill=fill)

    def box(x0, y0, x1, y1, r, fill):
        d.rounded_rectangle((x0 * K, y0 * K, x1 * K, y1 * K), r * K, fill=fill)

    def half(y: float) -> float:     # 玻璃在这一行的半宽：两头鼓，腰细
        t = min(1.0, abs(y - 44) / 26)
        return 2.6 + 17.4 * (t * t * (3 - 2 * t)) ** 0.8

    def bulb(y0, y1, grow, fill):
        ys = [y0 + (y1 - y0) * i / 60 for i in range(61)]
        poly([(32 - half(y) - grow, y) for y in ys] + [(32 + half(y) + grow, y) for y in reversed(ys)], fill)

    for x in (8, 51):     # 两根立柱
        box(x - 2.5, 10, x + 7.5, 78, 2, OUTLINE)
        box(x, 10, x + 5, 78, 1, WOOD)
        box(x, 10, x + 1.8, 78, 0.8, WOOD_HI)
    bulb(12, 76, 2.6, OUTLINE)
    bulb(12, 76, 0, GLASS)
    bulb(27, 44, -2, SAND)
    box(31, 42, 33, 66, 0.5, SAND)
    poly([(14.5, 74), (20, 66), (32, 58), (44, 66), (49.5, 74)], SAND)
    poly([(14.5, 74), (17, 70), (47, 70), (49.5, 74)], SAND_LO)
    poly([(17, 16), (20.5, 16), (21.5, 25), (19, 23)], SHINE)
    for y in (2, 74):     # 上下木托
        box(1, y, 63, y + 12, 4, OUTLINE)
        box(3.5, y + 2.5, 60.5, y + 9.5, 2.5, WOOD)
        box(5, y + 2.8, 59, y + 4.8, 1, WOOD_HI)
        box(5, y + 7.8, 59, y + 9.3, 0.8, WOOD_LO)
    return im.resize((w, h), Image.LANCZOS)


def main() -> None:
    glass = hourglass()
    for state in ("", "_hover", "_pressed"):
        src = Image.open(DIR / f"take_all{state}.png").convert("RGBA")
        out = Image.new("RGBA", src.size)
        out.paste(src.crop((SEAL_END, 0, *src.size)), (SEAL_END, 0))
        out.paste(src.crop((SEAL_END, 0, SEAL_END + 1, src.height)).resize((SEAL_END - PLATE_X, src.height)), (PLATE_X, 0))
        drop = 2 if state == "_pressed" else 0
        mark = glass
        if state == "_pressed":
            mark = Image.merge("RGBA", [c.point(lambda v: int(v * 0.86)) for c in glass.split()[:3]] + [glass.split()[3]])
        elif state == "_hover":
            mark = Image.merge("RGBA", [c.point(lambda v: min(255, int(v * 1.08))) for c in glass.split()[:3]] + [glass.split()[3]])
        out.alpha_composite(mark, (CENTER[0] - glass.width // 2, CENTER[1] - glass.height // 2 + drop))
        out.save(DIR / f"search_again{state}.png")


if __name__ == "__main__":
    main()
