# LIVE-BPGAP-71 · 试摆缺件追踪接成正式功能

[卡片](../../../collaboration/推进/发布/2026-12-23-内容首批.md#live-bpgap-71) · 来源 [#2794](https://github.com/oZlUche/packsoudc/pull/2794) `49399800c`（独验见 [qa-2977](../2026-12-23-qa-2977.md)）

- 改动：`ui/game/layout_trial_window.gd` 去掉 `--bp-gap-71` 候选参数，试摆窗（非演示）一律建缺件追踪控件。其余代码与 #2794 相同。
- 自动测试：[tests.txt](tests.txt)；新套件 `tests/ui/test_live_bpgap_71.gd` 33 项，从 `BagWindow._open_trial`（出征背包「试摆」按钮的处理函数）打开，不带任何启动参数。
- 真实窗口走查：[walk.gd](walk.gd) 为 #2794 capture.gd 去掉参数后的副本，xvfb 1920×1080，`--rendering-method gl_compatibility --audio-driver Dummy`，种子 5。复制到项目根目录后 `godot -s res://walk.gd` 运行（本目录有 .gdignore）。输出 [walk-output.txt](walk-output.txt)，`verified true`，退出 0。
- 截图：缺件 [missing](missing.jpg) → 找到同款可补 [ready](ready.jpg) → 亲手摆上待确认 [before](before.jpg) → 确认后重开全部就位 [after](after.jpg)。
- 未测：完整鼠标拖拽（走查用窗口的拾取/落点函数）、自然掉落拿到同款、带着补好的布局实际撤离。
