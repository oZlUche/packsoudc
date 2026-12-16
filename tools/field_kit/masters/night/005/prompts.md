# 夜间绘画批次 005

内置 imagegen，纯文字输入，开启透明背景。每组依次输入下列专用段落与公共段落，中间用一个换行连接。

## 公共段落

Align the main axis exactly vertically or horizontally. Zero roll. No diagonal staging, isometric or three-quarter view. No cast shadow, text or UI. Painted fantasy field journal inventory icons, clear at 48px per cell. Bold continuous warm dark espresso-brown hand inked outline about 4% of short dimension, finer internal lines. Large simple gouache color blocks, very sparse dry brush grain, restrained highlights, metallic wide and narrow reflection bands. No glow, white sparkles, background, exterior frames, detached decoration or stray marks. True transparent background. Center each item with generous clear margins and gaps.

## golden_horse

原图 `exec-1e5c82d5-9941-4800-8ea8-c46197ffa1e5.png`，单件生成。

ONE cast gold statuette on a narrow horizontal solid integral base. Square overall L silhouette. Precisely flat elevation of a left-facing horse in profile. The upright neck, mane and proud head occupy top LEFT quarter only. Entire top RIGHT quarter transparent empty. Long horizontal torso, rump, short legs and low attached plinth all in bottom half. Rich honey gold planes, deep ochre shadows.
Orthographic straight-on front elevation, camera at object center height, zero pitch and yaw. Only the front face. Horizontal rim seen edge-on. No visible lid surface, interior or side wall.

## golden_serpent

原图 `exec-56587e63-f678-453b-84cc-a8b9dda36f6c.png`，单件生成。

ONE upright gold serpent sculpture with thick stepped zigzag silhouette, portrait 2:3. Top third: only a regal raised snake head and vertical neck on the RIGHT. Middle third: broad continuous golden body bends horizontally left spanning entire width. Bottom third: only a tightly coiled tail on LEFT. Empty upper left and lower right corners. Tiny dark emerald eye. Minimal scales.
Orthographic straight-on front elevation, camera at object center height, zero pitch and yaw. Only the front face. Horizontal rim seen edge-on. No visible lid surface, interior or side wall.

## jade_branch

原图 `exec-731297c2-8ba5-433d-b54a-dee563378a8b.png`，单件生成。

ONE flat carved celadon jade branch pendant, square L silhouette like a carpenter's square. Long straight vertical branch on LEFT turns at a right angle to a long horizontal branch along BOTTOM reaching right edge. Clustered carved jade leaves hugging the limbs, rounded tips. Leave upper right quadrant fully empty transparent. No string.
Orthographic plan view, camera directly overhead looking vertically down 90 degrees. Circular rims remain perfect circles. Top face only. No foreshortening.

## jade_lattice

原图 `exec-e72a0743-e804-490e-9029-2792024ed37c.png`，单件生成。

Single pierced pale green jade ornamental window lattice cut into an equal armed PLUS SIGN silhouette, square overall. Exactly five joined square panels like a Greek cross. Each panel with simple thick carved green jade openwork scrolls and small cutouts to transparency. All four corner squares completely absent and transparent. No enclosing frame.
Orthographic plan view, camera directly overhead looking vertically down 90 degrees. Circular rims remain perfect circles. Top face only. No foreshortening.

## legion_silver_banner

原图 `exec-313e4b41-5312-436a-8d32-458c18e09266.png`，单件生成。

One silver blue legion standard. Overall tall 3:4 silhouette like the letter P with a square flag. A sturdy tall vertical silver flagpole down the far LEFT edge with short silver cap, attached rectangular silver-blue fabric extends horizontally to the RIGHT filling entire TOP HALF. Straight horizontal hem halfway down pole. Bottom half ONLY continuation of the left pole and pointed silver ferrule, all space to its right completely empty transparent. Bold silver laurel wreath woven into blue flag. No letters, no trailing cloth.
Orthographic straight-on front elevation, camera at object center height, zero pitch and yaw. Only the front face. Horizontal rim seen edge-on. No visible lid surface, interior or side wall.

## serpent_armlet

原图 `exec-5e4a811f-5bc7-40d5-b0e3-361fdca27972.png`，单件生成。

One ornate solid silver snake armlet, lying flat and bent into a compact angular Z shape with rounded turns. Landscape 3:2 proportions. Across the upper half a horizontal silver serpent from center to far RIGHT terminating in a refined snake head with tiny blue eye pointing right. Lower half a horizontal tapering curled tail from center to far LEFT. Both halves joined ONLY by a thick vertical S bend at CENTER. Upper left third and lower right third entirely transparent. Subtle large scale plates, blue grey reflections.
Orthographic plan view, camera directly overhead looking vertically down 90 degrees. Circular rims remain perfect circles. Top face only. No foreshortening.

## silver_harness

原图 `exec-e0d40238-8dce-411a-82a9-56ce82764ba0.png`，单件生成。

ONE T-shaped equestrian leather harness with silver mounts. Landscape 3:2. Across upper half a wide perfectly level horizontal chestnut brown leather strap with silver end caps and central raised silver buckle. From buckle ONE broad vertical leather strap hangs straight down center only, with silver tip, no other hanging parts. Lower left and lower right fully empty. Simple rivets and clean leather.
Orthographic straight-on front elevation, camera at object center height, zero pitch and yaw. Only the front face. Horizontal rim seen edge-on. No visible lid surface, interior or side wall.

## 分切与校验

去除低透明度光晕并补暖棕轮廓。按格线分段调整马背高度、金蛇折弯与盘尾、花窗十字交接处、旗面下沿和马具带宽。玉枝与银环按外接框校准横纵比例。保留完整轮廓及花窗镂空。 每格 384 像素，四边约 3% 透明余量。按原画布和可见轮廓等比缩至占格框 93% 两种情况检查，实格都有主体，空格全透明。每格 48 像素复核空格最大 alpha 为 0。按半透明阈值检查，每件主体连通。

- `golden_horse`  `#./##`
- `golden_serpent`  `.#/##/#.`
- `jade_branch`  `#./##`
- `jade_lattice`  `.#./###/.#.`
- `legion_silver_banner`  `###/###/#../#..`
- `serpent_armlet`  `.##/##.`
- `silver_harness`  `###/.#.`
