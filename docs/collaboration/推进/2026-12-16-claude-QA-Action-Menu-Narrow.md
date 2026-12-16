# QA-Action-Menu · L1-16 窄版面夹具（fix-03 r1）

- 来源：[QA-Action-Menu](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Action-Menu.md)「#1655 780777877 测试前提不成立，待修夹具」。
- 基线 L1-16 `979a9f598`；分支 `fix/QA-Action-Menu-Narrow-r1` → `collab/p07-l1-16-encounter-actions-r1`。认领 `d30267d95`，代码 `63747c44f`。

## 原因

测试工具前提，不是游戏问题。图形环境里建场（`WindowSetup.apply`）按设置把窗口重设为 1600×900，画面拉伸后逻辑宽 1777，大字号 1777 / 1.25 = 1422，仍高于 1400，所以按宽版排。无头环境不走窗口设置，逻辑宽 1600，所以无头一直通过。截图工具同样在建场前设窗口。

## 改法

- `frame_narrow`：建场后再设 `root.size = 1600×1000`，先断言有效宽度（大字号 < 1400、中字号 ≥ 1400）和战前屏自己的 `narrow()`，再核收纳与分列；结束恢复原窗口尺寸。中英各跑一次，`行动 3/3` 按当前语言取文案。保留菜单内断言和宽版反例。
- `tools/p07/p07_encounter_actions_shot.gd`：同样改为建场后设窗口，并打印实际视口与有效宽度；顺带出发前定语言、清掉「挑一个出生点」的工具残留提示。
- 不改游戏阈值、布局和玩家文字。

## 验证

图形大字号：修前失败 1 项，修后 78 项通过；去掉建场后设窗口的变异失败 6 项。无头 78 项通过。截图工具中英大字号（1600、1280 宽）都收纳，中字号分列。警告只剩基线。详见证据 `docs/reports/testing/evidence/2026-12-16-qa-action-menu-narrow/`。
