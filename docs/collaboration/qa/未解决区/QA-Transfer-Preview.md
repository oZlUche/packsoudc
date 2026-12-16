# QA-Transfer-Preview · 英文大号预览下沿裁字

2026-12-16 · P3，待修复线领取。P05-6 / P05-7 [#1601](https://github.com/oZlUche/packsoudc/pull/1601) 代码 `a6bc6caf056e03c8efb569b9ec46e3e99c1ca69f`。不影响成交，未阻塞其他开发。[已验的同名来源身份](../已复测/QA-Transfer-Confirm.md)属于下一步最终确认，本单只跟进选完来源的预览。

- Godot 4.7.1，Xvfb、OpenGL3，输出 1600×1000。运行 `PACKSDC_TEXT_SIZE=large xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy -s res://tools/p05/transfer_shot.gd -- /tmp/shots en`，看第 3 张。鸢盾第 2 位选钢圆盾留白词条，等布局稳定，未滚动。
- 预期可看清 Review the cost 与 Cancel。实际视口底 894.59，按钮顶 852.86、高 74，约 32 像素在视口外。再等 8 帧仍裁字。设 scroll_vertical 到底实际为 32，文字可读，矩形仍超出约 0.26 像素。两个进程退出 0，截图脚本直接调用 review，不能代替玩家操作。[实测数据](../../../reports/testing/evidence/2026-12-16-qa-p05-final/results.txt)。
- 建议预览按键行预留底部余量，排版稳定后滚至可读位置，保留费用和来源信息。修复分支、PR、SHA 及独立复测待填，复查中英文三档与取消、确认。未核实机及其他分辨率。
