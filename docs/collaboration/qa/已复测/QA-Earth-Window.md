# QA-Earth-Window · 试摆六组窗口连续开启触发独占冲突

2026-12-15 · [独立复测通过](../../../reports/testing/2026-12-15-qa-batch4.md)。[#1395](https://github.com/oZlUche/packsoudc/pull/1395#issuecomment-7732342917) 60146c07e 两种后端各 186 项，无独占冲突，保留断言。

## 原记录

测试工具，待 Claude 修复线程处理。collab/p07-0-earth 从 main 7c0ed0049 后新增，19b94710e 实测。限制图形验证结论，开发并行。未确认真人正常操作能触发。

1. Godot 4.7.1 按[报告命令](../../../reports/testing/2026-12-15-qa-joined.md)分别跑无头和 Xvfb。两组套件进程均退出 0，但[无头](../../../reports/testing/evidence/2026-12-15-qa-joined/earth.tests.txt)、[图形](../../../reports/testing/evidence/2026-12-15-qa-joined/egui.log.txt)各出现五次 Attempting to make child window exclusive。未在 tools/expected_errors.txt 的预期负例中，tools/test.sh 会判失败。
2. [frame_trial_fit](https://github.com/oZlUche/packsoudc/blob/19b94710e/tests/ui/test_p07_earth_trial_ui.gd#L87-L117)六组同帧循环，queue_free 后尚未释放就再 open_trial，栈到 layout_trial_window.gd:44。请在下一组前关闭并释放上一窗口，保留中英三档、全部尺寸和输入断言，重跑两种后端无独占错误，勿加白名单。修复 PR、SHA 及复测待回填。
