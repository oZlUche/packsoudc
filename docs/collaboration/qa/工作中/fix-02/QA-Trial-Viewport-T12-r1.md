# QA-Trial-Viewport · T12 无头输入工具 · r1 · fix-02 认领

- 原单：[QA-Trial-Viewport#dispatch-t12](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Trial-Viewport.md#dispatch-t12)，派单 [README#dispatch-1756](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/README.md#dispatch-1756)（main e62d7f96f 起，核对时 main 61b776f17）
- 分项：T12 无头输入工具，P2，r1
- 线程：fix-02（修复验收返修(二)）· 会话 2e93f5bb · 认领 2026-12-17T08:58Z
- 基线：#1734 fd131cfd2a78786ec8c4c0ad12acc9f3893d16c8 → 唯一分支 fix/QA-Trial-Viewport-T12-r1 → 草稿 PR 目标 collab/p07-t12-honor-trial-r1
- 写入范围：tests/ui/test_p07_trial_honor.gd、tools/p07/p07_trial_honor.gd、本目录记录与专属证据
- 下次交接点：送键前子窗尺寸有效、变换可逆，原 19 条与 8 条 det == 0 归零，保留原断言与按键路径

## r1 交件（2026-12-17）

- 代码 `8b668dd5a`，只改 `tests/ui/test_p07_trial_honor.gd`、`tools/p07/p07_trial_honor.gd`
- 原因：Godot 4.7.1 `--headless` 下 `popup_centered` 不给子窗请求尺寸，停在 1×1（引擎空白 Window 同样 1×1，非游戏布局）。挑战窗 `content_scale_size` 1180×740，1×1 时最终变换行列式为 0，`push_input` 求逆即报 `det == 0`。图形下尺寸正常
- 修法：开窗后若尺寸退化，按 `open()` 同一公式补回尺寸并居中（图形下已有实际尺寸，不动）；新增断言「送键前窗口有实际尺寸、变换可逆」（测试中英各 1 项，回放 1 项）。原断言与按键路径不变，不过滤报错
- 修前（fd131cfd2）：套件 1163 项 exit 0，`det == 0` 21 条；回放 25 步 exit 0，8 条
- 修后：套件 1165 项 exit 0，0 条；无头回放 中文 / 中文大号 / 英文 各 25 步 exit 0，0 条；图形（xvfb opengl3）中文大号、英文大号 1280×1000 各 25 步 exit 0，0 条，窗口 1180×740（补尺寸未触发）
- 负例：去掉补尺寸 → 套件 2 项失败 + 21 条报错，回放 1 处 BAD + 8 条
- warnings：本次 0 条（基线 bake.gd 3 条，#1364）
- 未做：真人实机键盘；不带 `--replay` 的交互模式会一直开窗等待关闭，无头不适用（原样）
- 证据：[docs/reports/testing/evidence/2026-12-17-fix02-trial-t12/](../../../../reports/testing/evidence/2026-12-17-fix02-trial-t12/)
- 下次交接点：检验线独立复测
