# QA-Trial-Viewport · 受限空间和短按钮显示

[队列](README.md) · [三线交件的两项观察](https://github.com/oZlUche/packsoudc/blob/bfbe33c798b0b6cc5425f45e6ee2435a88132776/docs/collaboration/推进/工作中/claude-3/P07-T08.md) · [T08 #1723](https://github.com/oZlUche/packsoudc/pull/1723)，代码 32ad55e2c，交件头 bfbe33c79。

来源为开发观察。T08 已局部处理，其他窗口是否受影响未知。与 T06 选单的滚动定位及固定返回键分开，已有同源条目时并回原单。

1. 开发报告在 Xvfb 受限空间内，嵌入窗口内容变换为 0.72，实际画面右侧仍裁切，T08 改为缩放面板。请检验线选原固定尺寸演练窗（如 layout_trial_window.gd）与 T08 窄窗对照，核布局稳定后末列、关闭键可见及鼠标实际命中。区分虚拟显示环境与游戏布局。
2. 开发报告 StoneChip 在中文短字「探 1」仅画出「探」，本卡用最小宽度处理。核共享用例中数字是否完整、各档位可辨，记录语言、字体、字号、可用宽度与截图。仅在复现后派修，勿由此直接改共享样式。

[上轮独立记录](../../../reports/testing/2026-12-17-p07-honor-scout-guard.md) 的英文大字回放不覆盖中文短字或其他演练窗。仅涉及显示及输入可达性，不阻塞 T10。
