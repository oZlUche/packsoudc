# 夜间绘画批次 004

内置 imagegen，纯文字输入，开启透明背景。每组依次输入下列专用段落与公共段落，中间用一个换行连接。

## 公共段落

Align the main axis exactly vertically or horizontally. Zero roll. No diagonal staging, isometric or three-quarter view. No cast shadow, text or UI. Painted fantasy field journal inventory icons, clear at 48px per cell. Bold continuous warm dark espresso-brown hand inked outline about 4% of short dimension, finer internal lines. Large simple gouache color blocks, very sparse dry brush grain, restrained highlights, metallic wide and narrow reflection bands. No glow, white sparkles, background, exterior frames, detached decoration or stray marks. True transparent background. Center each item with generous clear margins and gaps.

## bronze_censer

原图 `exec-0e34b3dc-7e9a-4ff1-a4ae-f789fd22b7b3.png`，单件生成。

One horizontal 3:2 ancient bronze incense burner, U silhouette. Only two tall thick upright rectangular loop handles at far left and far right rise into upper half, joined to broad low rounded bronze cauldron below. ENTIRE UPPER CENTER EMPTY TRANSPARENT. Flat level lip exactly halfway up object, squat belly and two stub feet. No lid, incense, smoke or finial. Warm bronze with touches of muted verdigris and a simple raised central cloud.
Orthographic straight-on front elevation, camera at object center height, zero pitch and yaw. Only the front face. Horizontal rim seen edge-on. No visible lid surface, interior or side wall.

## bronze_lamp_stand

原图 `exec-7511b069-748b-42a9-a755-1444481f7f02.png`，单件生成。

One ancient bronze lamp stand with full silhouette like upside-down T, overall square bounding box. Tall thin perfectly vertical bronze lamp column two thirds total height capped with a small bronze oil cup no wider than quarter total width. NO flame. Impressively wide low two-stepped horizontal bronze plinth spans full width at bottom quarter. Flared pedestal only below the column. Warm bronze and subtle verdigris.
Orthographic straight-on front elevation, camera at object center height, zero pitch and yaw. Only the front face. Horizontal rim seen edge-on. No visible lid surface, interior or side wall.

## gilded_palace_lamp

原图 `exec-4da9b9db-ae14-4d0f-8def-efa8a4bd74eb.png`，单件生成。

One Chinese gilded palace lantern shaped like a PLUS SIGN, square overall proportions. A tall narrow gold hanging ring occupies upper central third. Across middle third a very wide flattened horizontal red glazed ribbed lantern, THREE TIMES WIDER THAN TALL with elegant gilded edges. A long narrow attached red and gold hanging tassel occupies lower central third. Completely empty four corners. No supports at sides.
Orthographic straight-on front elevation, camera at object center height, zero pitch and yaw. Only the front face. Horizontal rim seen edge-on. No visible lid surface, interior or side wall.

## painted_jar

原图 `exec-c8b2c35f-9c61-452e-86a3-429508877d1a.png`，单件生成。

One glazed ivory ceramic jar filling a square. Top one third height ONLY a narrow upright long neck and narrow horizontal lip, both less than 28% of jar width. Lower two thirds a wide squat fully rounded belly, thin short foot, bold glaze-blue rolling wave motif wrapping across the middle. No handles or stopper.
Orthographic straight-on front elevation, camera at object center height, zero pitch and yaw. Only the front face. Horizontal rim seen edge-on. No visible lid surface, interior or side wall.

## silver_oil_lamp

原图 `exec-69ed5d3b-b630-49f0-a510-7384a355d056.png`，单件生成。

One silver oil lamp with a reversed L silhouette, square overall. Lower half ONLY is a long horizontal low rounded silver vessel with integrated short spout pointing LEFT and tiny wick, flat low lid. On far RIGHT a single tall upright loop handle rises high to occupy the top right quadrant. Entire upper left quadrant EMPTY, no flame. Grouped cool silver blue and graphite reflections.
Orthographic straight-on front elevation, camera at object center height, zero pitch and yaw. Only the front face. Horizontal rim seen edge-on. No visible lid surface, interior or side wall.

## 分切与校验

清理低透明度光晕，补暖深棕轮廓。按炉口、灯座、灯身、罐肩和油灯嘴的高度分段调整纵向比例，保留双耳、顶环、穗与把手。 每格 384 像素，四边约 3% 透明余量。按原画布和可见轮廓等比缩至占格框 93% 两种情况检查，实格都有主体，空格全透明。每格 48 像素复核空格最大 alpha 为 0。按半透明阈值检查，每件主体连通。

- `bronze_censer`  `#.#/###`
- `bronze_lamp_stand`  `.#./.#./###`
- `gilded_palace_lamp`  `.#./###/.#.`
- `painted_jar`  `.#./###/###`
- `silver_oil_lamp`  `.#/##`

## 灯具识别返修

使用本批已选母图分别输入内置 imagegen。铜灯仅替换杆顶和浅盏，保留原底座。银灯局部下移壶嘴并接入生成的灯芯与火焰。两件均复核每格 48 像素缩略图，原尺寸及可见框等比居中至 93% 后空格非透明像素均为零。

Shorten the thin bronze shaft slightly to make space at the very top for a small shallow bronze cup holding a clearly visible single orange and yellow flame, centered and connected to its wick. Flame about 16% of image height. Keep the wide stepped base unchanged. Preserve this exact hand painted object, straight-on front elevation, same scale, colors and original transparent canvas. Continuous thick dark warm brown outline around flame and wick. No glow, sparks, backdrop, text or shadows.

Only edit the far left spout. Lower it a little, replacing the dark curled wick with a short wick supporting a distinct bright orange and yellow flame, directly attached. Keep the whole flame below the horizontal halfway line. Entire upper left quadrant must remain transparent. Keep the silver body and tall right handle identical. Preserve this exact hand painted object, straight-on front elevation, same scale, colors and original transparent canvas. Continuous thick dark warm brown outline around flame and wick. No glow, sparks, backdrop, text or shadows.
