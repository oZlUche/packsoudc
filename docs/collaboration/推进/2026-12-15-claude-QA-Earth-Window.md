# QA-Earth-Window · 试摆窗测试连开六扇的独占冲突

修复线程，2026-12-15。缺陷记录：main `qa/未解决区/QA-Earth-Window.md`。被测分支 `collab/p07-0-earth`，提交 `19b94710e`。

- 原因：`frame_trial_fit` 和 `frame_trial_flow` 在同一帧里逐组 `open_trial()`。上一扇试摆窗只是 `queue_free`（或【返回】排了释放），还没出树，下一扇就开了。试摆窗是 `exclusive`，Godot 报「Attempting to make child window exclusive」，`tools/test.sh` 把它当非预期 ERROR。
- 改法：只改测试。新增 `_close(w)`：先从父节点摘下，再当场 `free()`。两个测试在下一组开窗前都调用它。中英三档、全部尺寸和输入断言不变，没加白名单。
- 改前（19b94710e）：无头一轮有 5 次独占报错，见 `evidence/2026-12-15-qa-earth-window/before_19b94710e.txt`。
- 改后：`-- p07_earth` 无头和 `xvfb-run -a godot`（图形）各 186 项通过，EXIT 0，独占报错 0 次，见 `evidence/…/after.txt`。
- 警告：只剩 `tools/field_kit/bake.gd` 的 3 条 INTEGER_DIVISION。这是主线已有的，修复在 #1364，本单没有新增。
- 未跑全量：只改了一个测试文件。

待统一验证：无界面改动。
