# 六件金银器与釉彩砚同包验收

2026-12-16，Godot 4.7.2 Compatibility，1600×1000，固定 48 fps。美术分支 `codex/item-art-refresh`，对照基线 `8610cbb37`。云端绘制见 [绘画稿 PR #1665](https://github.com/oZlUche/packsoudc/pull/1665) 的 `dbde5a556` 和[提示词](../../../tools/field_kit/masters/precious_metals/prompts.md)。只取独立透明母图与绘制记录。本地沿用干刷、接触阴影、金属明暗处理和物品绘制路径。

## 画面与尺度

`InventoryView` 在普通亚麻包底上显示 `GridInventory` 中的 24 件真实道具，关闭稀有度底色。45 格全满，右侧放大的砚台沿用 `ItemPainter`。两次运行中背包摆位、材质和红宝石 D 动画设置一致。未改物品定义、物品数量、占格或玩法。以左上角为 (0,0)，尺寸为每格 60 像素时成品 PNG 的可见外接框，透明度通道至少 128，排除接触阴影。

| 道具 | 起点 | 占格 | 原尺寸 → 新尺寸，像素 | 观察方向 |
|---|---|---|---|---|
| 银条 silver_bar | (3,0) | 2×1 | 104×34 → 92×46 | 俯视 |
| 大银锭 silver_ingot_large | (5,0) | 3×1 | 164×44 → 151×50 | 俯视 |
| 金锭 gold_ingot | (5,1) | 3×1 | 164×44 → 151×50 | 俯视 |
| 银酒杯 silver_goblet | (8,0) | 1×2 | 44×108 → 50×98 | 正视 |
| 金项圈 gold_torque | (2,3) | 2×1 | 100×53 → 99×50 | 俯视 |
| 鎏金祭碗 gilded_phiale | (5,3) | 2×1 | 108×45 → 100×50 | 正视 |
| 釉彩砚 glazed_inkstone | (6,2) | 1×1 | 46×37 → 45×46 | 俯视 |

现有银块、金块和金条为 41×37、43×38 和 91×46。新银条与金条等高，宽度相差 1 像素。两个大锭同宽同高。云端导出时对银条、双锭和祭碗分别修正横纵比例，本地按母图轮廓等比缩放。银杯、项圈、祭碗和砚台在合成阴影前沿透明轮廓额外补墨，每 60 像素格约 0.18 像素。保留内部纹样。

以 60 像素成品的可见像素计算亮度分量（0.2126R + 0.7152G + 0.0722B，8 位 sRGB），银条、大银锭、银酒杯的第 95 百分位由 232、232、226 降到 197、211、210。原金条与新金锭分别为 190、194。

## 复现步骤

从仓库根目录运行，提前建立输出目录 old 和 new。基线使用本次预览场景，在独立测试副本中仅将表中七个 ID 对应的 `assets/items/` 和 `assets/items/@2x/` PNG 换成基线文件。导入后，分别用 `--metals --baseline --proof old`、`--metals --baseline --normal --record old` 运行下列场景。`--baseline` 只切换说明文字。恢复新版资源后执行下列命令。

```sh
godot --headless --script res://tools/field_kit/bake_valuables_six.gd -- --metals --write
godot --headless --import
godot --rendering-method gl_compatibility --resolution 1600x1000 --fixed-fps 48 res://tools/field_kit/valuables_six.tscn -- --metals --proof new
godot --rendering-method gl_compatibility --resolution 1600x1000 --fixed-fps 48 res://tools/field_kit/valuables_six.tscn -- --metals --normal --record new
godot --headless --script res://tests/run_tests.gd -- test_item_art_201.gd test_blessed_art_205.gd test_board_art.gd
```

## 验证结果与边界

- 实机核验通过。七件共生成 14 张成品，透明轮廓中心在两个轴上的偏差均不超过 0.5 像素。80、60、48 像素三档对照，按每档左上角 (606 − 4.5 × 格宽, 508 − 2.5 × 格宽) 逐像素比较 9×5 格，均只有上表 15 格发生变化。其余 30 格相同。
- 60 像素档录制 6 秒、288 帧。中心红宝石高亮峰段在第 34–38、178–182 帧，间隔 144 帧。对照 GIF 采用前 144 帧，保存一个完整周期。金银器保持静态。
- 游戏问题与美术观察。本轮未发现遮挡、越界或错位。墨条、墨池在 48 像素仍分开可见，分界过直，砚堂略空。银杯的柄与金锭的月桂细叶在 48 像素偏细，60 像素能辨认。金属成对放置时，旧金条的线条比新银条粗。
- 三个定向套件分别通过 16、76、71 项断言，合计 163 项。未见测试工具报错或预期负向用例日志。
- 未覆盖完整游戏回归、实际搜刮流程、拖动、旋转、跨包加成及不同底板。

本地证据存于 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/silversmith/`。根目录与 `after/` 下的 `mixed-{80,60,48}.png`、`frames/` 分别为旧版和新版截图及原始帧。`after/compare.gif` 为同相位左右对照，`after/inkstone.png` 为砚台特写，`after/mixed.mp4` 为 60 像素实机录像。测试日志见 `after/tests.log`。
