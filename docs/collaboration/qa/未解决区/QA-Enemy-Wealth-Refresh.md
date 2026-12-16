# QA-Enemy-Wealth-Refresh · 同一战点修正后仍只显示基础额

2026-12-16 · [队列](README.md) · [主线报告与命令](../../../reports/testing/2026-12-16-enemy-wealth-a1.md) · [设计决定](../../推进/acceptance.md#wealth-a1)

**待检验线核实。** [#1640](https://github.com/oZlUche/packsoudc/pull/1640) 的 `collab/p07-l1-14-enemy-wealth-r1`，代码 [f9ba0e0e2](https://github.com/oZlUche/packsoudc/commit/f9ba0e0e2ee075382dbb94bb58535cf66a206c14)。影响预计到手的展示和证据可信度。不据此判定真实战斗少发钱。与[预览占号](QA-Enemy-Preview-UID.md)分开跟进。

1. 主线在 Godot 4.7.1 图形环境执行[取帧工具](https://github.com/oZlUche/packsoudc/blob/f9ba0e0e2ee075382dbb94bb58535cf66a206c14/tools/p07/p07_enemy_wealth_shot.gd#L87-L125)。种子 38，起点 7，节点 26。首帧基础 27，再构造军功 ×1.2 和战斗钱包 +10%，移出并重新悬停同一点。六组查询均为 `expected`，应见基础 27、预计 35，明细 27 → 32 → 35。
2. 本次六次进程均退出 0。[窗口用例](https://github.com/oZlUche/packsoudc/blob/f9ba0e0e2ee075382dbb94bb58535cf66a206c14/tests/ui/test_p07_enemy_wealth_flow.gd#L62-L78)的直接回调断言通过，但在第二张图及第二条 `TIP 26`，中文三档和英文中、大档只显示 27，英文小档显示完整链。对应日志与 PNG 见报告。仅说明这批样本的差异，不能按语言或字号直接定因。
3. 检验线在同一版对照回调、真实指针移出重入、自动或主动钉住、聚焦和改点，记录修改前后的实际钉住状态、查询、浮窗文字及渲染后帧。区分构造修正、真实可变加成和取帧时序，先查同分支后续交件，避免与 A2 同改。若只影响工具，补状态断言和可重复证据。若正常可达，按来源分派单一修复，保留正式玩法关闭对照。
4. 预期在信息确定时给出当前预计值，未知修正退回基础，隐藏或清敌不残留旧数。补齐中英三档对照、实测 SHA、命令、退出码、缺口与修复 PR，检验线独立复测归档。A2 和下游纯计算继续。

<a id="pin-a2"></a>
## A2 展开与情报边界

[#1640](https://github.com/oZlUche/packsoudc/pull/1640) `00ae9b70b` 新增钉住后重画。[独立定向](../../../reports/testing/2026-12-16-action-choice-and-pinned-board.md)已单列直接回调和六组取帧。本次新版第 2 步中英三档均显示 27 → 32 → 35，尚未核实旧差异的触发条件，不据此销单。

- **情报范围待核**。[文字入口](https://github.com/oZlUche/packsoudc/blob/00ae9b70bfe3a721dc8de8ddd3daa8742260da3a/ui/game/map_screen.gd#L1123-L1132)按节点浮窗开关可只给路费等提示，[展开入口](https://github.com/oZlUche/packsoudc/blob/00ae9b70bfe3a721dc8de8ddd3daa8742260da3a/ui/game/p07_enemy_wealth_pin.gd#L21-L37)看候选与钉住状态，[构造盘](https://github.com/oZlUche/packsoudc/blob/00ae9b70bfe3a721dc8de8ddd3daa8742260da3a/core/run/p07/p07_enemy_wealth.gd#L115-L121)用财富状态筛选，未见独立的装备披露判断。对照节点浮窗关闭但行动提示可钉住、只公开敌名、装备完整公开、钉住后失去情报四种情况。只能展示已经公开的内容，不能由标题或侧栏补出未公开装备。静读风险，尚未在真实路线证实。
- **布局样本**。英文三档 1600×900 输出第 4 张，棋盘底边逼近画面边缘，浮窗下边框不可见，中文三档同一步保留下缘。未确认有道具被遮。结合工具请求 1600×1000 与实际输出差异，核实际视口、缩放、遮目标后的侧栏及侧栏退出。不得用逻辑坐标直接减物理像素判裁切。与本单一并复测。

### 12 月 16 日 · 外框版样本

[#1640](https://github.com/oZlUche/packsoudc/pull/1640) `098dcef60` 的[六组图形记录](../../../reports/testing/2026-12-16-p07-encounter-ledger-board.md)中，第 4 帧中文大号内嵌，其余五组进侧栏。中文大号钉住矩形 y=599.3334、高 397，逻辑视口高 1000。第 5 帧移至顶部后六组内嵌，第 6 帧超宽盘六组走侧栏。第 2 步均见 27 → 32 → 35。沿本单核情报与真实可达布局，不把本次构造样例当作关闭依据。
