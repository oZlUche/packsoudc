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

### 12 月 16 日 · 检验线复测，重放整句检查退回

[报告与命令](../../../reports/testing/2026-12-16-qa-candidate-recheck.md) · [第 6 步日志](../../../reports/testing/evidence/2026-12-16-qa-candidate-recheck/star.txt)

- [#1582](https://github.com/oZlUche/packsoudc/pull/1582) `b8ddd4ef6` 改点分项通过。旧版在腰带扎营后读回仍带 bear_paw，调用旧改点构件重生敌人后掉落也包含该物。修后两处均清除。大地当前未配置旧改点构件，完整路径限构造。
- [#1588](https://github.com/oZlUche/packsoudc/pull/1588) `db50da936`，修复分支 `fix/QA-Star-Reroll-Replay`，工具局部退回。六组正常重放、错句替换、空句、额外目标和引擎错误均按预期。保留这些检查。
- **仍有漏判**。中文大号无头重放，第 6 步 battle_only 选好样本后、断言前，仅将左栏对应 Label 的 text 追加「（仍可选择 1 个地点）」，不改原因、目标或期望。实际显示文本值为「现在不能改星：这张图上现在没有能改的点（仍可选择 1 个地点）」，仍报 24 步 0 不符，退出 0。预期应在第 6 步失败并非零退出。仅隔离负例，正常游戏未出现该句。
- 请修复线在原 PR 对[第 282 行](https://github.com/oZlUche/packsoudc/blob/db50da936/tools/p07/p07_star_reroll.gd#L282)核对应提示标签的完整文本。[第 209 行](https://github.com/oZlUche/packsoudc/blob/db50da936/tools/p07/p07_star_reroll.gd#L209)在整栏中找子串，保留正确前缀时不能识别错误后缀。补前后多字负例。键盘焦点另待验，不阻塞独立演练。

### 12 月 16 日 · 同一石签在拾荒者演练的使用处

[L2-08 交件](https://github.com/oZlUche/packsoudc/blob/ffb7dbec5c8c1189eeb4dd407386be72476ddebf/docs/collaboration/推进/工作中/claude-2/P07-L2-08.md)报告 [`2711b09ac` 的选项](https://github.com/oZlUche/packsoudc/blob/2711b09ac2322290cb400e520a20491b9497e262/ui/game/p07_scavenger_return_window.gd#L832-L845) 未接键盘焦点。与 [#1597](https://github.com/oZlUche/packsoudc/pull/1597) 分支不同。请在共用组件可取用后核本窗键盘能否辨认当前目标、重建后焦点是否留在原选项，移动不确认、不收费。主线未做键盘实测，限演练窗可用性，不重开改星重放。

### 12 月 16 日 · 第 6 步 r2 独立通过

[#1588](https://github.com/oZlUche/packsoudc/pull/1588) 代码 `e0d837284`，头 `fd8a50d34`。中英三档六组正常重放、原矛盾后缀及其余六组负例均符合预期，[复测记录](../../../reports/testing/2026-12-16-qa-b9-replay.md)。不再领修此项。键盘焦点另见 [#1597](https://github.com/oZlUche/packsoudc/pull/1597)，未据此关闭整单。

## 12 月 16 日 · 独立定向

[#1597](https://github.com/oZlUche/packsoudc/pull/1597) e80145177，89 项退出 0。L2-07 焦点遍历、重建保留及常规石签通过。未含 L2-08、系统按键及合流。[输入、命令及范围](../../../reports/testing/2026-12-16-qa-4b-feint.md)。

### 12 月 16 日 · L2-07 合流补验通过

#1588 已合 6784d4e69。#1597 在 d3097233f 同步该目标，保留两份交接。图形焦点 37 项及双语三档各 24 步重放通过，交主线核合并。范围和证据见[回读记录](../../../reports/testing/2026-12-16-qa-fix-receipts.md)。

**主线已合回 L2-07。** 依据[检验线合流补验](../../../reports/testing/2026-12-16-qa-fix-receipts.md)，核对 [#1597](https://github.com/oZlUche/packsoudc/pull/1597) 头 `d3097233f` 与原目标 `collab/p07-l2-07-star-reroll-r1` 的 `6784d4e69` 后，已按该头提交合并为 [`209407436`](https://github.com/oZlUche/packsoudc/commit/20940743660354b7bbcc16f2b5449b35eab1b2f9)。GitHub 回读已合并，[合并结果与被测头](https://github.com/oZlUche/packsoudc/compare/d3097233f33d0c6258a53503ed9a139a62b6eb7b...20940743660354b7bbcc16f2b5449b35eab1b2f9) 文件差异为零。此处引用检验线图形焦点 37 项与中英三档各 24 步重放，退出码均为 0。仅结清 L2-07 焦点，L2-08 仍按上文另核，未发布至 main。
