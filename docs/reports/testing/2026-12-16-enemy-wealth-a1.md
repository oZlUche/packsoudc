# P07-L1-14 · 战点收益查询与地图浮窗

2026-12-16 · [任务卡](../../collaboration/推进/发布/P07-L1-14.md) · [#1640](https://github.com/oZlUche/packsoudc/pull/1640) · [主线决定](../../collaboration/推进/acceptance.md#wealth-a1)

**收益查询可交下游。修正变化后的浮窗展示和完整预览只读性暂未签收。** 本次从候选独立运行定向用例和取帧工具。仅核 A1，继续 A2。候选默认关闭。

## 版本和操作

[代码 f9ba0e0e2](https://github.com/oZlUche/packsoudc/commit/f9ba0e0e2ee075382dbb94bb58535cf66a206c14) 相对 `3c2bc9731` 增加[收益规则](https://github.com/oZlUche/packsoudc/blob/f9ba0e0e2ee075382dbb94bb58535cf66a206c14/core/run/p07/p07_enemy_wealth.gd)、[地图接线](https://github.com/oZlUche/packsoudc/blob/f9ba0e0e2ee075382dbb94bb58535cf66a206c14/ui/game/map_screen.gd#L1109-L1116)、两套用例与取帧工具，未改正式发奖。后续 `c993d632f` 仅追加开发侧 24 张图。独立检出项目文件，隔离用户目录，使用 Linux、Godot 4.7.1.stable.official.a13da4feb、Xvfb 和 Mesa llvmpipe。以下用 godot 代指该二进制。

```bash
godot --headless --path . --editor --import
xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tests/run_tests.gd -- /test_p07_enemy_wealth
PACKSDC_TEXT_SIZE="$size" xvfb-run -a -s "-screen 0 1920x1200x24" godot --audio-driver Dummy --path . --rendering-driver opengl3 --script res://tools/p07/p07_enemy_wealth_shot.gd -- "$out" "$lang"
```

导入退出 0。定向退出 0，[规则](https://github.com/oZlUche/packsoudc/blob/f9ba0e0e2ee075382dbb94bb58535cf66a206c14/tests/run/test_p07_enemy_wealth.gd) 40 项和[地图窗口](https://github.com/oZlUche/packsoudc/blob/f9ba0e0e2ee075382dbb94bb58535cf66a206c14/tests/ui/test_p07_enemy_wealth_flow.gd) 35 项断言通过，跳过 0。取帧按 zh、en 各 small、medium、large 运行，六次均退出 0，各 4 张 1600×900 PNG。共享目录未挂载，原始记录暂存本次执行环境 `/workspace/scratch/p07-check-wealth-f9ba0e0e2/`，含 results、tests.log、语言-字号.log 及同名图目录。未将截图写入仓库。

## 主线实测

- 构造输入，比较预估与直接调用战斗奖励入口后的钱包增量。30 → 36 → 40、11 → 17 → 19 一致，求饶仍按 30 × 3 得 90。确认零额与隐藏分开。大地「万象」途经或到达未见类型时只给基础。非战斗、失效、已清和未公开情报不展示财富。
- 种子 38、起点 7，开启候选与节点浮窗。中英文窗口用例直接触发悬停，收益行跟在敌情下，旧摘要同源。同点关闭候选对照通过。20 次移出再移入前后，钱包、倒计时、跑图随机流和账号文件相同。编号断言仅覆盖随后 20 次纯查询与格式化。
- [取帧工具](https://github.com/oZlUche/packsoudc/blob/f9ba0e0e2ee075382dbb94bb58535cf66a206c14/tools/p07/p07_enemy_wealth_shot.gd) 第 1 步在节点 26 显示基础 27。第 2 步构造倍率 1.2 与钱包 +10%，重新悬停同点。六次均算出 27 → 32 → 35。逐组比对第二帧与浮窗日志如下。第 3、4 步日志分别为非战斗点 17 与隐藏敌情 20，均未带出财富。

| 语言 | 小 | 中 | 大 |
|---|---|---|---|
| 中文 | 只见 27 | 只见 27 | 只见 27 |
| 英文 | 27、预计 35 及明细 | 只见 27 | 只见 27 |

## 证据边界

- [QA-Enemy-Wealth-Refresh](../../collaboration/qa/未解决区/QA-Enemy-Wealth-Refresh.md) 已交检验。取帧未断言最终显示，五组缺预计金额，正常玩家输入是否触发待核。没有少发金币的实测证据。
- [QA-Enemy-Preview-UID](../../collaboration/qa/未解决区/QA-Enemy-Preview-UID.md) 已交检验。主线静读确认旧敌情估算使用正式创建入口。[开发反馈](https://github.com/oZlUche/packsoudc/pull/1640#issuecomment-7779404018)称一次增加 10、20 次增加 200，增量未经主线实测。
- [退出对照](../../collaboration/qa/未解决区/QA-Earth-Preview.md#wealth-a1)有纹理、RID、ObjectDB 和资源残留，图形驱动报告不支持切换垂直同步。没有将这些日志归为预期负例。隐藏、已清与零值为预期边界。
- 未核真实指针、手柄、钉住换装、真实战后整场结算、展开敌盘、完整回归、真人体验及实机。上述自动图形覆盖不代表这些项目通过。
