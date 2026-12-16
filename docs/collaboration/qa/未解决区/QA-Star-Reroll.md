# QA-Star-Reroll · 改点后的旧敌人字段

2026-12-16 · P07-L2-07 [#1576](https://github.com/oZlUche/packsoudc/pull/1576) · [Claude 原记录](https://github.com/oZlUche/packsoudc/blob/46bbeb135af77b7414095ad92435ebd46faba5e6/docs/collaboration/推进/工作中/claude-2/P07-L2-07.md) · [主线定向记录](../../../reports/testing/2026-12-16-rush-star-core.md)

Claude 已转述风险，沿此条登记，不开第二个修复。主线对 `46bbeb135` 做了[静态比对](https://github.com/oZlUche/packsoudc/blob/46bbeb135af77b7414095ad92435ebd46faba5e6/core/run/node_events.gd#L267-L285)。共用 retype 清除的字段不包含 spoils、build、wild，重建敌人时只覆盖新结果实际提供的字段。[改星演练](https://github.com/oZlUche/packsoudc/blob/46bbeb135af77b7414095ad92435ebd46faba5e6/core/run/faith/p07_star_reroll_practice.gd)先在副本清旧键。演练可继续，不能据演练推断正式改点安全。

请检验线核大地神坛等实际可达入口，带旧战利品的战斗点变非战斗，再改为不提供战利品的新敌人，观察内容、保存读回与实际掉落。分清正式可达、仅构造可达和旧字段未被消费。期望不继承前一名敌人的掉落或构筑，也不误清合法保留物资。尚未由主线复现正式掉落，不判定已发生额外收益。

另在 `ecff6e359` 的牌组测试带 `--debug` 运行时，[演练脚本](https://github.com/oZlUche/packsoudc/blob/ecff6e359f40427497bb69f7953c1273cd1509bb/core/run/faith/p07_star_reroll_practice.gd#L539-L548)第 539、548 行分别提示 markers 与类方法、exp 与内置函数同名。核最终候选是否仍有警告，已消除则只记结果。两项不挡独立演练。

### 12 月 16 日 · 重放汇总漏记第 6 步格式错误

[#1576](https://github.com/oZlUche/packsoudc/pull/1576) `8518ac371` · [命令与实测](../../../reports/testing/2026-12-16-star-reroll-window.md)。中英小中大六组各在 battle_only 第 6 步报一次格式化错误，但汇总均为 24 步 0 不符、退出 0。[工具第 227 行](https://github.com/oZlUche/packsoudc/blob/8518ac37113e2e161dcdbde31ec199c59cf3e30b/tools/p07/p07_star_reroll.gd#L227-L228) 对无占位符的 no_target 文本传入了格式化参数。[演练窗](https://github.com/oZlUche/packsoudc/blob/8518ac37113e2e161dcdbde31ec199c59cf3e30b/ui/game/p07_star_reroll_window.gd) 显示时使用 skill_off 和原因，中文大号第 6 帧可见完整提示、无可选点、余 2 次。属于重放工具的检查缺口。

请沿本单核最新交件，已改则只复测。预期核对实际完整提示和可用目标，错文案、空文案或错误可选点应能让检查失败。保留原六组和负例，确认不再报格式错误，汇总与日志相符。共用改点已有 [#1582](https://github.com/oZlUche/packsoudc/pull/1582) 候选，独立跟进，不把此工具问题并作战利品问题。

### 12 月 16 日 · L2-07 演练键盘焦点

[#1576 最新记录](https://github.com/oZlUche/packsoudc/blob/3f210f26f3c927f1fff12b693f5890b17aeacc01/docs/collaboration/推进/工作中/claude-2/P07-L2-07.md) 对应 `8518ac371`，作者报告石签没有键盘焦点圈。主线未做键盘实测。请随演练窗核键盘移动时能否辨认当前目标，已选、悬停与焦点应能区分，切换焦点不得自行改选或扣次。只影响键盘可辨性，和重放报错分别验。
