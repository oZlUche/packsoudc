"""羊皮纸底的贴图（ui/widgets/parchment_style.gd 用）：纸身一张、四边和四角一张、角花一张。全部程序画，改样子改这里再跑一遍。

    python3 tools/gen_parchment.py [输出目录，默认 assets/ui/kit/parchment]

都按两倍尺寸画，游戏里按一半摆，2K 屏上不糊。
- body.png   512 见方的纸纹，上下左右接得上；四周多画 GUT 像素接续的纹，平铺时没有缝
- <边>.png   上、下、左、右各 8 段（每段 48 长，段与段的接头高度相同，随便排都接得上），最下一行是四个角
- flourish.png  四个角花
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

K = 2                 # 画多大
SEG = 48              # 一段边多长，也是角的边长
OUT = 6               # 影子往外伸多少
BAND = 40             # 边的纹路往里伸多少
KIND = 8              # 每边几段
GUT = 2               # 每块四周多画几个像素
BODY = 512
INSET = 9             # 纸身从外框往里缩多少（毛边的缺口不会比这更深）
NODE = 3.5            # 接头处毛边的深度
PAPER = np.array([236, 221, 182], float)
BURN = np.array([158, 108, 54], float)
INK = np.array([84, 56, 28], float)


def periodic(n, cells, rng):
    """n 见方、首尾相接的平滑噪声，约 -1..1"""
    f = np.fft.fftfreq(n) * n
    r = np.hypot(f[:, None], f[None, :])
    spec = np.fft.fft2(rng.normal(size=(n, n))) * np.exp(-((r - cells) / (cells * 0.6)) ** 2)
    out = np.fft.ifft2(spec).real
    return out / (np.abs(out).max() + 1e-9)


def body(rng):
    n = BODY * K
    tone = 7.0 * periodic(n, 3, rng) + 4.5 * periodic(n, 9, rng) + 2.2 * periodic(n, 36, rng) + 1.6 * periodic(n, 220, rng)
    warm = periodic(n, 4, rng)
    img = PAPER + tone[..., None] * np.array([0.8, 1.0, 1.35])
    img += warm[..., None] * np.array([1.5, -0.5, -5.0])
    # 皮子上的细毛丝和毛孔：画在九宫里再取中间，跨边的自然接上
    veil = Image.new("L", (n, n), 128)
    d = ImageDraw.Draw(veil)

    def wrapped(pts, tint, width):
        for ox in (-n, 0, n):
            for oy in (-n, 0, n):
                d.line([(x + ox, y + oy) for x, y in pts], fill=tint, width=width)

    for _ in range(1500):
        x, y = rng.uniform(0, n, 2)
        a = rng.normal(0.25, 0.9)
        bend = rng.normal(0, 0.05)
        pts = []
        for _s in range(int(rng.integers(5, 16))):
            pts.append((x, y))
            x += np.cos(a) * 5
            y += np.sin(a) * 5
            a += bend
        wrapped(pts, int(rng.choice([98, 108, 156, 166])), 1 if rng.random() < 0.8 else 2)
    for _ in range(34):       # 一簇一簇的毛孔
        cx, cy = rng.uniform(0, n, 2)
        for _p in range(int(rng.integers(10, 34))):
            x, y = cx + rng.normal(0, 34), cy + rng.normal(0, 24)
            wrapped([(x, y), (x + 1.5, y + 1)], 62, 2)
    v = np.asarray(veil, float)
    pad = np.pad(v, 8, mode="wrap").astype(np.uint8)
    v = np.asarray(Image.fromarray(pad).filter(ImageFilter.GaussianBlur(0.8)), float)[8:-8, 8:-8] - 128
    img += v[..., None] * np.array([0.22, 0.24, 0.27])
    img = np.pad(img, ((GUT, GUT), (GUT, GUT), (0, 0)), mode="wrap")
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")


def wave(rng, amp, lo=1.2, hi=INSET - 1.5):
    """一段毛边的深浅（长度 SEG，两头都是 NODE、都是平的），返回可采样的函数"""
    ph = rng.uniform(0, 6.28, 7)
    w = amp * rng.uniform(0.4, 1.0, 7) / np.arange(1, 8) ** 0.55
    nick = rng.uniform(12, 36), (rng.uniform(1.5, 3.0) if rng.random() < 0.4 else 0.0) * amp

    def f(x):
        win = np.sin(np.pi * np.clip(x / SEG, 0, 1)) ** 2
        win = np.minimum(1.0, win * 2.2)
        y = sum(w[i] * np.sin(x * 2 * np.pi * (i + 1.3) / 30 + ph[i]) for i in range(7))
        y = y + nick[1] * np.exp(-((x - nick[0]) / 2.2) ** 2)
        return np.clip(NODE + y * win, lo, hi)
    return f


def soak(rng):
    """这一段边上焦黄往里渗多深，两头都是 1"""
    a, p = rng.uniform(0.1, 0.75), rng.uniform(0, 6.28)
    return lambda x: 1 + a * np.sin(np.pi * np.clip(x / SEG, 0, 1)) ** 2 * (1 + 0.6 * np.sin(x / 7 + p))


def paint(depth, deep, low, spread, rng):
    """depth = 离毛边多远（负的在纸外）；deep = 离外框多远（往里渗的颜色按它算，不跟着毛边的锯齿拉出丝来）；
    low = 朝下朝右的程度 0..1（影子和暗边重些）"""
    aa = np.clip(depth * K + 0.5, 0, 1)
    d = np.maximum(depth, 0)
    deep = np.maximum(deep - NODE, 0)
    grain = rng.normal(0, 2.0, depth.shape)
    paper_a = np.clip(1 - (deep + NODE - INSET - 1) / 9.0, 0, 1)
    burn_a = (0.40 + 0.14 * low) * np.exp(-d / (3.4 * spread)) + 0.22 * np.exp(-deep / (11.0 * spread))
    burn_a *= np.clip((BAND - 4 - NODE - deep) / 14, 0, 1)
    ink_a = np.clip(1.5 - d, 0, 1) * (0.78 + 0.14 * low)
    lit = np.exp(-((d - 2.5) / 0.8) ** 2) * 0.5 * (1 - low)       # 受光那边的纸有一道厚度的亮棱
    rgb = np.repeat((PAPER + 0)[None, None], depth.shape[0], 0).repeat(depth.shape[1], 1) + grain[..., None]
    a = paper_a
    for col, al in ((BURN, burn_a), (np.array([255, 246, 218.0]), lit), (INK, ink_a)):
        na = al + a * (1 - al)
        rgb = (col * al[..., None] + rgb * (a * (1 - al))[..., None]) / np.maximum(na, 1e-6)[..., None]
        a = na
    shade = (0.10 + 0.30 * low) * np.exp(np.minimum(depth, 0) / (1.0 + 1.3 * low)) * np.clip((OUT + depth) / 1.5, 0, 1)
    out_a = a * aa + shade * (1 - aa)
    rgb = (rgb * (a * aa)[..., None] + np.array([38, 24, 12.0]) * (shade * (1 - aa))[..., None]) / np.maximum(out_a, 1e-6)[..., None]
    return np.dstack([rgb, out_a * 255])


def grid(w, h, x0, y0):
    """w × h（游戏里的大小）加上 GUT 的像素中心坐标"""
    xs = (np.arange(-GUT, w * K + GUT) + 0.5) / K + x0
    ys = (np.arange(-GUT, h * K + GUT) + 0.5) / K + y0
    return np.meshgrid(xs, ys)


def stitches(tile, x, y, along, depth_of):
    """缝边：皮绳从针眼绕过纸边。along = 沿边的坐标，depth_of = 往里的深度"""
    step = 12.0
    u = (along % step) - step / 2
    slant = u + (depth_of - 6) * 0.28
    on = np.clip((1.9 - np.abs(slant)) * K + 0.5, 0, 1) * np.clip((depth_of + 1.5) * K, 0, 1) * np.clip((13 - depth_of) * K, 0, 1)
    core = np.clip((1.1 - np.abs(slant + 0.3)) * K + 0.5, 0, 1)
    cord = np.array([92, 52, 28.0]) * (1 - core[..., None]) + np.array([168, 104, 58.0]) * core[..., None]
    hole = np.clip((2.0 - np.hypot(u + 1.96, depth_of - 13)) * K + 0.5, 0, 1)
    for col, al in ((np.array([58, 34, 18.0]), hole), (cord, on)):
        a = tile[..., 3] / 255
        na = al + a * (1 - al)
        tile[..., :3] = (col * al[..., None] + tile[..., :3] * (a * (1 - al))[..., None]) / np.maximum(na, 1e-6)[..., None]
        tile[..., 3] = na * 255


def edges(seed, amp, stitched=False):
    rng = np.random.default_rng(seed)
    lw, lh = SEG * K + 2 * GUT, (BAND + OUT) * K + 2 * GUT
    cw = (SEG + OUT) * K + 2 * GUT
    sheet = np.zeros((lh * 2 + lw * 2 + cw, max(lw, lh) * KIND, 4))
    for i in range(KIND):
        for side in range(4):       # 上 下 左 右
            f, s = wave(rng, amp), soak(rng)
            if side < 2:
                x, y = grid(SEG, BAND + OUT, 0, -OUT if side == 0 else -BAND)
                along, dep = x, (y if side == 0 else -y)
            else:
                x, y = grid(BAND + OUT, SEG, -OUT if side == 2 else -BAND, 0)
                along, dep = y, (x if side == 2 else -x)
            d = dep - f(along)
            tile = paint(d, dep, np.full(d.shape, [0.0, 1.0, 0.15, 0.8][side]), s(along), rng)
            if stitched:
                stitches(tile, x, y, along, dep)
            r = [0, lh, 2 * lh, 2 * lh + lw][side]
            c = i * (lw if side < 2 else lh)
            sheet[r:r + tile.shape[0], c:c + tile.shape[1]] = tile
    for i in range(4):              # 左上 右上 左下 右下
        fx, fy = i % 2, i // 2
        x, y = grid(SEG + OUT, SEG + OUT, -SEG if fx else -OUT, -SEG if fy else -OUT)
        u, v = (-x if fx else x), (-y if fy else y)
        ft, fl = wave(rng, amp * 0.8, 2.0, 6.0), wave(rng, amp * 0.8, 2.0, 6.0)
        dv, du = v - ft(u), u - fl(v)
        r = 7.0
        both = (du < r) & (dv < r)
        d = np.where(both, r - np.hypot(r - du, r - dv), np.minimum(du, dv))
        du0, dv0 = u - NODE, v - NODE
        deep = np.where((du0 < 14) & (dv0 < 14), 14 - np.hypot(14 - du0, 14 - dv0), np.minimum(du0, dv0)) + NODE
        # 朝哪边：靠上边算上，靠左边算左，中间过渡
        t = np.clip((du - dv) / 14 + 0.5, 0, 1)
        t = t * t * (3 - 2 * t)
        low = t * (1.0 if fy else 0.0) + (1 - t) * (0.8 if fx else 0.15)
        tile = paint(d, deep, low, np.ones(d.shape), rng)
        if stitched:
            m1, m2 = (u > 15) & (v < 16), (v > 15) & (u < 16)
            for m, al, dp in ((m1, x, v), (m2, y, u)):
                part = tile.copy()
                stitches(part, x, y, al, dp)
                tile[m] = part[m]
        top = 2 * lh + 2 * lw
        sheet[top:top + cw, i * cw:(i + 1) * cw] = tile
    return Image.fromarray(np.clip(sheet, 0, 255).astype(np.uint8), "RGBA")


def flourish():
    """手抄本的角花：一根藤从角上往两边卷出去，几片叶子，角上一颗朱红的籽。FL 见方，画在左上角，另外三个翻过去"""
    fl, q = 44, 8
    im = Image.new("RGBA", (fl * q, fl * q), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ink, red = (122, 78, 36, 255), (168, 50, 42, 255)

    def stroke(pts, w0, w1):
        for i, (x, y) in enumerate(pts):
            w = (w0 + (w1 - w0) * i / len(pts)) * q / 2
            d.ellipse([x * q - w, y * q - w, x * q + w, y * q + w], fill=ink)

    def leaf(x, y, ang, ln, wd):
        t = np.linspace(0, 1, 24)
        half = wd * np.sin(np.pi * t ** 0.8)
        px, py = ln * t, half
        pts = [(a, b) for a, b in zip(px, py)] + [(a, -b) for a, b in zip(px[::-1], py[::-1])]
        c, s = np.cos(ang), np.sin(ang)
        d.polygon([((x + a * c - b * s) * q, (y + a * s + b * c) * q) for a, b in pts], fill=ink)

    def arm(flip):
        g = (lambda p: [(b, a) for a, b in p]) if flip else (lambda p: p)
        t = np.linspace(0, 1, 300)
        vine = [(5 + 27 * k, 5 + 5.5 * np.sin(np.pi * k * 1.05)) for k in t]
        stroke(g(vine), 1.9, 1.3)
        ex, ey = vine[-1]
        curl = [(ex + 3.6 * (1 - k * 0.75) * np.sin(k * 8.2), ey + 3.6 - 3.6 * (1 - k * 0.75) * np.cos(k * 8.2)) for k in t]
        stroke(g(curl), 1.3, 1.0)
        for k, ang, ln in ((0.22, 0.15, 7.0), (0.42, 1.25, 7.5), (0.60, -0.75, 6.0), (0.78, 0.9, 5.5)):
            x, y = vine[int(k * 299)]
            leaf(*((y, x, np.pi / 2 - ang) if flip else (x, y, ang)), ln, 1.7)

    arm(False)
    arm(True)
    d.ellipse([1.6 * q, 1.6 * q, 8.4 * q, 8.4 * q], fill=ink)
    d.ellipse([2.9 * q, 2.9 * q, 7.1 * q, 7.1 * q], fill=red)
    one = im.resize((fl * K, fl * K), Image.LANCZOS)
    sheet = Image.new("RGBA", (fl * K * 4 + 8 * GUT, fl * K + 2 * GUT), (0, 0, 0, 0))
    for i in range(4):
        p = one
        if i % 2:
            p = p.transpose(Image.FLIP_LEFT_RIGHT)
        if i // 2:
            p = p.transpose(Image.FLIP_TOP_BOTTOM)
        sheet.paste(p, (i * (fl * K + 2 * GUT) + GUT, GUT))
    return sheet


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "assets/ui/kit/parchment"
    os.makedirs(out, exist_ok=True)
    body(np.random.default_rng(7)).save(f"{out}/body.png")
    edges(11, 1.35).save(f"{out}/torn.png")
    edges(23, 0.55).save(f"{out}/trimmed.png")
    edges(31, 0.22, True).save(f"{out}/stitched.png")
    flourish().save(f"{out}/flourish.png")
    for name in ("body", "torn", "trimmed", "stitched", "flourish"):
        with open(f"{out}/{name}.json", "w") as fp:
            json.dump({"tone": "light"}, fp)
