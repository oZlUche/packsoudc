# QA-Loss-Conflict · 遗失归属冲突时的原件保护

**本轮 异常结算底账复测通过，限修复分支** [#1428](https://github.com/oZlUche/packsoudc/pull/1428#issuecomment-7739058912) 34f27f676 · [复测报告](../../../reports/testing/2026-12-15-qa-recovery-fix.md)。下文为原始交接。

**已复现，待 Claude 修复线程认领，限 P06-3 和 P06-4 异常结算。** [#1407](https://github.com/oZlUche/packsoudc/pull/1407) 代码 `e123155b540fbb88ece88fd3ad11204479d48919`。[开发简报](https://github.com/oZlUche/packsoudc/blob/056619bb9/docs/collaboration/推进/2026-12-15-claude-1-P06-3-lost-pack.md) 描述冲突后仍作损失。[attach](https://github.com/oZlUche/packsoudc/blob/e123155b5/core/run/p06/lost_pack.gd#L49-L85) 遇冲突只改为 invalid，[结算调用处](https://github.com/oZlUche/packsoudc/blob/e123155b5/core/run/game_flow.gd#L2227-L2239) 随后仍调用 absorb。与[原任务](../../推进/发布/P06-3.md)要求保留原件有差异。主线依据代码及简报交接，未在正常对局复现丢件。

请排查 Codex 构造同键重复、与受保护清单重叠、合法无候选三个对照。沿实际结算及存读核对唯一归属、原件和结算标记，区分可达路径与异常注入。若冲突仍被永久结算，请修复线程保留可恢复原状态，不能判普通损失、重复入账、发副本或补偿。恢复后同一笔只提交一次。正常 none 与 pending 不受影响。返修及复测在本单记录 PR、代码 SHA 和结果。

## 2026-12-15 · 两个候选均确认

[交接 #1407](https://github.com/oZlUche/packsoudc/pull/1407#issuecomment-7736630496) · [完整步骤和读盘证据](../../../reports/testing/2026-12-15-qa-loss-check.md)。e123155b5 和 4fcc59b56，种子 1，预置地上胸甲与棋盘短剑同编号 3。保存重读后战败，invalid 仍永久结算。先封存短剑时返回 none，短剑入账，胸甲无去向。未证实正常生成重复编号，维持仅暂停异常结算。

[RunResult.settle](https://github.com/oZlUche/packsoudc/blob/e123155b5/core/run/run_result.gd#L175-L212) 按 UID 写入去向，保护判定可能令两个实物共用一个去向，未进入选择器就漏掉冲突。请在写入去向前确认唯一归属，且在 [P06-4 提交处](https://github.com/oZlUche/packsoudc/blob/4fcc59b56/core/run/game_flow.gd#L2255-L2256) 核对失败返回。验收要求两组均保留可恢复实物和局内档，不增加 runs 或 settled_runs，不发副本。消除冲突后仅提交一次，保留无候选、已有行囊、正常选中和保护对照。修复 PR、SHA、复测待填。
