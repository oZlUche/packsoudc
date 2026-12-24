# P07 敌盘、战前选择与共享次数 · 主线定向

2026-12-16 · [交接决定](../../collaboration/推进/acceptance.md#action-a2) · [任务](../../collaboration/推进/tasks.md)

**可交下游的范围**为战后实收的同步记账、钉住敌盘的布局、战前选择的隔离流程、共享次数及升级快照。暂不将这些候选视为正式地图、交易和战斗已接通。局部问题已交检验线。P05-7 另按 B9 暂缓放行。

## 亲测版本与复跑

按各提交独立导出项目、资源、数据、界面、核心、工具与测试。隔离 HOME 和 XDG，Godot 4.7.1.stable.official.a13da4feb，五次 `--headless --editor --import` 均退出 0。图形进程用 Xvfb 1920×1200、OpenGL 3 兼容渲染、Mesa llvmpipe、Dummy 音频。下表按版本列出，A2 可能包含 A1 的检查，不叠加算覆盖。

| 候选与开发记录 | 核验代码 | 测试过滤条件与通过断言 | 退出码 |
|---|---|---|---|
| [L1-14 A2](https://github.com/oZlUche/packsoudc/blob/77c255f0d0eeaf833e0f1560827997256c9f7ea9/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-14-board.md) | [098dcef60](https://github.com/oZlUche/packsoudc/commit/098dcef60033f84eff625ac5bf905b46ee7b6be4) | 图形 /test_p07_enemy_wealth，2 套 142 项 | 0 |
| [L1-15 A1](https://github.com/oZlUche/packsoudc/pull/1648) | [1f0f8e8aa](https://github.com/oZlUche/packsoudc/commit/1f0f8e8aa8652f3b4f0a6792883fdf84945894ce) | 图形 /test_p07_battle_receipt，2 套 47 项 | 0 |
| [L2-13 A2](https://github.com/oZlUche/packsoudc/blob/164e27536b80ff113dccee49c266b95c2e668641/docs/collaboration/推进/工作中/claude-2/P07-L2-13.md) | [cc1de5f5b](https://github.com/oZlUche/packsoudc/commit/cc1de5f5b02830a2a050c36e017c3c1238c81c42) | 无头 /run/test_p07_action_choice，2 套 187 项。图形 /ui/test_p07_action_choice，1 套 2160 项 | 各 0 |
| [L2-14 A1](https://github.com/oZlUche/packsoudc/blob/bc0caef1edc1b33292aeb3d52b66a06ef974e1f8/docs/collaboration/推进/工作中/claude-2/P07-L2-14.md) | [c5d618bd2](https://github.com/oZlUche/packsoudc/commit/c5d618bd23bb28e5233a3d259f4e4707ce38c00b) | 无头 /run/test_p07_action_ledger，1 套 64 项 | 0 |
| [L2-14 A2](https://github.com/oZlUche/packsoudc/pull/1647) | [086f5c2b3](https://github.com/oZlUche/packsoudc/commit/086f5c2b3c728a24647d967ec06187b26e1cd9a4) | 无头 /run/test_p07_action_ledger，2 套 109 项。图形 /ui/test_p07_action_ledger，1 套 1596 项 | 各 0 |

测试用 `--script res://tests/run_tests.gd -- <过滤条件>`，选中套件均报跳过 0。工具用 `--script res://tools/p07/<文件>.gd -- <参数>`。各图形输出单独目录，字号用 PACKSDC_TEXT_SIZE。日志与 PNG 留在本次环境 `/workspace/scratch/p07-1649-handoff/<短 SHA>/`，无共享挂载，未将临时图片入库。下列数值和步骤可独立复核。

### 敌盘

相对 00ae9b70b 核对了框内可用宽高、钉住后溢出判断、工具和窗口断言。运行 `p07_enemy_wealth_shot`，参数为输出目录和 zh 或 en，各 small、medium、large。六次均退出 0，共 42 张 1600×900。真实出发种子 38、起点 7、节点 26。加成、盘面尺寸、顶部位置与隐藏条件用构造值。

- 六组第二次 TIP 26 都见 27 → 32 → 35。第 4 帧仅中文大号内嵌，其余五组转侧栏。第 5 帧向上移后全内嵌，第 6 帧超宽盘全进侧栏。抽看中英大号第 4～6 帧，英文第 4 帧的文字与盘已分开。按实际空间判定，不能由字号推断一定走哪条路线。
- 图形测试结束时 53260 个 ObjectDB 实例、5551 个资源仍在，六组取帧分别有 11288～11396 个实例、各 5558 个资源，伴随 RID 等退出日志。与[上版退出记录](../../collaboration/qa/未解决区/QA-Earth-Preview.md)同范围，未证明持续增长。未覆盖所有缩放、真实节点重选或多面板遮挡。沿用[情报与刷新](../../collaboration/qa/未解决区/QA-Enemy-Wealth-Refresh.md#pin-a2)及[预览编号](../../collaboration/qa/未解决区/QA-Enemy-Preview-UID.md)原单。

### 战后金币

对照 3c2bc9731，支付点仍只调一次 Wallet.earn。rewarded 仍给钱包加成前的值，另取实际返回值记账。A1 代码已到，本次按代码 SHA 提前核验。

- [定额样例](https://github.com/oZlUche/packsoudc/blob/1f0f8e8aa/tests/run/test_p07_battle_receipt.gd)用受控生命、基础奖励与加成驱动战斗。基础 30、军功后 36、实际到账 40，余额 88 → 128，地图日志读取 40。再花 10 后余额 118，本战仍为 +40。另一场构造额外任务奖励 25，余额 153，本战后余额仍记 128。另验零额、立即关闭、同点两战、重复回调和读回。
- [正式出发对照](https://github.com/oZlUche/packsoudc/blob/1f0f8e8aa/tests/ui/test_p07_battle_receipt_flow.gd)种子 38，钱包设为 88，生命提高保证获胜，直接调用最近普通战点战斗。开关两侧节点、基础和实收增量相同，开时一场一笔，过战果和搜刮不再发钱，关时无账本键。未走自然寻路，未验 A2 最终排版或跨场乱序。见 [QA-Battle-Receipt](../../collaboration/qa/未解决区/QA-Battle-Receipt.md)。
- SCRIPT ERROR 0，退出有 59524 个 ObjectDB 实例、6207 个资源及三条 RenderingServer 空值日志，见[原退出单](../../collaboration/qa/未解决区/QA-Earth-Preview.md#receipt-a1)。

### 战前选择

相对 9971cfb75 核对选物、整理回页、不能开战及失手去向。运行 `p07_action_choice --a2` 导表退出 0，去引擎头后与[分支表](https://github.com/oZlUche/packsoudc/blob/164e27536b80ff113dccee49c266b95c2e668641/docs/collaboration/推进/工作中/claude-2/P07-L2-13-evidence/a2-table.md)一致。再用 `--replay --shot=<目录> --lang=zh` 和 en，均为大号。各 35 步、34 帧、0 差异、退出 0。抽看选物、整理回页、过期确认、失手与查空。

种子 20261216。观察 2，倒计时 9 → 7，余量仍 3/3。前两手取样 25 与 2，阈值 100% 与 70%，均拿到。整理后余量 1/3。丢 c 后趁乱脱身预计 60% → 70%，下一手偷取仍 40%。脱身取样 22，免费留点。另一路失手只剩迎战选择。地图与敌人用演练输入，未验证实局随机池或[键盘焦点](../../collaboration/qa/未解决区/QA-Action-Feint.md)。

### 共享次数与升级

`p07_action_ledger` 在 A1 用 `--table`，A2 用 `--a2`，均退出 0。前者去引擎头后与[开发表](https://github.com/oZlUche/packsoudc/blob/bc0caef1edc1b33292aeb3d52b66a06ef974e1f8/docs/collaboration/推进/工作中/claude-2/P07-L2-14-evidence/a1-table.md)一致。A2 新增选牌、升级身份、读回与操作窗。中英文大号分别运行同上回放参数，各 46 步、45 帧、0 差异、退出 0。抽看第 17、21、29 帧的候选、次数和写失败提示。

- A1 偷袭、下一敌偷取、溜走依次 3 → 2 → 1 → 0。重交首次确认不再扣，休息回 1。讨价未成交保持 3/3，成交样例到 2/3。
- A2 未付时首升只有六张角色牌。实付后从 1/3 连选三次留一手到 2/4、3/5、4/6。第一次选择重发仍 2/4。休息到 5/6，重复回调和取消不再加。第二手模拟写失败仍 5/6，重试到 4/6。旧档余 1 恢复为 1/3，新趟 3/3。三份踩点第二手预览无洞察 85%、有洞察 95%。
- 以上是固定结果与隔离存读，未调用正式支付或战斗。查空与写失败叠加、同号改动作或换牌仅静读发现风险，见 [QA-Action-Ledger](../../collaboration/qa/未解决区/QA-Action-Ledger.md)。[临时牌名](../../collaboration/qa/未解决区/QA-Faithless-Choice.md)另记。两个二线回放均报物品编号、全局随机流和受检用户文件未改。中小字号未另跑二线逐帧回放。

## 引用检验线 · P05-7

核对 [#1601](https://github.com/oZlUche/packsoudc/pull/1601) 从 a6bc6caf0 到 97235f879 只有文档及证据变化。[独立回归](2026-12-16-qa-p05-final.md)定向 4829、相邻 8237、全量 469 套 64875 项均退出 0。[B9 专项](2026-12-16-qa-b9-replay.md) 44 项中 1 项失败，退出 1。旧尘制确认在重启后可再次成交。实测来自检验线，主线核对报价与提交差异，未重复运行全量。按[裁定](../../collaboration/推进/acceptance.md#craft-b9)交原整合线程。真人体验和实机均未测，留待统一安排。
