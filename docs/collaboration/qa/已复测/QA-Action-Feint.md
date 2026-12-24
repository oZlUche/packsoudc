# QA-Action-Feint · 持 01S4 时战前行动范围

2026-12-16 · [队列](../未解决区/README.md) · [第 3、8 问裁定](../../推进/acceptance.md#action-a1) · [定向报告](../../../reports/testing/2026-12-16-action-choice-and-pinned-board.md)

- **来源**　[P07-L2-13 #1642](https://github.com/oZlUche/packsoudc/pull/1642)，`collab/p07-l2-13-action-choice-r1`，代码 `9971cfb75`，记录 [`4b3392dfd`](https://github.com/oZlUche/packsoudc/blob/4b3392dfdfd78ad6f35a704130c41f0fe223268e/docs/collaboration/推进/工作中/claude-2/P07-L2-13.md)。独立演练的按钮资格与覆盖缺口，未判正式游戏已受影响。
- **证据**　[动作表](https://github.com/oZlUche/packsoudc/blob/9971cfb758f860a24b12be415a5f003bce986364/core/run/faith/p07_action_choice.gd#L243-L253)只按角色与持牌添加假退迎战。搜索、伏击和猎手的原流程排除条件只用于偷取。[开关对照](https://github.com/oZlUche/packsoudc/blob/9971cfb758f860a24b12be415a5f003bce986364/tests/run/test_p07_action_choice.gd#L85-L91)没有带牌，[持牌遍历](https://github.com/oZlUche/packsoudc/blob/9971cfb758f860a24b12be415a5f003bce986364/tests/run/test_p07_action_choice.gd#L260-L275)检查副作用，没有核按钮。100 项通过仍未覆盖此组合。此处静读，检验线核实实际输出与可达性。
- **预期**　给安德烈乌斯带 01S4，初到、可开战。分别对照开关两侧、未持牌、只持本牌、同时持 01S5。搜索遭遇、伏击、猎手不得多出假退或第二次离开机会。普通与精英固定战点允许，核心与强制剧情按主线第 3 问。原偷袭资格要独立保留。再核偷取失手可选、概率脱身失败直接开战无二选、零次、选物中和整理中。数量、焦点、快捷键与实际可提交动作一致。
- **交接**　排查 Codex 先对照 A2 后续提交，从候选另派修复和补测，已覆盖则只补证据。不抢开发分支，不改旧演练，不带入 P05。附前后同输入表、SHA、Godot 4.7.1 命令、退出码及未接场景，复测归本单。字形「佯」沿用 [QA-Faithless-Choice](../未解决区/QA-Faithless-Choice.md)。

## 12 月 16 日 · 独立定向

[#1642](https://github.com/oZlUche/packsoudc/pull/1642) 9971cfb75，42 组初到组合，另测 6 个零次阶段。搜索、被伏击、猎手持 01S4（含叠持 01S5）多列可用 feint，共 6 例，退出 1。限 A1 演练表，局部处理。建议 A2 按正常备战入口过滤，保留原偷袭。强制开战绕过选择页，核偷取失手例外。待 A2 交代码后对照，修复分支、PR 与复测待回填。[输入、命令及范围](../../../reports/testing/2026-12-16-qa-4b-feint.md)。

## 12 月 16 日 · A2 范围通过，键盘可达性保留

[#1642](https://github.com/oZlUche/packsoudc/pull/1642) 代码 cc1de5f5b，头 164e27536。[原脚本](../../../reports/testing/2026-12-16-qa-4b-feint.md)同输入复测，搜索、被伏击、猎手多列从 6 降到 0，story 不列，普通、精英及正常备战核心保留。ST_FORCED 在本演练表示偷取失手，可选迎战和佯退；概率脱身失败直接开战。Godot 4.7.1 隔离导入、探针、`godot --headless -s res://tests/run_tests.gd -- test_p07_action_choice` 均退出 0，3 套件 2347 项，跳过和未覆盖 0。[输出](../../../reports/testing/evidence/2026-12-16-qa-p05-final/a2.txt)。

P3 · 在 test_p07_action_choice_ui.gd 副本进入 caught 后读取 w.act_keys[R.A_FEINT] 的 focus_mode、shortcut、disabled。中英均可按、焦点模式 0、快捷键空，额外记录版 2160 项退出 0，原断言不检查键盘可达。按钮发出 pressed 不能证明 Tab 可达。建议按同类石签局部开放焦点和重建恢复，核移动不提交。此分项修复 PR、SHA、实测键盘与合流待补。正式地图和实机未验，原动作资格无需重修。


## 12 月 16 日 · 键盘焦点独立复测通过

[#1690](https://github.com/oZlUche/packsoudc/pull/1690) d48243261，头 c4a03dd71，目标 collab/p07-l2-13-action-choice-r1。33 项焦点、2347 项原选择断言均通过。另以引擎键盘事件核中英三档，失手后从开战按一次 Tab 到假退，回车只选中并打开确认栏，重建后保留焦点。移动及选中均未提交。各命令退出 0。合并交主线，正式地图和实机不在本次演练内。[独立报告及证据](../../../reports/testing/2026-12-16-qa-probe-receipt.md)

主 Codex 依据[独立复测](../../../reports/testing/2026-12-16-qa-probe-receipt.md)核对 [#1690](https://github.com/oZlUche/packsoudc/pull/1690)，代码至头 `c4a03dd71` 仅追加资料。已按该头合回 `collab/p07-l2-13-action-choice-r1`，合并提交 [a3a5a5d12](https://github.com/oZlUche/packsoudc/commit/a3a5a5d12e63bf732d2d9b261a375f793dbf578b)，GitHub 已确认 merged，[相对被测头的文件差异](https://github.com/oZlUche/packsoudc/compare/c4a03dd71c48b2e82f0b21e453c1818f79902f74...a3a5a5d12e63bf732d2d9b261a375f793dbf578b) 为零。限演练窗。未合入 main。
