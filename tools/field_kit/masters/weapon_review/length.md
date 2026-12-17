# 武器按实际长度重绘 · 2026-12-17

沿用此目录的手绘正交规范。内置 imagegen 生成透明素材，独立裁出每把武器，按占格校正握柄、护手、刃肩的相对位置，再由 Godot 统一干刷、描边、接触阴影、金属反光和缩放。双持成对平行摆放，镜像单件时只保留一层背景透明度。文件列表按画稿从左到右排列，短横线表示未采用该稿。

## 公共提示词

A production fantasy game sprite sheet with exactly [count] distinct weapons in ONE single horizontal row, equal height lined up bottom and top, fully visible including tips, with transparent gaps between. Each weapon perfectly vertical, upright with grip at bottom, no tilt, never touch. Strict orthographic face-on plan view. Cozy hand painted gouache, confident dark warm walnut outlines, a few dry brush accents, crisp broad color shapes readable at thumbnail scale, luminous medium-light silver steel with narrow blue-grey edge shading and creamy silver bevels, golden brass accents, caramel leather and honey wood. Restrained contrast, no dark masses or harsh glare. No text, UI, border, ground shadow, glow, extra ornaments, people or scene. Transparent background.

## long_spear iron_spear steel_spear halberd hook_glaive horse_halberd

Six narrow polearms. A leaf-shaped spear on pale wood, a diamond tip above red thread, a winged steel spear, a classic halberd, an asymmetric recurved hook glaive and a horse halberd with red tassel. Single parallel row, roughly seven to one, separate upright silhouettes with full pommels.

## short_spear bone_spear hardwood_spear monster_hunter_spear bonesteel_spear flame_bonesteel_spear

Square transparent RGBA cutout stickers. 6 spears are tall, narrow silhouettes each one SEVEN TIMES AS TALL AS WIDE. Complete and uncropped. From left to right (1) primitive short sharpened oak spear wrapped with tan hide at tip, (2) primitive spear with large knapped ivory point and bone shaft wrapped with leather thongs, (3) hardwood pole with a huge forged iron diamond spear point and braided leather bindings, (4) beast hunter's barbed bone harpoon with carved ivory ribs and a red cord, (5) long winged bone-steel spear with ivory socket and sharpened light blue metal blade, (6) same bone-steel spear with fiery orange red flame motif inlaid in blade. All six shafts long and uninterrupted with a bronze butt cap.

## pole_axe bone_pole_axe thunder_horse_halberd guanri guanri_lesser pendulum_blade

Square transparent RGBA cutout stickers. 6 long very thin polearms, each one SEVEN TIMES AS TALL AS WIDE. From left to right: (1) plain single bit woodcutter axe on a very long wooden handle, (2) one-sided iron axe on very long ivory shaft, (3) horse halberd with two winglets on blade, bright yellow lightning bolts inlaid on steel, (4) ornate legendary SUN GOD gold spear, a magnificent golden sun disk with sharp rays under a long golden point, crimson red grip, (5) steel and brass spear with similar SMALL sun disk design and russet grip (6) an exotic clockwork pendulum polearm with brass gears, its top third a double crescent pendulum blade with carved steel bevel. Transparent background. All distinct, perfectly upright, exactly 6 weapons uncropped.

## dragoon_lance frost_dragoon_lance siege_spear thunder_siege_spear dragonbone_siege_spear

Square. Five slender vertical colossal lances about eight times taller than wide. Make sure transparent margin above the tips! Left to right 1 cavalry jousting lance with long tapered polished blue steel cone and brass rim handguard and leather handle occupying only bottom quarter, 2 frost-white icy blue cavalry jousting lance inset with cyan frost motif on its long tapered cone and ivory handguard, 3 heavy siege spear with long thick gothic armored silver point and bronze riveted socket, 4 thunder siege spear with angular radiant yellow lightning inlays and spurs at base of long blue-steel wedge, 5 magnificent dragonbone ballista spear, long ivory blade at top third with ornate dragon skull socket and gold teeth, long bone shaft and crimson leather wrapping. All strictly straight. NO cropped tips.

## greatsword steel_greatsword bone_greatsword vanguard_greatsword

Wide landscape. Four two handed longswords. Each has a stout long straight symmetrical double edged blade with parallel sides five times longer than wide and tapered point occupying upper 70% of full height. A VERY WIDE horizontal crossguard nearly HALF the height of the whole sword. A pronounced two-hand long grip with pommel below. From left to right: 1 plain iron greatsword with blackened iron bar guard, brown leather hilt, 2 exquisite blued steel sword with steel swept quillons and gold disk, 3 bone hilt greatsword with carved ivory skeletal guard, 4 majestic heavy vanguard commander sword with a red garnet and a winged golden bronze guard and gold stripe along blue blade. No other weapons.

## great_axe steel_great_axe bone_great_axe executioner_axe

Wide landscape. Four great battle axes. Large WIDE two-sided heads absolutely centered on much longer slender straight handles. Each huge double bit battleaxe head is almost half the width of total weapon height and less than one third the total height. Rest of the weapon is its very long sturdy oak shaft with leather grip bottom. LEFT to RIGHT: basic symmetrical battered iron log splitter axe, steel crescent axe with golden socket, ivory and bone barbarian axe with bone shaft, royal executioner's axe with huge sweeping polished blue-steel twin wings and brass hubs and red garnet socket. Four intimidating axes visually distinct. A full third of the entire image shaft at bottom is long leather wrapped grips.

## warhammer stone_maul granite_maul bonecrusher_maul

Wide landscape. Four great war hammers. Top heads are large horizontal blocks centered on VERY LONG slender straight handles. Each hammer head is about half as wide as the weapon is tall. The long shafts extend very far down to wrapped leather grips. LEFT to RIGHT: basic simple slim iron warhammer, a thin ochre stone hammer tied with rope, large grey granite stone maul with leather straps and gold rivets, then a huge ancient carved stone bonecrusher maul with skull and ivory tusks at the socket. Each one has its own style and distinct shape. First two hammer heads much flatter. Massive striking faces for last two.

## 棍棒与骨制武器的形状约束 · 2026-12-17 更新

六件参考按本节和同目录的单件母稿绘制。共用提示词里的竖直指整件道具正交投影的朝向。画柄前先选定材料、加工方式、棒头与柄的连接位置，再分别决定骨干或木柄的曲线、握位宽度和头部长度。

- 天然骨件先选一种明确的长骨。兽骨大棒沿用骨铁大棒的长骨轮廓，宽钝骨端自然过渡到骨干，下端有一对钝圆突起。只在下端交叠两圈粗布，无加固件，占 1×5。粗骨干只带一道很浅的弧，轮廓沿长度逐渐收放。避免蛇形、反向弯折、脊椎式分节或纤细的法杖柄。
- 原木保留枝桩、木结和轻微偏斜。削制大棒采用加粗棒球棍轮廓，整木圆头，木纹顺着连续弧线渐收至握把。两件木棒均为 1×5。
- 对称铸造的钉头大棒让顶钉、锤身、柄和尾帽共轴，球头两侧短钉成对排列，底部平接宽金属托座，再逐渐收至细柄，前两行各占三格，以下三行各占中间一格。骨铁混合物以安装处为局部中轴，只保留加固用的铁箍和短钉，下面的骨干仍有自然弧度。偏锋武器需看原型和用途，不能把这一条套到斧、镰等单侧刃上。
- 缩至每格 60 像素时同时看头部、颈部、握把三个位置。握柄长度与粗细独立决定，缩短握柄时不要顺带加粗。雷纹以骨面放电痕迹表现，主纹在骨端和骨干上以长直段锐折，少数短分支渐细，留出大块骨白，铁箍处遮断。保持骨端钝圆，禁用独立闪电徽标、尖叉和装饰铜环。先看剪影，再看纹理。
- 输出前在棋盘上把小件塞进实际空格，检查内弧、骨端和突出物。比较时保持格宽相同，按实际占格显示原长。

木大棒与雷纹骨铁大棒已定稿。后续同批处理其他武器时，保留这两件的母稿与成图。

### 可复用的单件补充提示词

Choose the construction before drawing. Use a sturdy continuous shaft with a substantial neck beneath the striking head. Design the length of the head and the thickness of the grip individually. Keep the whole icon upright in a flat frontal orthographic view. Preserve thick, clearly legible silhouettes at inventory scale.

**兽骨大棒** Use the same rounded, sloping tibia head and gently bowed solid shaft as the iron-bound bone club. Only two short overlapping turns of plain cloth near the lower end. No fittings, studs or reinforcement.

**棍棒与大棒** A partly trimmed branch keeps a slight natural bend, a stout shaft and a short sawn twig. For the carved club use a stout baseball bat silhouette with a rounded oak barrel flowing smoothly into a moderately thick wrapped grip about one third of the barrel width. Continuous grain, no shoulder, no fittings.

**钉头大棒** A compact spherical faceted iron ball with short radial spikes, a broad flat metal socket seated flush against the ball and a slim straight red leather grip. Flare the socket to three times the shaft width. No bottom spike. Keep the spiked diameter at two cells. Keep the head, ferrule and pommel on one vertical axis.

**骨铁大棒与雷纹骨铁大棒** Follow the shallow bow of a single solid bone under the leather. Keep machined details symmetrical about the local collar center. Use a broad iron cuff and short studs for the ordinary version. For both variants use a functional studded iron clamp only. Preserve the rounded joint. On the thunder variant, draw a single main lightning trace with strong angular deflections on each exposed ivory surface, only two or three tapering branches, no fine filaments. No emblem, ornamental rings, wings or forked ends.

## decapitator_blade execution_blade flame_execution_blade -

Square transparent RGBA cutout stickers. 4 towering heavy executioner's falchions. Each giant thick blade is a single-edged broad blade with dramatic convex cutting edge on the RIGHT, straight spine on left finished in an angular rising clipped sword point. Each blade at least 3.1 times longer than wide, takes up 75 percent of height, short dark brown wrapped grip vertically below LEFT SIDE of blade. NO wide quillons. Left to right: 1 beheading falchion of battered steel, angular tip, leather grip. 2 royal executioner's great blade, with notched back, bronze lion motif over dark blue steel fuller. 3 Same design as second, but with red and warm yellow flame motif running the length of the blade, gold lion socket. 4 giant woodsman's axe, a heavy single axe head mounted on long wood handle, cutting edge facing right. True transparent cutout, no backdrop.

## siege_hammer meteor_maul flame_meteor_maul bengshan bengshan_lesser

Landscape transparent PNG cutout stickers. All FIVE gargantuan blacksmith mauls fitted with long narrow straight handles. Heads are big and wide horizontal rectangular blocks, occupying TOP QUARTER of height. Remaining three quarters is long haft with leather banding. Left to right 1 castle siege sledgehammer iron clad with studs, 2 blue black meteoric iron sledgehammer with gold band, 3 same meteoric iron hammer crimson flame inlays, 4 opulent mythic MountainBreaker with massive carved rock and gold rectangular head cleft in the center revealing orange magma veins, dark red leather grip 5 simpler smaller mountain-breaking sledgehammer cracked stone face with amber veins. Full height isolated TRANSPARENT background.

## bonefang_twin_blades bloodthirst_twin_blades flaying_hooks viper_twin_stingers bone_twin_axes

Wide landscape transparent PNG game cutouts. Five distinct SINGLE slender one-handed slashing weapons each 4 times as tall as wide, individual single items for mirroring later. Compact but straight vertical, grips below. LEFT to RIGHT: 1 ivory beast fang curved short saber with leather handle, 2 deep crimson edged bone falchion with ivory guard and red jewel, 3 recurved ivory flaying hook pointing down with brass ferrule on bone handle, 4 needle-like serpentine green jade venom stinger with small golden snake guard and green leather handle, 5 unique jagged bone hand axe with a rawhide tied grip and ivory blade to left. Keep them far apart. Strictly transparent blank alpha backdrop, no shadow.

## berserker_twin_axes flame_berserker_twin_axes - flame_executioner_axe

Wide landscape, transparent PNG cutouts. Four fantasy axes each 4 times as tall as wide, isolated. From left to right: 1 single-headed one-handed berserker hand axe with steel crescent blade on the LEFT, red wrapped grip and a long shaft, 2 same single-headed hand axe with intricate orange flame motif inlaid in left blade, 3 long thin two handed woodsman's axe with steel cutting edge facing outward to right, short flat striking poll on left, honey wood shaft very long, 4 huge long handled war axe with two symmetrical massive sweeping steel blue wings, fine vermilion flame inlays and a brass hub with red ruby and long slender wooden pole. True transparent backdrop, ensure entire handles and axes within frame.

## bonesteel_greatsword frost_bonesteel_greatsword -

Landscape transparent PNG cutouts. On the left and center, two long matching two-handed greatswords with very wide horizontal carved ivory bone crossguard almost half the sword length, long broad straight silver blue blade with central ridge, parallel sides and tapered tip five times as long as it is wide occupying top 73 percent. Long leather hilt with ivory pommel below. LEFT plain, CENTER same sword with bold light cyan frost branch inlays on steel. Use only the two swords. The lightning club follows the separate bone and metal instructions above.

## shuangsheng_lesser （日、月） thunder_bloodthirst_twin_blades -

Wide horizontal transparent cutout sprite sheet. 4 distinct separate individual weapons, one of each. Left to right 1 elegant slim silver longsword with a small gold solar disk crossguard and a golden hilt, 2 slender dark blue longsword with silver crescent moon crossguard and silver hilt, 3 curved crimson bone saber, ivory bone guard, a very prominent gold lightning motif inlaid on blade, 4 majestic ceremonial axe on long wooden haft, short horizontal steel blade facing right and heavy counterbalancing poll left, head almost three times as wide as tall. Four distinct separate objects transparent canvas.

## steel_twin_blades - felling_axe

Square game cutout sticker sprite sheet. EXACTLY THREE separate individual weapons upright. First a single light, beautifully crafted steel short saber, long slim slightly curved satin blue steel blade with elegant silver bevel and bronze bolster, the thin caramel wrapped grip with slender rounded brass pommel taking up only the bottom 26% of its height. SECOND a similar common short saber simple silver weapon with a slim dark brown leather wrapped grip. These two weapons have a SINGLE EDGED SHARP POINT curving gently toward the left, right cutting edge, straight back. No cleavers. Third item on right: a full size woodcutter's axe. Large flat iron axe head on very long wooden handle, right edge flaring slightly out with a curved sharp cutting edge on the right, a short steel counterweight to the left, centered grip, head much wider than tall. No ornament or gold on this axe. All three grips vertical, no angle. Transparent empty background, no shadow.

云端双持初稿及其他五件采用稿见同目录 prompts.md 的双持部分。钢双刀采用上面的细柄弯刃版，伐木斧使用单侧斧刃。

## 落格

- 每一件都是独立 PNG。按透明通道提取分离的主体，保留透明边距，双持的左右武器不相交。保持竖直基准，武器面向与棋盘平行。
- 六格双手剑的护手在倒数第二行。先确定护手的上下边界，再适配剑身与剑柄。两列巨刃把握柄收到左下两格。大棒把较重的头部放在上两行，向下收窄到左边一列。锤头和巨斧的宽刃只在第一行或前两行展开。
- 单列长柄保留各自的枪尖、握柄和尾镦。主体高度约占可用长度的九成至九成半。双持分 2×3 和 2×4 两类。格形查阅 night/queue.tsv 及 data/authoring/items 下对应文件。
- 在项目根目录运行 Godot 的 tools/field_kit/bake_valuables_six.gd，传递 --weapon-review 导出前检查。确认后追加 --write。母图和生产贴图分别保存，生成后运行 node tools/field_kit/atlas/build.mjs。

## 2026-12-17　单手剑和骑枪局部校正

参考 e76692ce8 的两档高清贴图。内置 imagegen 以两件一组生成透明素材，分离主体后只补透明边。使用原导出器和原有填充系数。

### imperial_sword / mithril_sword

Create a vertical transparent paired game sprite sheet with exactly these TWO swords beside each other at equal scale, same height, perfectly vertical pointing up. Make one precise correction to both source assets: replace each enormous horizontal guard with a very SHORT and compact jewel guard so that each complete sword is four and a half times as long as it is wide. Remove the long lateral wings altogether, keep only the central gem setting with tiny pointed lateral tabs. Crossguard overall width only twice the width of the blade, compact like a small dagger guard, NOT a broad sword crossbar. Preserve the same long straight pointed blade width and length, grip and pommel sizes, characteristic red and blue diamonds and same original warm dark brown outline, hand-painted silver steel, rich material texture, bevels, lighting, ochre gold and ice-blue colors. Keep these exactly the two reference designs and original style, ONLY SHORTEN THE GUARDS. Generous empty transparent space between, fully isolated, both tips and both pommels visible. No extra items, writing, effects or ground shadow.

### dragoon_lance / frost_dragoon_lance

Generate a tall narrow transparent PNG with exactly the two reference cavalry lances upright pointing up next to each other, parallel, same height in one row. Change ONLY projection at the base of their long tapered cones. Strict orthographic side elevation viewed at eye level, like a technical silhouette from the side. Under each 70% height tall polished steel triangle, the guard must be an absolutely straight LEVEL horizontal bar like a thin ruler seen exactly EDGE-ON, with a DEAD STRAIGHT level top edge and parallel dead straight level bottom edge. No ellipse or arc anywhere. NO visible inside cup, NO funnel under the guard, NO visible top face or bottom surface, no exposed lower face, no perspective. Connect directly to a narrow cylindrical brass collar and leather-wrapped grip below. Everything else matches references: long slender silver-blue cone above gold line for left, pale ivory-silver cone with a crisp thin cyan branching snowflake rune above a horizontal ivory line for right. Slim chestnut leather wrapped handles with gold or ivory pommels. Warm dark outline, identical color, texture, painterly style and proportions as the references. Extremely long slim vertical weapons. Both tips and both pommels and transparent margins, no text, no glow, no shadow.
