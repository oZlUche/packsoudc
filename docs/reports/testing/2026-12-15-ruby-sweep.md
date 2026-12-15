# 血色红宝石 · 斜光穿过切面的四组实验

2026-12-15，Godot 4.7.2 Compatibility，1600×1000，分支 codex/item-art-refresh，基线 07959378d。只使用 tools/field_kit 下的独立场景。正式道具、占格和原随机动效没有更新。

## 实验设计

- 用同一张俯视的梨形红宝石，暗酒红外圈，偏亮的樱红内层。上缘左右不等高，心尖偏右。切面共用交点，明暗自然构成心形，保留原来的暖棕轮廓、干刷和接触阴影。配色参考 [GIA 红宝石资料图 2、3 的图像描述](https://www.gia.edu/dam/migrated-assets/docs/doc1/WN19-ruby-geographic-origin-determination.pdf)，外暗内亮是本次美术取舍。
- 斜光固定从左上移向右下。以母图 (597,557) 为基准，对每个像素做点积投影，得到光带扫到它的时刻。投影方向 (0.84,0.54)，速度每秒 940 母图像素。基准点在 0.9 秒过光。用 smoothstep 形成窄亮部和柔和反光。实现可参照 [Godot 着色器函数](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/shader_functions.html)。
- 另外计算内部三角面的亮度，属于同一切面的三角形共用时序。每个周期只有一道光。所有纹理坐标和顶点静止。3 秒循环仅用于短时对照，不决定正式游戏里的频率。实验初稿沿用基线暗心和硬光带，成片统一使用重画的亮心和柔和光带。
- A 逐面点亮。按光到达切面中心的时刻抬亮该面。B 向心单跳。外侧先亮先退，中心留亮，形成一次汇聚。C 强弱双跳。将七面旧稿扩展成多面新稿，主拍顺光、弱拍反向回亮。D 收缩回弹。外侧先压暗，内部高光收拢，随后向外舒展。D 的面积变化来自亮度分布。
- 5×3 样板通过 GridInventory 放入 7 件道具，固定红宝石两旁的麦酒和金印等邻物。四列共用摆位，邻物静止。上排 160 像素贴图放大展示，下排 60 像素贴图按实际格宽绘制。

## 复现

先创建 out60 和 out48 两个输出目录。仓库已有 60、160 两套试样。只有重烘时才需要运行 bake_ruby_sweep.gd，再导入一次。换母图时同步检查 ruby_sweep.gdshader 的裁边和交点。

```sh
godot --headless --import
godot --rendering-method gl_compatibility --resolution 1600x1000 res://tools/field_kit/ruby_sweep.tscn -- --proof out60
godot --rendering-method gl_compatibility --resolution 1600x1000 --fixed-fps 48 res://tools/field_kit/ruby_sweep.tscn -- --record out60
godot --rendering-method gl_compatibility --resolution 1600x1000 --fixed-fps 48 res://tools/field_kit/ruby_sweep.tscn -- --small --record out48
```

去掉用户参数可交互查看。空格暂停，S 切换半速，V 切换 60 和 48 像素，左右键按 1/48 秒步进。

## 结果

- 静帧和两档录制日志均为 SWEEP_OK modes=4 items=7。每档 144 帧。0 秒与 1.65 秒 PNG 的 SHA-256 一致，说明这一轮已完全退光。早期复用着色器时验证过旧随机样板的四帧与基线一致，最终将实验代码完整移至独立文件。
- 在原始录制帧中用 FFmpeg signalstats 测量中心方块的 YAVG。60 像素取 20×20，48 像素取 16×16，中心坐标 (212/604/996/1388,736)。亮度数值只用来比较同一画面内的节奏。

| 方案 | 60 像素 | 48 像素 |
|---|---|---|
| A | 1.04 秒峰值 103.3 | 1.04 秒峰值 103.4 |
| B | 0.96 秒峰值 122.9 | 0.96 秒峰值 123.1 |
| C | 第 42、48、54 帧依次为 120.4、94.2、114.1 | 同三帧依次为 120.6、94.3、114.3 |
| D | 1.08 秒主峰 111.3 | 1.08 秒主峰 111.5 |

- C 的两个峰值相距 0.25 秒，D 须结合空间分布观察。未发现正式游戏或测试工具故障，无预期负向用例。未做正式局内接入、全量回归、设备性能测试或玩家盲测。
- 本地证据保存在 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/sweep/` 中的 facets.gif、duet.gif、normal.mp4、mini/normal.mp4、half.mp4、sweep-0.png 至 sweep-8.png 及日志。
