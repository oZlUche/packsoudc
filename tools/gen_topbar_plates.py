"""Top-bar readout plates + satiety bowl (2x art, drawn at 0.5).
Run: python3 tools/gen_topbar_plates.py [outdir]  -> plate_a/b/c.png (three-slice, end 28 px), meal.png, meal_empty.png
Shapes follow the knobs: chamfered corners, light from the top left, bevel on the outer ring."""
import sys, random
from PIL import Image, ImageDraw, ImageFilter
OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/ui/hud/topbar2"
K = 4
W, H = 88, 96     # 2x px: 44 x 48 design px


def octo(d, x0, y0, x1, y1, c, fill):
    x0, y0, x1, y1, c = [v * K for v in (x0, y0, x1, y1, c)]
    d.polygon([(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)], fill=fill)


def canvas():
    im = Image.new("RGBA", (W * K, H * K), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def done(im, name, size=(W, H)):
    im.resize(size, Image.LANCZOS).save(f"{OUT}/{name}.png")


def rivets(d, dark, light):
    for y in (H / 2,):
        for x in (11, W - 12):
            d.polygon([((x + dx) * K, (y + dy) * K) for dx, dy in ((0, -4.4), (4.4, 0), (0, 4.4), (-4.4, 0))], fill=dark)
            d.polygon([((x + dx) * K, (y + dy) * K) for dx, dy in ((0, -2.2), (2.2, 0), (0, 2.2), (-2.2, 0))], fill=light)


def plate_a():     # raised stone tablet, same ring as the knobs
    im, d = canvas()
    octo(d, 3, 5, W - 1, H - 1, 14, "#fff6df")
    octo(d, 1, 3, W - 3, H - 3, 14, "#a98a66")
    octo(d, 5, 7, W - 7, H - 7, 12, "#7d6145")
    octo(d, 7, 9, W - 9, H - 9, 11, "#fff3d8")
    octo(d, 9, 11, W - 9, H - 9, 10, "#f0e0c2")
    done(im, "plate_a")


def plate_b():     # recess cut into the slab
    im, d = canvas()
    octo(d, 2, 4, W, H, 14, "#fbf0d8")
    octo(d, 1, 2, W - 2, H - 3, 14, "#8d7356")
    octo(d, 4, 6, W - 4, H - 5, 12, "#b49a78")
    octo(d, 6, 10, W - 5, H - 6, 11, "#cdb795")
    rivets(d, "#8d7356", "#e9d9b8")
    done(im, "plate_b")


def plate_c():     # basalt tablet with a bronze line, same as legend / belt
    im, d = canvas()
    octo(d, 2, 4, W, H, 14, "#fbf0d8")
    octo(d, 1, 2, W - 2, H - 3, 14, "#2a211c")
    octo(d, 4, 5, W - 5, H - 6, 12, "#b98c50")
    octo(d, 7, 8, W - 8, H - 9, 11, "#2f2825")
    rivets(d, "#b98c50", "#f0d196")
    done(im, "plate_c")


def bowl(name, full):
    s = 72
    im = Image.new("RGBA", (s * K, s * K), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    e = lambda x0, y0, x1, y1, f: d.ellipse([v * K for v in (x0, y0, x1, y1)], fill=f)
    line, clay, shade, lip = ("#4a2413", "#c56a38", "#9c4d26", "#e29a5c") if full else ("#3a2d25", "#8d7a69", "#6f5e50", "#b3a18e")
    if full:     # heaped stew above the rim
        e(13, 12, 59, 52, line)
        e(16, 15, 56, 49, "#e0b04c")
        e(20, 18, 36, 32, "#f0cc72")
        e(36, 20, 48, 32, "#8b3f22"); e(38, 21, 46, 29, "#b65a30")
        e(24, 26, 34, 35, "#6f8b3a")
    body = Image.new("L", im.size, 0)
    bd = ImageDraw.Draw(body)
    bd.chord([5 * K, 2 * K, 67 * K, 64 * K], 0, 180, fill=255)
    bd.rectangle([25 * K, 58 * K, 47 * K, 67 * K], fill=255)
    im.paste(line, (0, 0), body)
    inner = Image.new("L", im.size, 0)
    bi = ImageDraw.Draw(inner)
    bi.chord([8 * K, 4 * K, 64 * K, 61 * K], 0, 180, fill=255)
    bi.rectangle([28 * K, 58 * K, 44 * K, 64 * K], fill=255)
    im.paste(shade, (0, 0), inner)
    lit = Image.new("L", im.size, 0)
    ImageDraw.Draw(lit).chord([8 * K, 4 * K, 54 * K, 57 * K], 0, 180, fill=255)
    im.paste(clay, (0, 0), lit)
    d.rounded_rectangle([3 * K, 31 * K, 69 * K, 41 * K], 5 * K, fill=line)
    d.rounded_rectangle([6 * K, 33.5 * K, 66 * K, 38.5 * K], 2.5 * K, fill=lip)
    done(im, name, (s, s))


plate_a(); plate_b(); plate_c(); bowl("meal", True); bowl("meal_empty", False)
