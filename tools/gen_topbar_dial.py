"""日晷底座 dial_base.png 与顶端栏上缘的绳纹 rope.png（都在 assets/ui/hud/topbar2/）。
跑法：python3 tools/gen_topbar_dial.py　读 bar_tile.png 的石面。桂叶 laurel.png 也在这里画（左边那枝，右边镜像）。
作者 2026-12-29：绳纹贴着屏幕上缘，凸出来、带一点影子，到日晷两侧拐下来沿外缘绕一圈，和另一边连成一根。
rope.png 横着平铺；拐弯和绕晷的那一段画在 dial_base.png 里，两头的花正好对上（那一段的股数取整）。
轴心 (244, 46)、晷面半径 208（图上像素，画的时候缩一半）。"""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

DIR = "assets/ui/hud/topbar2/"
W, H, S = 488, 284, 4
CX, CY = 244.0, 46.0
FACE = 208.0          # 晷面到这里
ROPE_R = 218.0        # 绳子绕晷那一圈的中线
ROPE_Y = 8.0          # 绳子在栏上缘的中线
BEND = 24.0           # 从上缘拐到晷边的弯
DROP = CY - ROPE_Y - BEND     # 弯和半圈之间直着往下的一小段
HALF = 6.0            # 绳子半宽
LAY = 15.0            # 一股占多长
ROPE_H = 24           # rope.png 的高（下面留给影子）
SHADOW = (3.5, 2.0, 0.42)     # 影子往下几像素、多糊、多深
STONE = np.array([222, 209, 183], float)
BASIN = np.array([209, 196, 172], float)
GROOVE = np.array([128, 105, 77], float)
LIGHT = np.array([246, 236, 214], float)
TICK = np.array([138, 118, 94], float)
LEAF = np.array([190, 170, 138], float)
EDGE = np.array([126, 104, 75], float)
DARK = np.array([171, 150, 119], float)
SHADE = np.array([84, 64, 40], float)


def cover(d):
    """有符号距离（正 = 里面）→ 柔化的覆盖率"""
    return np.clip(d + 0.5, 0, 1)


def strands(along, off, up, lay):
    """绳子上一点的颜色与在不在绳上：along 沿绳多远，off 离中线多远（正 = 绳子靠下 / 靠圈外那侧），up 那一侧朝上几分（-1～1）"""
    n = np.clip(off / HALF, -1, 1)
    u = (along + 4.2 * np.sin(n * math.pi / 2)) / lay
    t = u - np.floor(u)
    edge = np.minimum(t, 1 - t) * lay
    bulge = HALF * (0.82 + 0.18 * np.sin(math.pi * t))
    inside = bulge - np.abs(off)
    # 圆鼓鼓的一股：朝上那侧亮，背光那侧暗，股与股之间压一道深缝
    k = np.clip(up * np.abs(n) * 0.9 + 0.35 * (1 - np.abs(n)) + 0.25 * np.sin(math.pi * t) - 0.2, -1, 1)[..., None]
    c = np.where(k > 0, STONE + (LIGHT - STONE) * k, STONE + (DARK - STONE) * -k)
    line = np.clip(1.6 - np.minimum(edge, inside), 0, 1)[..., None]
    return c + (GROOVE - c) * line, (inside > 0).astype(float)


def shrink(c, a):
    """超采样的颜色 / 覆盖 → 图上像素"""
    h, w = a.shape
    a4 = a.reshape(h // S, S, w // S, S)
    c4 = (c * a[..., None]).reshape(h // S, S, w // S, S, 3)
    al = a4.mean((1, 3))
    return c4.sum((1, 3)) / np.maximum(a4.sum((1, 3)), 1e-6)[..., None], al


def shadow_of(a):
    dy, blur, deep = SHADOW
    im = Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(blur))
    im = im.transform(im.size, Image.AFFINE, (1, 0, 0, 0, 1, -dy), Image.BILINEAR)
    return np.asarray(im).astype(float) / 255 * deep


def stack(top, ta, under, ua):
    a = ta + ua * (1 - ta)
    return (top * ta[..., None] + under * (ua * (1 - ta))[..., None]) / np.maximum(a, 1e-6)[..., None], a


def save(rgb, a, name):
    out = np.dstack([rgb, a * 255])
    out[a <= 0.002] = [*STONE, 0]
    Image.fromarray(np.clip(out + 0.5, 0, 255).astype(np.uint8), "RGBA").save(DIR + name)


def rope_tile():
    w = int(LAY) * 8
    ys, xs = np.mgrid[0:ROPE_H * S, -w * S:2 * w * S].astype(float)
    off = (ys + 0.5) / S - ROPE_Y
    c, a = strands((xs + 0.5) / S, off, -np.sign(off), LAY)
    c, a = shrink(c, a)
    rgb, al = stack(c, a, np.broadcast_to(SHADE, c.shape), shadow_of(a))
    save(rgb[:, w:2 * w], al[:, w:2 * w], "rope.png")


def rope_bend():
    """左上缘 → 左弯 → 半圈 → 右弯 → 右上缘，一根到底"""
    pad = 24
    ys, xs = np.mgrid[0:H * S, -pad * S:(W + pad) * S].astype(float)
    x, y = (xs + 0.5) / S - CX, (ys + 0.5) / S
    quarter = BEND * math.pi / 2
    head = quarter + DROP
    total = head * 2 + ROPE_R * math.pi
    lay = total / round(total / LAY)
    ex = ROPE_R + BEND
    side = np.where(x < 0, -1.0, 1.0)
    # 半圈，从左往右走
    ang = np.arctan2(y - CY, x)                       # 0 = 右，π/2 = 下，π = 左
    arc = y >= CY
    along = head + (math.pi - ang) * ROPE_R
    off = np.hypot(x, y - CY) - ROPE_R                # 正 = 圈外
    up = -np.sin(ang) * np.sign(off)
    # 两个弯：弯心在 (±ex, CY)
    bend_y = CY - DROP
    bx, by = x - side * ex, y - bend_y
    fall = (~arc) & (y >= bend_y)
    fall_along = np.where(side < 0, quarter + y - bend_y, total - quarter - (y - bend_y))
    fall_off = np.abs(x) - ROPE_R
    bend = (y < bend_y) & (np.abs(x) <= ex)
    ba = np.arctan2(-by, -side * bx)                  # 0 = 贴晷那头，π/2 = 上缘那头
    b_along = np.where(side < 0, quarter - ba * BEND, total - quarter + ba * BEND)
    b_off = BEND - np.hypot(bx, by)                   # 正 = 弯心那侧
    b_up = -np.sin(ba) * np.sign(b_off)
    flat = (y < bend_y) & (np.abs(x) > ex)
    f_along = np.where(side < 0, x + ex, total + x - ex)
    f_off = y - ROPE_Y
    along = np.select([arc, fall, bend, flat], [along, fall_along, b_along, f_along])
    off = np.select([arc, fall, bend, flat], [off, fall_off, b_off, f_off])
    up = np.select([arc, fall, bend, flat], [up, np.zeros_like(x), b_up, -np.sign(f_off)])
    c, a = strands(along, off, up, lay)
    c, a = shrink(c, a)
    sh = shadow_of(a)
    return c[:, pad:-pad], a[:, pad:-pad], sh[:, pad:-pad]


def laurel():
    """日晷上方左边那枝桂叶，右边镜像。两枝在铜轴那里扎在一起，往两边弯着翘起来，像桂冠；
    叶子细长、一上一下错开、顺着枝条往外伸，越到梢头越小。凸起的，光从上来。
    图宽 208（离正中 108～4）、高 46（贴着栏顶）"""
    w, h, q = 208, 46, 8
    im = Image.new("RGBA", (w * q, h * q), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    rgb = lambda c: tuple(int(v) for v in c) + (255,)

    def stem(t):
        """枝条：t 0 = 铜轴，1 = 梢头；先平着出去，再往上弯"""
        return w - 6 - 184 * t, 31 - 15 * t ** 1.8

    def leaf(x, y, a, length, wide):
        ux, uy = math.cos(a), math.sin(a)
        n = 24
        at = lambda t, v: ((x + ux * t * length - uy * v) * q, (y + uy * t * length + ux * v) * q)
        half = lambda t, k: k * math.sin(math.pi * t ** 0.85) ** 0.9 if 0 < t < 1 else 0.0
        side = lambda k, sg: [at(i / n, sg * half(i / n, k)) for i in range(n + 1)]
        rib = [at(i / n, 0) for i in range(n + 1)]
        d.polygon(side(wide, 1) + side(wide, -1)[::-1], fill=rgb(EDGE))
        up = 1 if ux < 0 else -1       # 哪一侧朝上
        d.polygon(side(wide - 1.0, up) + rib[::-1], fill=rgb(LEAF + (LIGHT - LEAF) * 0.6))
        d.polygon(side(wide - 1.0, -up) + rib[::-1], fill=rgb(LEAF + (EDGE - LEAF) * 0.15))

    line = [stem(i / 60) for i in range(59)]
    d.line([(px * q, py * q) for px, py in line], fill=rgb(EDGE), width=round(2.4 * q), joint="curve")
    count = 17
    for i in range(count, -1, -1):
        t = 0.05 + 0.90 * i / count
        x, y = stem(t)
        x2, y2 = stem(t + 0.02)
        dirn = math.atan2(y2 - y, x2 - x)
        k = 1.0 - 0.22 * t
        if i == count:
            leaf(x, y, dirn, 25 * k, 5.8 * k)
        sg = 1 if i % 2 == 0 else -1
        leaf(x, y, dirn + sg * math.radians(34), 30 * k, 6.3 * k)
    im = np.asarray(im).astype(float)
    a4 = (im[..., 3] / 255).reshape(h, q, w, q)
    c4 = (im[..., :3] * (im[..., 3:] / 255)).reshape(h, q, w, q, 3)
    a = a4.mean((1, 3))
    c = c4.sum((1, 3)) / np.maximum(a4.sum((1, 3)), 1e-6)[..., None]
    col, al = stack(c, a, np.broadcast_to(SHADE, c.shape), shadow_of(a) * 0.6)
    save(col, al, "laurel.png")


def main():
    rope_tile()
    laurel()
    tile = np.asarray(Image.open(DIR + "bar_tile.png").convert("RGB")).astype(float)
    ys, xs = np.mgrid[0:H, 0:W].astype(float)
    dx, dy = xs + 0.5 - CX, ys + 0.5 - CY
    r = np.hypot(dx, dy)
    below = cover(dy)

    # 栏的石纹：取没有线脚的一段，减掉大面明暗，上下镜像接成一整块
    patch = tile[16:112, :W]
    blur = np.asarray(Image.fromarray(patch.astype(np.uint8)).filter(ImageFilter.GaussianBlur(12))).astype(float)
    grain = np.concatenate([(patch - blur), (patch - blur)[::-1], (patch - blur)], 0)[:H]

    # 晷面：上沿压一道阴影，往下变淡；底边微微提亮
    face = BASIN + grain
    shade = np.exp(-np.maximum(dy, 0) / 11.0) * 0.26
    edge = np.exp(-np.maximum(FACE - r, 0) / 9.0)
    lit = np.clip(dy / FACE, 0, 1)
    face = face * (1 - shade)[..., None]
    face = face * (1 - edge * 0.10 * (1 - lit))[..., None]
    face = face + (LIGHT - face) * (edge * 0.30 * lit)[..., None]

    # 刻度：每 10° 一道，每 30° 一道长的；暗刻痕下侧带一丝亮
    big = Image.new("L", (W * S, H * S), 0)
    glow = Image.new("L", (W * S, H * S), 0)
    for deg in range(20, 161, 10):
        a = math.radians(deg)
        major = deg % 30 == 0
        r0, r1, w = (178, 199, 4.0) if major else (192, 199, 2.6)
        for img, off in ((glow, 1.6), (big, 0.0)):
            p = [((CX + math.cos(a) * q) * S, (CY + math.sin(a) * q + off) * S) for q in (r0, r1)]
            ImageDraw.Draw(img).line(p, fill=255, width=round(w * S))
    tick = np.asarray(big.resize((W, H), Image.BOX)).astype(float) / 255
    tlit = np.asarray(glow.resize((W, H), Image.BOX)).astype(float) / 255
    face = face + (LIGHT - face) * (tlit * 0.7)[..., None]
    face = face + (TICK - face) * tick[..., None]

    # 晷面 → 绳子的影子 → 绳子
    rc, ra, sh = rope_bend()
    fa = cover(FACE + 6 - r) * below
    rgb, al = stack(np.broadcast_to(SHADE, rc.shape), sh, np.clip(face, 0, 255), fa)
    rgb, al = stack(rc, ra, rgb, al)
    al = np.where(np.abs(dx) > ROPE_R + BEND, 0, al)     # 再往外归 rope.png，免得影子叠两遍
    save(rgb, al, "dial_base.png")


main()
