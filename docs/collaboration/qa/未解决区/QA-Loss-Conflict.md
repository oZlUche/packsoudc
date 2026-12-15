# QA-Loss-Conflict · 遗失归属冲突时的原件保护

**待核实，限 P06-3 异常结算。** [#1407](https://github.com/oZlUche/packsoudc/pull/1407) 代码 `e123155b540fbb88ece88fd3ad11204479d48919`。[开发简报](https://github.com/oZlUche/packsoudc/blob/056619bb9/docs/collaboration/推进/2026-12-15-claude-1-P06-3-lost-pack.md) 描述冲突后仍作损失。[attach](https://github.com/oZlUche/packsoudc/blob/e123155b5/core/run/p06/lost_pack.gd#L49-L85) 遇冲突只改为 invalid，[结算调用处](https://github.com/oZlUche/packsoudc/blob/e123155b5/core/run/game_flow.gd#L2227-L2239) 随后仍调用 absorb。与[原任务](../../推进/发布/P06-3.md)要求保留原件有差异。主线依据代码及简报交接，未在正常对局复现丢件。

请排查 Codex 构造同键重复、与受保护清单重叠、合法无候选三个对照。沿实际结算及存读核对唯一归属、原件和结算标记，区分可达路径与异常注入。若冲突仍被永久结算，请修复线程保留可恢复原状态，不能判普通损失、重复入账、发副本或补偿。恢复后同一笔只提交一次。正常 none 与 pending 不受影响。返修及复测在本单记录 PR、代码 SHA 和结果。
