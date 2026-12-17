# 单手剑护手与骑枪平视复验

2026-12-17 · Godot 4.7.2 · codex/item-art-refresh · 对照 e76692ce8

## 交付范围

本轮暂停整体画风变更。仅重绘帝国佩剑、秘银附魔长剑、龙骑枪、霜纹龙骑枪。138 件武器的实占总数从 794 变为 790。未动双持、其他长柄与重型武器、玩家背包、敌人和教程。

- 两把单手剑原为 3×4 十字形，各实占 6 格。现为一列 4 格，保留剑身、握柄、红蓝宝石主题，取消长护手两翼。60 像素档两剑的主体分别为 45×227 和 46×227。仅减去两段金属护手的估计重量，各从 18 降到 16，价格显式保留为 1200 和 450，伤害仍为 89 和 38。没有以体积缩减为由降低伤害。
- 两剑低于大地赐福 5 格门槛，沿用放血刀的存档替换方式。旧的 imperial_sword_earth 和 mithril_sword_earth 分别替换为同名基础剑，保留实例编号并记录替换，大地赐福不保留。形状表和快照仅同步相关条目。
- 两支骑枪仍为 1×8。护盘从可见下表面的圆弧改为正交侧面直边，保留锥形枪尖、皮革握把、霜纹和原数值。

## 复现

在项目根目录执行下列命令。导出预检可在确认后追加 --write，并将 049 换成 053、054。图鉴重建去掉 --check。

```sh
godot --headless --script res://tools/field_kit/bake_valuables_six.gd -- --batch 049
godot --headless --import
node tools/field_kit/atlas/build.mjs --check
godot --headless --script res://tests/run_tests.gd -- test_shapes_143.gd
godot --headless --script res://tests/run_tests.gd -- test_content_snapshot.gd test_item_art_201.gd test_blessed_art_205.gd test_save_reliability_173.gd test_content_pipeline.gd test_board_art.gd
```

- 内容快照、物品贴图、赐福贴图、存档、内容导入与棋盘美术 6 套共 876 项通过。新增旧档用例覆盖两种大地赐福实例、无折价、同名替换及编号保留。
- 格形套件 60 项中通过 59 项。新增检查按两把剑的实际横竖边界、实占格数、原伤害、原价和新重量复验。秘银剑不再套用旧异形按格换算。唯一失败项为[上一轮](2026-12-17-field-kit-length.md)已有的 preset_elite 在两个皮包下溢出一件，预设使用钢双手剑，与这四件无关。未改动该断言。未复跑全量游戏或平衡模拟。
- 负向用例中预期出现损坏存档和非法输入等报错。无头退出有 ObjectDB 及资源未释放告警，未排查来源。
- 图鉴核验 426 件和 22 张状态贴图。两档逐格统计主体 alpha 至少 128 的像素，138 件实际形状一致，只有这 4 件的 8 张贴图改变。新图包围盒中心偏差小于 0.04 格。用实际 InventoryView 在 9×5 棋盘铺六个包，横放本轮四件以及原有长剑、钢双刀、钢斧，再填入其他物品。该画面为测试布置。
- Chromium 核对按类型、稀有度和格数排列的图鉴各 138 件。复验离线版按 V 切换以及详情中护手修改前后的重量，验证 360、390、810、1024、1440 像素视口未横向溢出，窄屏对照区内部可滚动。
- 本地证据在 G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/weapons/guard/。four.png 为同格宽对照，tray.png 为实机混装，armory.html 为单文件图鉴，ret.log 与 shape.log 为定向运行结果。截图和临时文件按项目约定不进仓库。
