# QA-Star-Reroll · 改点后的旧敌人字段

2026-12-16 · P07-L2-07 [#1576](https://github.com/oZlUche/packsoudc/pull/1576) · [Claude 原记录](https://github.com/oZlUche/packsoudc/blob/46bbeb135af77b7414095ad92435ebd46faba5e6/docs/collaboration/推进/工作中/claude-2/P07-L2-07.md) · [主线定向记录](../../../reports/testing/2026-12-16-rush-star-core.md)

Claude 已转述风险，沿此条登记，不开第二个修复。主线对 `46bbeb135` 做了[静态比对](https://github.com/oZlUche/packsoudc/blob/46bbeb135af77b7414095ad92435ebd46faba5e6/core/run/node_events.gd#L267-L285)。共用 retype 清除的字段不包含 spoils、build、wild，重建敌人时只覆盖新结果实际提供的字段。[改星演练](https://github.com/oZlUche/packsoudc/blob/46bbeb135af77b7414095ad92435ebd46faba5e6/core/run/faith/p07_star_reroll_practice.gd)先在副本清旧键。演练可继续，不能据演练推断正式改点安全。

请检验线核大地神坛等实际可达入口，带旧战利品的战斗点变非战斗，再改为不提供战利品的新敌人，观察内容、保存读回与实际掉落。分清正式可达、仅构造可达和旧字段未被消费。期望不继承前一名敌人的掉落或构筑，也不误清合法保留物资。尚未由主线复现正式掉落，不判定已发生额外收益。

另在 `ecff6e359` 的牌组测试带 `--debug` 运行时，[演练脚本](https://github.com/oZlUche/packsoudc/blob/ecff6e359f40427497bb69f7953c1273cd1509bb/core/run/faith/p07_star_reroll_practice.gd#L539-L548)第 539、548 行分别提示 markers 与类方法、exp 与内置函数同名。核最终候选是否仍有警告，已消除则只记结果。两项不挡独立演练。
