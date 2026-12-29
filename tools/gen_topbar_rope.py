"""顶端栏上缘的绳纹（作者 2026-12-29：类似绳纹，和桂叶同一高度并延续出去；贴近屏幕顶端，栏皮原来那道上边线去掉了）。
跑法：python3 tools/gen_topbar_rope.py　写 assets/ui/hud/topbar2/rope.png（横向平铺）和 rope_end.png（靠桂叶那头的收口，右端接桂叶的茎）。
2 倍图，浅浮雕：两股拧在一起，刻线用桂叶的颜色，受光在上。"""
import math
import numpy as np
from PIL import Image

DIR = "assets/ui/hud/topbar2/"
H = 14            # 图高；中线 = 桂叶的茎
P = 15            # 一股占多宽（平铺周期）
S = 8
GROOVE = np.array([166, 145, 116], float)
STONE = np.array([222, 209, 183], float)
LIGHT = np.array([246, 236, 214], float)
SHADE = np.array([201, 185, 157], float)


def rope(x, y):
    """(x, y) 处的颜色与不透明度；y 从中线量，上负下正"""
    half = 5.4
    # 每股一个斜着的 S 形，相邻两股之间是刻线
    u = (x + 4.2 * math.sin(y / half * math.pi / 2)) / P
    t = u - math.floor(u)                      # 0～1 横穿这一股
    edge = min(t, 1 - t) * P                   # 离两股之间的刻线多远
    bulge = half * (0.80 + 0.20 * math.sin(math.pi * t))
    d = bulge - abs(y)                         # 离绳子外缘多远
    if d < 0:
        return STONE, 0.0
    if d < 1.3 or edge < 1.1:
        return GROOVE, 1.0
    k = max(-1.0, min(1.0, -y / half + 0.25 * math.cos(math.pi * t)))
    c = STONE + (LIGHT - STONE) * k if k > 0 else STONE + (SHADE - STONE) * -k
    return c, 1.0


def render(w, fn):
    px = np.zeros((H, w, 4))
    for j in range(H):
        for i in range(w):
            acc = np.zeros(3)
            a = 0.0
            for q in range(S * S):
                c, o = fn(i + (q % S + 0.5) / S, j + (q // S + 0.5) / S - H / 2)
                acc += c * o
                a += o
            px[j, i, :3] = acc / a if a else STONE
            px[j, i, 3] = a / (S * S) * 255
    return Image.fromarray((px + 0.5).astype(np.uint8), "RGBA")


def end(x, y):
    """两道箍收住绳子，再伸出一截细茎接桂叶"""
    for x0 in (0.0, 5.0):
        if x0 <= x < x0 + 4.4 and abs(y) < 6.2:
            if min(x - x0, x0 + 4.4 - x) < 1.2 or abs(y) > 5.0:
                return GROOVE, 1.0
            return (LIGHT if y < 0 else SHADE), 1.0
    if x >= 9.4 and abs(y) < 1.0:
        return np.array([190, 172, 144], float), 1.0
    return STONE, 0.0


render(P * 4, rope).save(DIR + "rope.png")
render(16, end).save(DIR + "rope_end.png")
