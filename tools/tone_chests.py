"""438 宝箱贴图后处理：把 GPT 的平涂粗描边版调成跟新背景（彩绘）一致的明暗。
用法：python3 tone_chests.py <原图目录> <输出目录>
- 描边：统一的 #2b1d14 换成旁边固有色的暗色（外轮廓更暗一点），粗细不变
- 每块色面加斜角明暗：左上边亮、右下边暗（光从左上来）
- 整体左上到右下的明暗渐变，箱底一圈压暗
- 开箱箱内的漆黑不动
"""
import sys, os, glob
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

OUTLINE = np.array([43, 29, 20])


def tone(src, dst):
    im = np.array(Image.open(src).convert("RGBA")).astype(np.float32)
    rgb, a = im[..., :3], im[..., 3]
    opaque = a > 0
    ol = (np.abs(rgb - OUTLINE).max(-1) <= 8) & opaque
    void = (rgb.max(-1) < 24) & opaque & ~ol
    fill = opaque & ~ol & ~void

    # 描边换成最近色面的暗色
    dist, idx = ndi.distance_transform_edt(~fill, return_indices=True)
    near = rgb[idx[0], idx[1]]
    to_edge = ndi.distance_transform_edt(opaque)
    out = rgb.copy()
    thin = np.zeros_like(ol)     # 削细描边试过：拐角出锯齿、木板分不清，不削，只换色
    sil = ol & (to_edge <= 7)
    out[ol] = near[ol] * 0.55
    out[sil] = near[sil] * 0.40

    # 斜角：色面里紧挨左上描边的一条亮、紧挨右下描边的一条暗
    sh = 5
    up_left = np.zeros_like(ol)
    up_left[sh:, sh:] = ol[:-sh, :-sh]
    down_right = np.zeros_like(ol)
    down_right[:-sh, :-sh] = ol[sh:, sh:]
    hl = ndi.gaussian_filter((up_left & fill).astype(np.float32), 2.5)
    dk = ndi.gaussian_filter((down_right & fill).astype(np.float32), 3.0)

    # 整体光：左上亮、右下暗；箱底压暗
    ys, xs = np.nonzero(opaque)
    y0, y1, x0, x1 = ys.min(), ys.max(), xs.min(), xs.max()
    yy, xx = np.mgrid[0:rgb.shape[0], 0:rgb.shape[1]].astype(np.float32)
    t = np.clip(((xx - x0) / max(1, x1 - x0)) * 0.35 + ((yy - y0) / max(1, y1 - y0)) * 0.65, 0, 1)
    k = 1.14 - 0.32 * t
    foot = np.clip((yy - (y1 - 70)) / 70.0, 0, 1)
    k *= 1.0 - 0.22 * foot ** 1.5
    k = k + 0.22 * hl - 0.20 * dk

    shade = fill | ol
    out[shade] = out[shade] * k[shade][:, None]
    out[void] = rgb[void]
    # 描边一带轻轻柔一下，去掉换色留下的台阶
    soft = np.dstack([ndi.gaussian_filter(out[..., c] * (a / 255.0), 0.9) for c in range(3)])
    wsum = ndi.gaussian_filter(a / 255.0, 0.9)[..., None]
    soft = soft / np.maximum(wsum, 1e-3)
    band = ndi.binary_dilation(ol | thin, iterations=2) & opaque
    out[band] = soft[band]
    out = np.clip(out, 0, 255)
    res = np.dstack([out, a]).astype(np.uint8)
    Image.fromarray(res, "RGBA").save(dst)


if __name__ == "__main__":
    src_dir, dst_dir = sys.argv[1], sys.argv[2]
    os.makedirs(dst_dir, exist_ok=True)
    for f in sorted(glob.glob(os.path.join(src_dir, "*.png"))):
        tone(f, os.path.join(dst_dir, os.path.basename(f)))
        print("toned", os.path.basename(f))
