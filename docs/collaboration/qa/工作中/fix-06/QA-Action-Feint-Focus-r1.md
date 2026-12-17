# QA-Action-Feint · L2-13 行动键键盘可达 · r1 · fix-06

- 任务：[QA-Action-Feint](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Action-Feint.md)「A2 范围通过，键盘可达性保留」P3：演练窗行动键（含佯退）焦点模式 0、无快捷键，Tab 不可达。按同类石签局部开放焦点、重建后恢复，核移动焦点不提交。
- 线程：fix-06（修复线六）· 会话 011mv65c · 认领 2026-12-16T23:40Z
- 基线：#1642 `164e27536` → 唯一分支 `fix/QA-Action-Feint-Focus-r1` → PR 目标 `collab/p07-l2-13-action-choice-r1`
- 写入范围：`ui/game/p07_action_choice_window.gd` 行动键焦点与重建恢复、对应新测试与本单证据。不动动作资格、旧演练、P05 和玩家文字。
- 状态：已交待复测。认领 `f6a8bab19`，代码 `d48243261`，[简报](../../../推进/2026-12-16-claude-QA-Action-Feint-Focus.md)。
- 下一交接点：中英两档行动键可 Tab 到达、焦点可见，方向/Tab 移动不提交，回车/空格提交与点击一致；重建后焦点留在原键。
