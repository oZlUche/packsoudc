# QA-Trial-Picker-Fit · P07-T06 选单滚动检查

主线交检验线，测试工具问题。目标 [#1714](https://github.com/oZlUche/packsoudc/pull/1714) 的 `collab/p07-t06-trial-picker-r1`，被测 49894bff3d3f519a25738c17c25c1f06ecf05a95。[定向记录](../../../reports/testing/2026-12-17-p07-guard-skill-picker.md) · [日志摘录](../../../reports/testing/evidence/2026-12-17-p07-guard-skill-picker/results.txt)。

1. Godot 4.7.1 导入后运行 `godot --headless -s res://tests/run_tests.gd -- /test_p07_trial_picker`。退出 0，178 项断言通过，另有 12 次 `Must be an ancestor of the control`，均指向 [frame_picker_fit 第 253 行](https://github.com/oZlUche/packsoudc/blob/49894bff3d3f519a25738c17c25c1f06ecf05a95/tests/ui/test_p07_trial_picker.gd#L248-L256)。
2. 该检查遍历中英、三档字号和宽窄两种容器。循环对包含固定返回键的列表调用滚动定位。[返回键位于独立键栏](https://github.com/oZlUche/packsoudc/blob/49894bff3d3f519a25738c17c25c1f06ecf05a95/ui/game/p07_trial_picker_window.gd#L147-L161)。窗口外框能包住控件，仍不足以证明滚动区域没有裁切。另有 32 次 fit 第 423 行锚点尺寸警告，核对布局稳定后的实际尺寸。
3. 请检验线先看候选后续提交是否已处理。预期固定键直接检查可见与可操作，滚动内容定位后核对可视区域、长列表末行和按钮实点。保留全部 12 组，核对无上述越级调用错误，分别记录尺寸警告及真实遮挡与否。需改动按原候选走纯修复，回填 SHA、退出码和复测结论。

只挂起完整布局证明。中英文双盾往返重放均通过，尚无玩家操作失败证据。开发线可按序接续。
