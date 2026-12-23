# QA-Skill-Yield · 技巧让手演练选中项不易读

2026-12-16 · [#1569](https://github.com/oZlUche/packsoudc/pull/1569) · [`a5af1619e`](https://github.com/oZlUche/packsoudc/commit/a5af1619ebb3f5571a64abf745a109597ed38e97) · [主线图形重放与命令](../../../reports/testing/2026-12-16-skill-yield-core.md#window)

**范围**　已见于中英大号。当前选中的组别、样本、摆放、让手方向和牌使用深底深字，难以看清当前配置。非选中项的末尾裁字另见 [#1572](https://github.com/oZlUche/packsoudc/pull/1572)，请勿重复修共用控件。接枝的局部处理见 [#1574](https://github.com/oZlUche/packsoudc/pull/1574)，未在此候选验证。

1. 按报告运行 [重放](https://github.com/oZlUche/packsoudc/blob/a5af1619ebb3f5571a64abf745a109597ed38e97/tools/p07/p07_skill_yield.gd)。第 02 帧看左栏「耐力 5」及当前让手方向。第 14、18、19 帧看边界样本、稳手与残心。中英文均可对照相邻未选中项。
2. 修复线核[按键建立处](https://github.com/oZlUche/packsoudc/blob/a5af1619ebb3f5571a64abf745a109597ed38e97/ui/game/p07_skill_yield_window.gd#L620)，让选中文字清楚，当前选择、键盘焦点与不可用状态可区分。不改费用、断连、顺序或发现规则。
3. 检验线按实际组合 SHA 核中英三档、多次切换与滚动，核结果随换项清空。重放步骤通过不代表颜色可读。退出另按 [QA-Earth-Preview](QA-Earth-Preview.md) 方法对照，详见报告，未证实运行期持续增长。不挡继续开发。
