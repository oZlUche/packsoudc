# QA-Action-Menu · 大字号战前行动未收纳

12 月 16 日 · [队列](../未解决区/README.md) · [主线记录](../../../reports/testing/2026-12-16-p05-release-p07-choice-and-odds.md) · [#1655](https://github.com/oZlUche/packsoudc/pull/1655) P07-L1-16 A2 `8cb0dd292a5362316c4de722683a615e32a7e7f1`。待检验线区分测试视口与实际布局。仅影响窄版收纳，不阻塞 L1-17。

1. Godot 4.7.1，Linux Xvfb 1920×1200，OpenGL3。用主线报告的图形参数跑 `res://tests/run_tests.gd -- /test_p07_encounter_actions`。实测 184 项中 1 项失败，退出 1。大字号取到的菜单为空，后续菜单内断言因条件未执行。
2. 设 `PACKSDC_TEXT_SIZE=large`，同参数跑 `res://tools/p07/p07_encounter_actions_shot.gd -- <输出目录> zh`，再换 en。种子 38，1600×1000 的第 1、3 帧均见独立次数、逃跑和偷袭，未见「行动 3/3」收纳。两次取帧退出 0，取帧本身无菜单断言。
3. [frame_narrow](https://github.com/oZlUche/packsoudc/blob/8cb0dd292a5362316c4de722683a615e32a7e7f1/tests/ui/test_p07_encounter_actions_flow.gd#L169-L200)改倍率 1.25、1.125。[布局判断](https://github.com/oZlUche/packsoudc/blob/8cb0dd292a5362316c4de722683a615e32a7e7f1/ui/game/prebattle_screen.gd#L317-L319)用有效宽度除倍率与 1400 比较。请核取值时机、真实视口和最终倍率，区分窗口目标与实际渲染。预期窄时偷袭收进行动、逃跑常驻，宽时仍分列。保留正反例，分别核中英文。若属工具前提，修正夹具并保留实际窄屏覆盖。

退出清理日志另见 [QA-Earth-Preview](../未解决区/QA-Earth-Preview.md#escape-exit)。归因、修复及独立复测沿本单。

## 12 月 16 日 · #1655 780777877 测试前提不成立，待修夹具

建场时窗口重设为 1600×900，逻辑宽 1777，大字号下仍属宽版。建场后再设 1600×1000 或 1280×1000，中英文大字号均收纳偷袭、逃跑常驻，展开可见偷袭。中字号对照仍分列。请在建场后设尺寸，等待布局并断言实际有效宽度，结束恢复窗口。保留菜单内断言和宽版反例，同核取帧入口。原套件仍失败，工具修订待交。

[独立复测步骤、退出码与证据](../../../reports/testing/2026-12-16-qa-slip-and-menu.md)

## 12 月 16 日 · 分支复测通过

[#1675](https://github.com/oZlUche/packsoudc/pull/1675) 63747c44f，头 39b29fe2b。原过滤串 207 项通过，含双语宽窄对照与展开。大字号 narrow 双语取帧有效宽 1280，均退出 0。测试夹具问题归档，待合流。

[独立复测报告与证据](../../../reports/testing/2026-12-16-qa-theft-resume.md)
