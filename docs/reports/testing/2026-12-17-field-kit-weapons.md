# 行囊武器比例与格形复验

2026-12-17 · Godot 4.7.2 · 美术分支 `codex/item-art-refresh` · 对照版本 `74e2f7f19`

## 成因与调整

图鉴和生产图均按比例显示。以 alpha 至少 128 的像素为界，旧处刑巨刃和刽子手巨斧的原画主体均为 1060×1060，高清图均为 416×416。旧批次为铺满九格，主动缩短了握柄并加宽刃面。同格试排中，细长剑身两侧明明留白却不能放东西。因此按武器结构决定格形，同时核对可插放区域、重量和默认价值。

| 系列 | 件数 | 原占格 → 新占格 | 新布局 |
|---|---:|---|---|
| 战锤 | 1 | 5 → 5 | 保留 3×3 的 T 形 |
| 粗制弓 | 1 | 5 → 6 | 2×3，补全弓弦侧 |
| 骨铁大棒 | 2 | 9 → 8 | 2×4 |
| 骨钢双手剑 | 2 | 9 → 7 | 3×5，只有护手横跨三格 |
| 处刑巨刃 | 2 | 9 → 8 | 2×5，柄右侧空两格 |
| 刽子手巨斧 | 2 | 9 → 8 | 3×4，上两排为斧头 |
| 崩山、陨铁大锤 | 4 | 9 → 9 | 3×5，上两排为锤头 |

14 件重绘，13 件改形。图鉴 426 件共 1362 格，净减 9 格。战斗参数未改动。按现有规则，骨钢双手剑重量从 36 降至 28，默认价值从 675 降至 525，每格伤害提高。粗制弓重量从 5 增至 6，默认价值从 25 增至 30。五格长的武器对连续空间要求更高。

新稿用较亮的冷钢、暖木和骨色区分材质，保留轮廓和少量笔触。取普通贴图 alpha 至少 128 的像素，按 0.2126R + 0.7152G + 0.0722B 计算 8 位亮度，各件等权取平均，14 件由约 74 提至 132。其余 124 件武器贴图未改。云端母图及绘制记录见 `tools/field_kit/masters/weapon_review/`。

## 复现及结果

1. 在项目根用 Godot 无头运行 `--headless --script res://tools/field_kit/bake_valuables_six.gd -- --weapon-review`。重建时追加 `--write`，再执行 `--headless --import`。该入口只处理复审目录中有母图的武器。两档生产图共 28 张。
2. 执行 `node tools/field_kit/atlas/build.mjs --check`。图鉴校验通过，浏览器查看三种排列和五种视图的 15 个组合，以及 22 张状态图。
3. 在对照版本和本次版本分别运行下方场景，替换批号和输出目录。对照版本加 `--baseline`。041、042、043、044、045、049 六组均输出 48、60、80 像素格宽并通过 MIXED_OK。因占格变化，自动填入的其他物品及位置可能不同。新版 042 和 043 另加 `--layered`，各有 6 个包、3 件目标、3 件跨包，分别共 25、22 件物品。未见柄边邻物被遮挡。
4. 运行以下 15 个定向套件，1399 项断言全部通过，跳过 0 项。负向用例中未知模块、移除非空包、重复摆放、未知物品及损坏存档 JSON 解析报错属于预期日志。
5. 执行 `godot --headless --script res://tools/check_balance_scenarios.gd`。改形后一度新增 10 套布局失败。仅改位置与旋转，保留原物品和包，复验后 108 套中 102 套通过。与基线对比，无新增失败。

```sh
godot --rendering-method gl_compatibility --resolution 1600x1000 --audio-driver Dummy --fixed-fps 48 --quit-after 150 res://tools/field_kit/night/preview.tscn -- --batch 043 --proof "D:/proof/043"
godot --headless --script res://tests/run_tests.gd -- test_content_pipeline.gd test_content_snapshot.gd test_item_shape.gd test_shapes_143.gd test_grid_inventory.gd test_board_bags.gd test_item_value.gd test_enemy_placer_165.gd test_inventory_service.gd test_encumbrance.gd test_save_reliability_173.gd test_calibration.gd test_item_art_201.gd test_blessed_art_205.gd test_board_art.gd
```

## 既有问题和范围

- 参考配装既有 5 套布局非法，分别为 `blade+drill+phalera/2/0`、`blade+drill/1/2`、`blade+sun/1/2`、`blade/1/2`、`shield/3/1`。另有 `burst/2/1` 缺失并移除骨钢矛。前后均有 60 套中 50 套与自动重建结果不同。该检查仍报错。
- 数据和工具核验发现，苦艮根及其变体缺少历史变形登记，另有编辑器占格落后于实机。补齐登记，同步苦艮根、麦酒、帝国金印、大理石头像和四件烤肉的编辑器数据，未改这些道具的实机形状。快照仅更新涉及的 49 条，含武器及变体 47 条、苦艮根及变体 2 条。
- 未跑全量回归、所有旧存档迁移或战斗平衡模拟。旧存档原位空间不足时可能重排，实际收益变化仍需试玩。
- 本地证据保存在 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/weapons/` 的 `before/`、`after/`、`layered/`、`comparison.png`、`bags-48.png`、`final-tests.log`、`baseline-balance.log`、`balance.log`。截图与日志不入库。
