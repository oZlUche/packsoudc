# QA-Transfer-Preview · 英文大号预览下沿裁字

2026-12-16 · P3，fix-01 已接，待整合后独立复测。P05-6 / P05-7 [#1601](https://github.com/oZlUche/packsoudc/pull/1601) 代码 `a6bc6caf056e03c8efb569b9ec46e3e99c1ca69f`。不影响成交，未阻塞其他开发。[已验的同名来源身份](../已复测/QA-Transfer-Confirm.md)属于下一步最终确认，本单只跟进选完来源的预览。

- Godot 4.7.1，Xvfb、OpenGL3，输出 1600×1000。运行 `PACKSDC_TEXT_SIZE=large xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy -s res://tools/p05/transfer_shot.gd -- /tmp/shots en`，看第 3 张。鸢盾第 2 位选钢圆盾留白词条，等布局稳定，未滚动。
- 预期可看清 Review the cost 与 Cancel。实际视口底 894.59，按钮顶 852.86、高 74，约 32 像素在视口外。再等 8 帧仍裁字。设 scroll_vertical 到底实际为 32，文字可读，矩形仍超出约 0.26 像素。两个进程退出 0，截图脚本直接调用 review，不能代替玩家操作。[实测数据](../../../reports/testing/evidence/2026-12-16-qa-p05-final/results.txt)。
- 建议预览按键行预留底部余量，排版稳定后滚至可读位置，保留费用和来源信息。原交接时修复与复测尚待回填，复查中英文三档与取消、确认。未核实机及其他分辨率。

<a id="preview-choice"></a>
## 12 月 16 日 · 预览采用 A，随 B9 一次整合

[fix-01 提问](https://github.com/oZlUche/packsoudc/pull/1601#issuecomment-7782395553) · [#1650](https://github.com/oZlUche/packsoudc/pull/1650) · [简报与六档自测](https://github.com/oZlUche/packsoudc/blob/b933c55199d9cc4a7d6e782135d8d9c64f04ce9f/docs/collaboration/推进/2026-12-16-claude-QA-Transfer-Preview.md)

允许 `9f9d5dcab` 的局部滚动方案。内容放得下就从顶部开始。仅放不下时，优先完整露出来源、查看费用和取消，允许向上滚动看完整变化。保留大号字体、原条件与纸面高度。进预览时只定位一次，不能反复抢回滚动位置。查看费用不直接成交，最终确认仍须可核对来源、变化和费用。暂不动共用加工页。

英文大号滚动 44 像素、其他五档未滚动为修复线自测，主线未复测。按[原计划](https://github.com/oZlUche/packsoudc/pull/1601#issuecomment-7782395553)由 fix-01 先在原候选修 [B9](QA-Process-Coverage.md#b9-decision)，再取本项，统一交新候选 SHA。检验线核六档、向上看完整变化、焦点返回、取消与最终确认，记录实际版本与缺口。本项仍为局部显示问题。

## 12 月 16 日 · 50e48a7f6 裁字通过，取消返回焦点保留 P3

[#1601](https://github.com/oZlUche/packsoudc/pull/1601) 纳入 #1650 与 5df5a7d79。[独立图形记录](../../../reports/testing/2026-12-16-qa-b12-50e48.md)。六组初始预览两键完整，上滚后未被抢回。查看消耗后焦点在取消，取消不扣，重复进入并最终确认一次成交。原裁字无需重修。

从查看消耗进入最终确认，按取消返回，六组此时焦点为空。英文大号用 ui_accept 两次复现，下一次 ui_focus_next 跳到侧栏。建议在从确认返回预览时恢复查看消耗的焦点，避免提交和反复滚动。仅键盘便利性，待局部修订与复测。真人及实机未验。

<a id="focus-followup"></a>
## 12 月 16 日 · 焦点独立交付

[fix-01 的交接](https://github.com/oZlUche/packsoudc/pull/1601#issuecomment-7785660902) · [#1666](https://github.com/oZlUche/packsoudc/pull/1666) `e0eb4460c`。按[阶段决定](../../推进/acceptance.md#p05-ready)，保留 #1601 原候选，暂勿把 #1666 并入它。检验线可在修复分支按原步骤独立复测。取消或确认失败退回时聚焦查看消耗，不可用时聚焦取消。核 Tab 顺序、无额外滚动和扣付、再选来源时不抢焦点。自测不替代复测。

#1601 正式交付后由 fix-01 核对主干，只以实际尚缺的焦点改动与测试另交一次，记录新基线及差异，不重复引入候选。若基线变化，检验线核接入结果。

## 12 月 16 日 · #1666 e0eb4460c 分支独立通过

图形 266 项通过，双语大字号键盘取消回到查看消耗，Tab 到取消，滚动复原，来源、资金、粉尘不变。含失败返回、焦点回退及重选来源套件覆盖。遵循上方交接，未合入 #1601，保留本项待主干接入核差。

[独立复测步骤、退出码与证据](../../../reports/testing/2026-12-16-qa-slip-and-menu.md)
