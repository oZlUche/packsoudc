# 贵重品、食物与药剂混排

基线 e0891acdd，Windows Godot 4.7.2 Compatibility，1600×1000。沿用十件风格参考、深棕描边、12% 干刷与统一接触阴影。三张母图的顺序见 bake_treasures.gd。交付 18 个正式 ID 的两套 PNG，未修改道具定义、稀有度、价值或占格。每个 ID 在包内只放一次。9×9 亚麻包为独立预览容器。

## 观察方向与档位

| 方向 | 优良 | 稀有 | 史诗 | 传说 | 神话 |
|---|---|---|---|---|---|
| 俯视 | 银块 | 金块 | 金条、青铜镜、玉蝉、紫晶洞、珍珠坠子 | 金蝉、祖母绿、虫珀 | 血色红宝石、星盘 |
| 正视 | — | 陶俑、石雕小像 | 大理石头像、银面具 | 宝石王冠 | 帝国金印 |

石雕小像采用猫头鹰造型，金印采用鹰钮。圆镜与星盘保留正圆，金条长轴水平，立像与冠印不露顶面。静态验收没有加光效、稀有度边框或标记。

## 复现

运行 tools/field_kit/treasures.tscn，空格切换 84 像素含稀有度清单及 60、48 像素无标注混排。第一行仅用于重新切图，会覆盖 36 张贵重品贴图。输出目录需存在。

```sh
godot --headless -s tools/field_kit/bake_treasures.gd
godot --headless --import
godot --rendering-method gl_compatibility --resolution 1600x1000 res://tools/field_kit/treasures.tscn -- --proof <output_directory>
```

## 验证

- TREASURE_BAKE_OK 36，TREASURE_PROOF_OK=true items=47 valuables=18。检查正式定义、ID 唯一、贵重品标签、双档纹理尺寸、同包归属与 81 格覆盖。三档格宽实机复核。48 像素下金印底座纹饰细小，星盘靠深蓝底色和金线对比突出。
- 以 60 像素每格 PNG 中 alpha ≥ 128 的像素为样本，按 0.2126R + 0.7152G + 0.0722B ≥ 225 筛查高亮区域。珍珠坠子 15.04%、大理石头像 2.14%、银面具 0.06%，其余均为零。亮部集中在浅色材质，指标仅辅助人工复核。
- TestCase 运行 test_food_eat_458 的 run_eat_once 与 run_fruit_drinks_roast，以及 test_item_art_201 的 run_manifest、run_variants、run_canvas、run_rotation。105 项检查，0 失败，0 跳过。
- 未观察到游戏缺陷或工具异常，无预期负向用例。未覆盖完整跑局、交互、动态效果和全量回归。
- 本地输出 G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0 下的 treasure.png、treasure-small.png、treasures.log 和 treasure_tests.log。
