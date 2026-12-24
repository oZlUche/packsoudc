# 五件母图局部修订

以 `568d442d5` 的五张透明母图为内置 imagegen 编辑输入，开启透明背景。生成结果先对齐原画布，再按局部蒙版合成。逐像素核对改动范围，画布尺寸及外围留白不变。按每格 48 像素检查缩略图。

## glazed_inkstone

只合成砚堂中下部，边缘柔和过渡。去掉墨池及水面高光，保留三道深浅不同的干擦痕。上沿墨条、金点、角花与外轮廓沿用原图。

Erase the ENTIRE solid black pool at bottom of the grinding field, and its water highlight. Restore the whole recessed field as one continuous dry sage celadon green glazed surface all the way to the bottom inner rim. Only in lower middle leave THREE visible, irregular overlapping gently arched charcoal grey grinding scuffs, broken bristly dry pigment streaks with varying dark and light pressure and lots of green showing through, clustered, open-ended, readable at 48px. No liquid, horizon, waterline, solid dark patch, text, calligraphy or circles. Preserve black solid inkstick with gold dot and corner flowers at top. Surgical retouch of this exact image. Keep the same transparent canvas, margins, silhouette, angle, scale, texture and colors. No new highlights, shadows or background.

## silver_bar

按压印对齐，用邻近银面纹理补去靠近交叉处的内叶，每枝由九片减为八片。保留原图外围反光和倒角。

Only simplify the central dark impressed laurel emblem on this silver bar. Keep identical crossed branches, same overall width, height, position and tone. Reduce leaf count from nine to SEVEN leaves PER branch, slightly broader and clearer with less detail. Preserve all metal reflections, bevels and any wax dots. Surgical retouch of this exact image. Keep the same transparent canvas, margins, silhouette, angle, scale, texture and colors. No new highlights, shadows or background.

## gold_ingot

将月桂对齐原印，补去靠近交叉处的内叶，每枝由八片减为七片。红封蜡、外围反光和倒角不变。

Only simplify the central dark impressed laurel emblem on this gold bar. Keep identical crossed branches, same overall width, height, position and tone. Reduce leaf count from nine to SEVEN leaves PER branch, slightly broader and clearer with less detail. Preserve all metal reflections, bevels and any wax dots. Surgical retouch of this exact image. Keep the same transparent canvas, margins, silhouette, angle, scale, texture and colors. No new highlights, shadows or background.

## silver_goblet

生成稿杯身和底足有偏移，最终沿原图柄部中心线仅对两段细柄横向放宽 15%，接近杯身、柄节和底足处平滑收回。

Only widen the two thin vertical sections of the stem of this silver goblet by 15 percent horizontally. Keep the bowl, knob, foot, reflections and overall size identical. Surgical retouch of this exact image. Keep the same transparent canvas, margins, silhouette, angle, scale, texture and colors. No new highlights, shadows or background.

## gold_torque

按两端镶座中心分别合成红宝石，保留一圈金边。中心横截面两颗红色部分合计由 116 像素增至 140 像素。

Only enlarge the red round ruby inside each of the two circular gold finials by 20 percent in diameter. Keep each ruby surrounded by a thin complete gold bezel. Keep all other dimensions, gold reflections, band and contour unchanged. Surgical retouch of this exact image. Keep the same transparent canvas, margins, silhouette, angle, scale, texture and colors. No new highlights, shadows or background.

## glazed_inkstone 实机复核后改稿

以 `a32258921` 的釉彩砚母图为 imagegen 输入。原三道细弧在 48 像素下近似抓痕，改为中下部偏左的一片干涸墨渍。将生成的墨渍等比缩至约 69%，以原砚堂青釉纹理补去外围旧痕，只在砚堂内羽化合成。墨渍约占砚堂宽度六成、高度四成，左侧浓黑，右侧渐淡透底。已对比 48 像素缩略图，逐像素确认选区外与全图透明通道无变化。

Edit only the interior grinding surface of this exact green inkstone. Completely remove all three narrow claw scratches. Replace them with ONE BROAD, conspicuous, asymmetrical rubbed-out patch of dry carbon ink residue from repeatedly grinding an ink stick. Center the patch slightly left of center in the lower middle of the recessed green field. Its overall footprint is 60% of the inner field width by 40% of its height. A small distinctly almost-black matte area of concentrated pigment off-center left breaks up into smoky charcoal gray drag marks and feathered irregular powdery dry-brush grain, with many broken flecks and gaps showing the green glaze through. Strong tonal variation and a broad dark mass legible at 48px, edges diffuse and ragged. No parallel strokes, scratches, rings, symbols, calligraphy, defined outline, solid closed shape, liquid, shine, waterline or pool. Keep the rest pixel-identical including overhead angle, black inkstick, gold dot, flowers, green rim, transparent margins and square canvas.

## glazed_inkstone 定稿 · 加宽 A 版毛笔扫痕

从 `a32258921` 提取 A 版母图，核对 Git blob 为 `1ea499e186d9c123360ce0b6ffbdb92423636da3`，以此图作为 imagegen 唯一输入和合成底图。将生成的单笔扫痕对齐原轻弧，调整笔腹宽度与收锋位置，只在砚堂内羽化合成。左下圆钝按笔，中段顺锋露出青釉，向右上渐干收尖。已逐像素确认全图透明通道及选区外与 A 版一致。

将整张母图分别缩至 48 和 60 像素，与 A 版并排复核。在砚堂下部以绿色通道低于 105（8 位）估算主笔横向跨度和最大纵向厚度，分别约为 17 × 4 和 23 × 5 像素。两个尺寸中均可辨出左浓右细的走向。

Surgical local retouch of this precise celadon inkstone. Edit ONLY the three wispy lines in the lower interior. Turn them into ONE clearly readable broad matte black ink brush sweep at that same location, following the original middle mark's gently rising shallow arc from LOWER LEFT to UPPER RIGHT. Start with a rounded blunt dark loaded press at left, broaden the belly, two or three delicate irregular narrow green glaze dry streaks showing THROUGH the belly along the bristle direction, taper and split into scant broken dry hair wisps and a pointed lifted tip at the right. One cohesive natural brush trace. Its length is 40% of full canvas width and its thickest part 8% of canvas height. No separate parallel scratch lines, blotches, liquid, ink pool, highlights, characters, symbols, physical brush or accessories. Preserve the exact green glaze, original ink stick with gold dot, flowers, rim, scale, top down angle and transparent background.
