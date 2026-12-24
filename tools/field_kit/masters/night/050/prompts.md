# 050 · 中阶魔晶耐久状态

分别以 ../011/fire_crystal.png、../011/ice_crystal.png、../011/lightning_crystal.png 为唯一图像输入，使用内置 imagegen 各编辑一次。保留火红、冰青、雷紫金纹的元素特征。纯俯视，长轴水平。

## 三次共用提示词

Portrait 1:2 sprite sheet with exactly FOUR rows, one horizontal gem per row, evenly spaced from top to bottom. Edit the supplied crystal into four progressively more depleted durability variants. All four must register perfectly: preserve exact hexagonal silhouette, pointed left and right ends, 2:1 proportions, facets, warm brown thick painted outline, color family and horizontal axis. Each gem fills same width and same height. TOP ROW nearly perfect, only marginally dimmed, no crack. SECOND ROW slightly duller with two short shallow hairline cracks. THIRD ROW visibly dimmed, much darker with two deep jagged fractures crossing from top to bottom, still in one piece. FOURTH ROW exhausted, matte dark muted element color, actually broken into THREE pieces still aligned in place, two wide jagged transparent vertical gaps between chunks, overall same hexagon. No debris or extra chips. No text, numbers, bars, UI, frame, background, shadow or glow. True transparent background with clear gutters. Strict orthographic overhead, no tilting.

## 切分与对齐

各图从上到下依次取 @c3、@c2、@c1、@c0。按对应 011 可见框配准至 1104 × 552，沿用原图外缘透明度，@c0 保留两条透明断缝。@c3 混合约 73% 的 011 原色与 27% 的编辑稿后轻微压暗，后续各档保留生成的裂纹、失光和断面。每格按 48 像素预览，@c2 浅裂主要在大图可见，小图以光泽变化区分。
