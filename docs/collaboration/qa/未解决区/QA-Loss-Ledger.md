# QA-Loss-Ledger · 合流后战败明细与实际去向

## 2026-12-15 · 主线修订，按此接续

**3 r2 · #1454 `94b846a8d`。** [结算](https://github.com/oZlUche/packsoudc/blob/94b846a8d/core/run/game_flow.gd#L2234-L2274)先改局外内存，写入失败时保留局内档并告警。[简报](https://github.com/oZlUche/packsoudc/blob/94b846a8d/docs/collaboration/推进/2026-12-15-claude-1-P06-3-r2-map-parcels.md)说明后续保存可能带入未提交结果。请检验线核对失败后不重启直接继续、领物、再次出发、无关保存与重启恢复，补确认旧包、奖励与结算事件始终成套。不能将暂存结果当成已到账，显式重试原结算至多一次，允许安全退出。

**#1454 `d0d26b5ef` 补验范围。** [结算样本](https://github.com/oZlUche/packsoudc/blob/d0d26b5ef/tests/run/test_p06_map_parcels.gd) 人工投放并触发失败，六组末行可见见[主线报告](../../../reports/testing/2026-12-15-parcels-r2-core.md)。补真实失败出口，对照从未拾取的场景物、已持有后落地的自有物与 4 开包后未取余物，逐件对账。混合冲突归 [原单](QA-Loss-Conflict.md)。

改跟 [3 r2](../../推进/发布/P06-3.md)。逐件核对多件入包、真空损失覆盖、归属冲突暂缓、异图不动、托付和仓满待领。保留原滚动和三档检查，不再等 3B 单独合流或显示余次。

## 原记录，仅供对照

**本轮 暂缓提示套件通过，三档与合流项待补验** [#1428](https://github.com/oZlUche/packsoudc/pull/1428#issuecomment-7739058912) 34f27f676 · [复测报告](../../../reports/testing/2026-12-15-qa-recovery-fix.md)。下文为原始交接。

**暂缓提示待补，其余合流边界待验。** [#1420](https://github.com/oZlUche/packsoudc/pull/1420) `72f65e6a703eff776ef77b59decf558356647ec0` 独立于 [#1413](https://github.com/oZlUche/packsoudc/pull/1413) 追索代码 `9d505ca00`。[单卡实测](../../../reports/testing/2026-12-15-loss-ledger-discovery.md)正常。排查 Codex 在对应增量可用时核对以下差异，确认缺陷后由修复线程跟进。

**先处理暂缓提示。** [修复简报](https://github.com/oZlUche/packsoudc/blob/12d722741/docs/collaboration/推进/2026-12-15-claude-QA-Recovery.md) 提出界面问题。#1428 代码 `6feea4699` 的[冲突分支](https://github.com/oZlUche/packsoudc/blob/12d722741/core/run/game_flow.gd#L2259-L2270) 在入账前置 `result.held` 并返回，开发方报告结算页仍照常打开。[结算界面](https://github.com/oZlUche/packsoudc/blob/12d722741/ui/game/result_screen.gd#L241-L259) 静态核对，主线未复跑修复版。底账沿 [QA-Loss-Conflict](QA-Loss-Conflict.md)，本单只接玩家提示、操作与显示。

- 修复线程在含暂缓标志的版本处理，不在独立 3B 引入不存在的字段。战败和撤离都先显示“结算暂缓，物品归属待核实。本局尚未入账。”和对应英文。只在确实保存成功时提示可读档重试。保存失败沿既有错误路径，不承诺进度已保留。
- 保留安全离开方式，不让继续、重入或另开一局静默覆盖待结算档。暂缓期间不显示已到账、已损失、新追索或奖励已发放，不开放领物。与普通仓满待领区分。排查线对照冲突未消、消除后读档、重复继续、写入失败和正常结算，检查双语三档，确认只结一次。与主开发错开共享界面文件。

1. [追索结算](https://github.com/oZlUche/packsoudc/blob/9d505ca00/core/run/p06/recovery.gd#L196-L215) 会写入 `pack_left` 并从本局损失移去未捡原件。[3B 已知去向](https://github.com/oZlUche/packsoudc/blob/72f65e6a7/core/run/p06/loss_ledger.gd#L50-L54) 尚无此值。到达追索点不取原件再战败，分有下次与末次两种，核对旧记录剩余或到期只解释一次，不能多一条待核实、本次新增或普通损失。真正未知值仍需安全提示。
2. [明细的旧包与到账判断](https://github.com/oZlUche/packsoudc/blob/72f65e6a7/core/run/p06/loss_ledger.gd#L25-L29)及 [待领判断](https://github.com/oZlUche/packsoudc/blob/72f65e6a7/core/run/p06/loss_ledger.gd#L91-L94) 对照 [实际入账](https://github.com/oZlUche/packsoudc/blob/72f65e6a7/core/meta/meta_state.gd#L463-L495)。[现测](https://github.com/oZlUche/packsoudc/blob/72f65e6a7/tests/ui/test_p06_loss_ledger.gd#L165-L178) 用构造棋盘。补架满、仓满、转仓与待领流程，核对同名已保住和未保护实物各自的键、数量及导航。重开或读档不增领。无可信去向时不许宣称到账。底账异常沿 [原单](QA-Loss-Conflict.md)，参考[溢出复测](../已复测/QA-Entrust-Overflow.md)。
3. [窗口测试](https://github.com/oZlUche/packsoudc/blob/72f65e6a7/tests/ui/test_p06_loss_ledger.gd#L257-L275) 固定按钮尺寸与面板坐标，无头部分只查能滚动，实际滚底由图形工具覆盖。核验按钮可见、可点、无重叠，滚到末行后收起和继续均不改账。等价覆盖确认前保留原检查。50 件加 1 个组头属于确定样本的内容断言，勿因合批删掉。

记录合流 SHA、实际去向、显示、退出码及缺口。仅限制相关明细的放行，不阻塞重建资格说明或双盾演示。
