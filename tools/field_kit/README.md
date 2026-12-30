# 行囊道具美术规范

[分批重绘和同包验收](night/README.md) · [已通过批次](night/progress.md) · [分批清单](night/queue.tsv) · [验收汇总](../../docs/reports/testing/2026-12-17-field-kit-complete.md)

## [全道具美术图鉴](atlas/index.html)

用浏览器直接打开 `tools/field_kit/atlas/index.html`，无需启动服务。图鉴读取同一检出目录下的生产 PNG。保留相对目录结构，直接打开网页即可看图。

- 选择类别、稀有度或占格切换全览。全览为节省空间合并部分小类，在每个区块内按画布尺寸拼排。下拉筛选仍区分独立类别，兼具素材和食材标签的物品只计一次。
- 切到 32、48、60 或 80 像素逐行审图。选择类别时，依次按类别、稀有度、实占格数排列。80 像素档和详情图使用高清资源。窄屏装不下单件时以页面所示格宽为准。
- 点击道具查看 ID、实占格数和外接矩形。斜线表示空格。左右方向键翻页，Esc 关闭。带状态的道具可在详情中切换，状态不增加道具总数。
- 右键或通过详情标记待复看，点击右上角筛选或导出 TSV。标记仅保存在当前浏览器本地，跨设备或更换检出目录前请导出。
- 导出无控件的总图时，给页面地址追加 `?poster&group=kind`、`?poster&group=r` 或 `?poster&group=n`。以 2880 像素视口、100% 缩放截取整页，可得到每格 48 像素的三张总图。

修改道具定义、类别标签或状态后，在仓库根目录用 Node.js 运行 `node tools/field_kit/atlas/build.mjs` 更新元数据。运行 `node tools/field_kit/atlas/build.mjs --check` 可只读复核数据和双档画布尺寸。绘制规范和运行时贴图不受此工具影响。

## 原创性复核

- 出图前写明用途、现实原型和独有结构。参考项目内已验收素材的线条和色彩，禁止把其他游戏的角色、道具贴图或截图当作生成底图。
- 入库前按实际占格检查剪影、姿态、标志性部位和中英文名。和已知作品的辨识特征过于接近时，暂停使用该稿，从结构和命名重新设计。换色、翻转和局部装饰不能解决造型雷同。
- 交付记录保留来源、设计依据和同包小图。重绘旧道具时，检查角色说明、百科及两档贴图，避免旧稿在批量导出时回流。
- [全道具原创性复核待办](../../docs/todo/2026-12-30-art-originality.md)

## 全道具共用画风

按同一套偏卡通的手绘语言处理食物、武器、装备、素材、容器和状态图。外轮廓用深暖棕，内部结构线细一级。先用大形分清受光面与背光面，再保留少量顺着结构走的笔触。相同格宽下，斧刃和杯箍使用相近的笔触尺度。细节用来说明用途，例如空心锁环、钉头和缠带。避免一件靠大量划痕塑形、邻件只有平涂剪影。正交观察方向、占格和压印规则仍然适用。

新增母稿先与 [麦酒](masters/style/ale.png)、[钢斧](masters/style/steel_axe.png) 同格宽检查。观察 40 像素的轮廓、60 像素的笔触与 80 像素的细节，再与其他类别混放。不要只比较同一批刚画好的道具。

### 离线渲染

生产目录存放最终成图。使用 Godot 4.7.2 的 Compatibility 渲染器执行 [render_ink.gd](render_ink.gd)，需图形设备。游戏运行时没有额外的全屏滤镜。输入是未经 [统一渲染](inventory_ink.gdshader) 的双档图，保留其透明通道。若有同名的 `masters/style/<id>.png`，则用该透明原画替换主体，沿用旧图主体的外接矩形并补接触阴影。新增异形武器应先检查留空格和握位，不能直接套用矩形原画。

本次基线为 `955b9e91c968f01bfc06d4d0301ab9958a8d88a5`。以下命令在仓库根目录执行，使用独立的临时目录。请勿拿已统一渲染的生产图再次作为输入。若重新运行早期分批烘焙，将新原始烘焙结果放在输入目录对应位置，再运行本步骤，验收后只同步目标图及其高清版本。后续新增 ID 时在输入目录补齐其两档原图。

```powershell
$work = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
New-Item -ItemType Directory -Path $work
git archive --format=zip --output="$work/source.zip" 955b9e91c968f01bfc06d4d0301ab9958a8d88a5 assets/items
Expand-Archive -LiteralPath "$work/source.zip" -DestinationPath $work
godot --rendering-method gl_compatibility --resolution 256x256 --audio-driver Dummy --script res://tools/field_kit/render_ink.gd -- "$work/assets/items" "$work/output"
```

验收先看输出计数和错误日志，确认图集中的所有 ID 与状态均有 60、160 两档，再核对未换母稿图的透明度、换稿图的主体位置与空格。接回生产目录后执行 `node tools/field_kit/atlas/build.mjs --check`、Godot 重新导入及道具图回归。

## 开画前锁定观察方向

每件道具先确定 ID、原始占格、辨识特征、观察方向、摆放主轴、必要厚度。旧图用于理解语义，生成时只提供文字。按观察方向分组，禁止用同一句“正交投影”替代方向说明。商店、战利品、仓库、容器和玩家背包共用同一方向。

| 观察方向 | 应用对象 | 必须满足 | 退回重画 |
|---|---|---|---|
| 纯正视 | 瓶罐、酒杯、竖立药卷、挂鱼、直立袋装物 | 镜头与物体中心等高，正对主面，俯仰与偏航为零，口沿和底边水平 | 能看进容器、看到整片盖顶或明显侧面 |
| 纯俯视 | 食物、碗盘、平铺布料、根茎、卷口 | 镜头沿竖直方向向下，垂直于承托面，正圆盘和卷口保持圆形 | 圆盘被压成椭圆、同时看见顶面和大片侧壁 |

金属锭统一正俯视。主面居中，四边倒角等宽，禁止露出前壁或两侧立面。用面内反光和压印表现金属，缩至每格 40 像素时复查压印和轮廓。风格试稿也遵守这一视角。

默认主轴水平或竖直。像弯角杯这样的自然曲线可以保留，杯口与底座仍水平。只允许物体结构必需的局部偏斜。旋转占格由游戏处理。厚度可为零，需要时以短边约 3%～8% 的窄边表现，不能借此倾斜镜头。禁止等距视角、三分之四视角和透视缩短。

## 每次生成的方向提示词

选一条写入提示词，另附具体主轴、轮廓、材质和识别特征。

- 正视用 “Orthographic straight-on front elevation, camera at object center height, zero pitch and yaw. Only the front face. Horizontal rim seen edge-on. No visible lid surface, interior or side wall.”
- 俯视用 “Orthographic plan view, camera directly overhead looking vertically down 90 degrees. Circular rims remain perfect circles. Top face only, optional narrow lower contour for thickness. No foreshortening.”
- 两者均加 “Align the main axis exactly vertically or horizontally. Zero roll. No diagonal staging, isometric or three-quarter view. No cast shadow, text or UI.”

## 使用痕迹只用于合适的用具

先判断物件用来做什么。只有反复操作的用具才考虑表现使用痕迹。具体看痕迹能否说明操作方式，能否在 48 像素下与材质纹理区分。缺少明确作用时就留白。

- 画用具时，先写清动作、接触面和留下的痕迹。例如毛笔在砚堂上掠过，墨痕顺着提按由宽转细，露出釉色。保留墨条和外形，让人看出用途。若痕迹像破损、污团或储液，调整或去掉。
- 食物、药剂、金银原料、宝石和首饰等不套用使用痕迹。材质本身的纹理、刻印和配方特征照常保留。不要为统一画风给整批图添加磨损。
- 按单件语义决定。釉彩砚虽归在贵重品中，仍是书写用具。同属贵重品的金锭和指环保留各自的材质和纹样。此区分仅用于绘制，不改变游戏标签。

仅给采用使用痕迹的用具追加提示词，按实物替换方括号内容。

> Show a localized trace of [action] on [contact surface]. Follow the direction and pressure of the motion. Leave the base material visible and keep the silhouette clean. The trace should read at 48 px. Avoid generic weathering or damage.

## 出图与验收

1. 用深暖棕轮廓、简洁色块和少量材质笔触。沿用 12% 干刷与统一接触阴影，避免重复烘焙。生成后按道具定义切图，核对 60 与 160 像素每格两套 PNG。
2. 逐件检查上述退回条件，再将物品放回同包。固定底板、格宽、位置与邻居，检查 80、60、48 像素。重点看盖顶、碗盘、卷口、侧边、主轴和浅色轮廓。方向不合格的素材单独重画。尺寸测试通过不代表方向合格。
3. 报告记录每件的方向、替换范围、基线提交和实机证据。运行 apothecary.tscn 时用 --before 指向基线 assets/items 目录，空格切换对照尺寸。无此参数时保留原有笔触对照。

## 格内居中

先排除接触阴影，按 alpha ≥ 0.5 的可见轮廓检查左右、上下留白，再看面积重心与人眼观感。四边包缝应在格区外，格距和格心固定。若只在边格出现偏移，先校正容器。若物体本身视觉偏重，用 bake_food.gd 中的 OPTICAL 按每格 60 像素记录微调，随分辨率缩放。不要将细长瓶颈、把手等形状的重心机械拉到正中央。缩至 48 像素复核相邻物品间距和阴影裁切。

## 首批风格参考集

用 apothecary.tscn 加 --references 打开十件图鉴。图鉴按最长边统一展示，仅供比较风格。真实比例以同包画面为准。后续生成先选同观察方向、同类材质的参考；参考图约束笔触、轮廓和明暗，新道具的形状与辨识特征仍由文字独立指定。

| 观察方向 | assets/items/@2x 下的文件名（不含扩展名） | 参考特征 |
|---|---|---|
| 正视 | salve、healing_draught、sealed_wine_jar、ale、antidote_satchel | 陶罐口沿、玻璃液面、布封、木材、束口结构 |
| 俯视 | ration、bandage_roll、vegetable_soup、roast_meat_2、roast_meat_4 | 方形边缘、卷芯、圆碗、自然轮廓、整盘陈列 |

## 异形道具与局部动效

- 先按 ItemShape 标出缺口。轮廓和接触阴影都不能进入空格，靠缺口的部分留出间距。用同色邻物、异色邻物和全部填入三种情况检查。允许玩家主动拼出组合感，悬停反馈只应突出当前道具的真实形状。
- 神话道具先看静态稿，再开局部动效。主要识别特征须保留在静态贴图里。固定外轮廓、接触阴影和相邻物品，以实机格宽检查动效是否引入模糊或越界。
- oddities.tscn 默认对照填装前后。用 --before 指向从 591ec0b27 导出的基线根目录，可在两只同样装有 53 件道具的包内对照。导出命令见[实测报告](../../docs/reports/testing/2026-12-15-pulse.md)。
- 血色红宝石由相邻切面的明暗拼出心脏轮廓，避免独立描边或器官纹理。高光沿切面传递，切面交点不动。oddities.tscn 用 --before-motion 对照 d802d2d03，历史随机版复现见[切面脉搏报告](../../docs/reports/testing/2026-12-15-facets.md)。

## 血色红宝石定稿与六件贵重品

血色红宝石采用 D。1.5 倍速入射，心形附近加速，心形切面用 30% 时间亮起、70% 回落，3 秒一次。外缘反光系数为 0.8。四组对照仍可在 `ruby_sweep.tscn` 查看。过去的随机脉搏仅作历史参考。

游戏中 `ItemPainter.draw_art` 对血色红宝石使用 `ui/inventory/blood_ruby.gd` 的共享渲染纹理。只在首次绘制相应尺寸时创建，60 和 160 像素各最多一份。背包、商店、拖拽等沿用原绘制顺序和着色。纯无头模式回退到静态贴图。运行 `bake_ruby_sweep.gd` 从 `masters/ruby_sweep.png` 同步生成对照和成品两档 PNG。

六件一格贵重品的独立母图及[绘画提示词](masters/valuables_six/prompts.md)存放于 `masters/valuables_six/`。先检查母图和小尺寸辨识度，确认后再写回。以下命令从仓库根目录执行。

```sh
godot --headless --script res://tools/field_kit/bake_valuables_six.gd
godot --headless --script res://tools/field_kit/bake_valuables_six.gd -- --write
godot --headless --import
godot --rendering-method gl_compatibility --resolution 1600x1000 res://tools/field_kit/valuables_six.tscn
```

验收外部分支时可用 `-- --source <母图目录>`，默认只校验。试装采用与前几批相同的亚麻底板和实际 InventoryView，关掉稀有度底色。空格轮换 80、60、48 像素，摆位由游戏物品定义校验。六件均沿用原有 ID 和占格。

## 金银器与釉彩砚

[本批母图与提示词](masters/precious_metals/prompts.md)包括银条、大银锭、金锭、银酒杯、金项圈和鎏金祭碗的绘制说明。釉彩砚更新于 `masters/valuables_six/glazed_inkstone.png`，上批提示词保留原始设计。金银块、金条、罗盘和银质胸针等沿用现有成品，可在同一包内比较两批的比例、金属反光和轮廓。

```sh
godot --headless --script res://tools/field_kit/bake_valuables_six.gd -- --metals
godot --headless --script res://tools/field_kit/bake_valuables_six.gd -- --metals --write
godot --headless --import
godot --rendering-method gl_compatibility --resolution 1600x1000 res://tools/field_kit/valuables_six.tscn -- --metals
```

加 `--metals` 后，烘焙器的 `--source` 指向同时包含 `precious_metals/` 和 `valuables_six/` 的母图根目录。按实际占格等比缩放，每格输出 60 和 160 像素两档。试装场景左侧是 24 件道具占满的 9×5 行囊，右侧放大一格釉彩砚。空格键轮换格宽。

[上轮五件局部修订](../../docs/reports/testing/2026-12-16-ink-traces.md)精简了银条和金锭的月桂压印，加粗了银酒杯的杯柄，放大了金项圈的红宝石。釉彩砚目前采用 A 版轻弧加宽后的毛笔扫痕。两批共用同一张砚台母图，沿用上方命令即可复现[当前版本](../../docs/reports/testing/2026-12-16-ink-brush.md)。历次提示词见[局部改稿记录](masters/precious_metals/retouch.md)。
