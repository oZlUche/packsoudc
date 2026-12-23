# QA-Brutus-Replay · r1 修复简报（fix-05）

2026-12-17 · [原单](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Brutus-Replay.md) · [认领记录](../qa/工作中/fix-05/QA-Brutus-Replay-r1.md) · 分支 `fix/QA-Brutus-Replay-r1` → PR 目标 `collab/p07-l2-10-brutus-load-r1`（勿合并）

## 1. 先核与原因

- L2-10 分支在 `4b2708491` 之后只有记录提交 `e785d3107`，没有补帧。
- 复现（`e785d3107`，英文大号）：第 27 `trip` 与第 28 `no_book` 两帧逐字节相同。
- 原因是取帧位置，不是游戏缺陷：窗口每次刷新把右侧报告栏滚回顶部（`_refresh` 设 `scroll_vertical = 0`），「一路几战」在报告栏下方；左栏的预约键也在列表底部。第 27～29 步改的只是这两处，取到的可见区都停在上半截。数据断言本来就区分实扣 2 与 3。

## 2. 修法（只改工具 `tools/p07/p07_brutus_load.gd`）

- 取帧模式下，`trip`、`no_book`、`trip_real` 三步在每步第 4 帧把右栏滚到「一路几战」标题，左栏滚到让 03S3 预约键露出（写窗口 `_keep_left`，窗口自己的跟随滚动会保持它）；第 8 帧截图前断言标题和预约键都整块在各自的滚动区内，截后把左栏还原到原值，后续步骤照旧。
- 不改游戏布局、文案、数值；31 步与原断言不变。

## 3. 自测

| 命令（Godot 4.7.1，xvfb，opengl3，HOME/TMPDIR=/tmp/gbrr） | 结果 |
|---|---|
| `PACKSDC_TEXT_SIZE=<small/medium/large> xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_brutus_load.gd -- --replay --shot=<dir> --lang=<zh/en>`，中英三档共 6 组 | 6 组均 `REPLAY OK · 31 steps · 0 mismatches`，退出 0；每组第 27～29 帧三张互不相同，可见性断言 3 次全 ok |
| 修前 vs 修后英文大号 31 帧逐字节比对 | 只有第 27、28、29 帧不同，其余 28 帧（含第 30 帧重新开始）完全一致 |
| `bash tools/test.sh --related test_p07_brutus_load` | 1388 项 / 3 套件通过，退出 0 |
| `bash tools/warnings.sh` | 3 条，都在 `tools/field_kit/bake.gd`（本分支基线既有），本次文件 0 条 |

修后英文大号：第 27 帧「Fight 2 Elite battle: lost · cost 3 · cut 1 (【Breather】) · lost 2 · layers 0 → 2」，预约键亮；第 28 帧「cut 0 · lost 3 · layers 0 → 3」，之后每战回复 15，预约键暗；第 29 帧真实路线精英 2 → 1、普通 1 → 1。证据：`docs/reports/testing/evidence/2026-12-17-qa-brutus-replay/`（哈希、重放日志、套件、警告）；PNG 在项目共享目录 `fix-05/qa-brutus-replay/`（修前 3 张 + 修后 6 组各 3 张）。

## 4. 顺带发现（未改，交检验线）

- 报告栏「八张牌」对照行把定点数原样显示，如「【以身护货】（生命与护甲共失）：2400000 / 2400000 · 1750000 / 1510000」「【硬撑】（剩余生命）：600000 / 700000」，中英都有；同窗其他行用 `n()` 换算成 240、60；`eight_lines()`（`ui/game/p07_brutus_load_window.gd` L868）直接 `int()` 输出，用时类指标不受影响。属演练窗口文案，按规则交检验线判定是否另立单，本单不改。

## 5. 未覆盖

- 未模拟玩家手动拖动滚动条，只核工具取帧位置；滚动后可读性以帧为证。
