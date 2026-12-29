"""日晷底座 assets/ui/hud/topbar2/dial_base.png（作者 2026-12-29：一道浅刻线贯通整圈）。
跑法：python3 tools/gen_topbar_dial.py　读 bar_tile.png 的石面，麦穗沿用原图那几行。
外缘只有一种画法：同宽的浅刻线，外侧一丝亮边，左右对称，栏里栏外一样。晷面取栏的石纹，光从正上方来。
轴心 (244, 32)、晷面半径 208（图上像素，画的时候缩一半）。"""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

DIR = "assets/ui/hud/topbar2/"
W, H, S = 488, 272, 4
CX, CY = 244.0, 32.0
FACE = 208.0          # 晷面到这里
LINE = 4.0            # 刻线宽
LIP = 2.0             # 刻线外的亮边
STONE = np.array([222, 209, 183], float)
BASIN = np.array([209, 196, 172], float)
GROOVE = np.array([168, 147, 118], float)
LIGHT = np.array([246, 236, 214], float)
TICK = np.array([138, 118, 94], float)
RAIL = (127, 138)     # 栏下沿回纹那几行
CAP = 12.0            # 回纹离晷边多远收住


def cover(d):
    """有符号距离（正 = 里面）→ 柔化的覆盖率"""
    return np.clip(d + 0.5, 0, 1)


def main():
    old = np.asarray(Image.open(DIR + "dial_base.png").convert("RGBA")).astype(float)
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

    # 一圈边：晷面 → 刻线 → 亮边，整圈同宽
    rgb = np.broadcast_to(LIGHT, (H, W, 3)).copy()
    inner = cover(FACE + LINE - r)
    rgb += (GROOVE - rgb) * inner[..., None]
    inner = cover(FACE - r)
    rgb += (np.clip(face, 0, 255) - rgb) * inner[..., None]
    alpha = cover(FACE + LINE + LIP - r) * below

    # 回纹在刻线前收住：盖一小段素石面，收口处一道竖刻线；上下两条横线照旧接到晷边
    cap = np.clip(r - (FACE + LINE + LIP), 0, None)
    row = (ys >= RAIL[0]) & (ys < RAIL[1])
    plain = np.where(row, cover(CAP - cap), 0)
    end = np.where(row, np.clip(1.5 - np.abs(cap - CAP), 0, 1), 0)
    base = STONE + grain
    base = base + (GROOVE - base) * end[..., None]
    pa = np.maximum(plain, end) * (dy > 0)
    out_a = alpha + pa * (1 - alpha)
    out = (rgb * alpha[..., None] + base * (pa * (1 - alpha))[..., None]) / np.maximum(out_a, 1e-6)[..., None]

    res = np.dstack([out, out_a * 255])
    res[out_a <= 0] = [*STONE, 0]
    top = int(CY) - 2
    res[:top] = old[:top]
    Image.fromarray(np.clip(res + 0.5, 0, 255).astype(np.uint8), "RGBA").save(DIR + "dial_base.png")


main()
