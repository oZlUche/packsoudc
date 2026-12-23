# QA-Trial-Viewport · T16 无头输入工具 · r1 · fix-02 认领

- 原单：[QA-Trial-Viewport#t16-input](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Trial-Viewport.md#t16-input)（「T16 单独待修，限测试工具」，依据 reports/testing/2026-12-17-qa-star-loss.md；main 61b776f17 核对时无人认领、无在途分支）。经协调派给 fix-02，T12 已先交（#1766）
- 分项：T16 无头输入工具，r1
- 线程：fix-02（修复验收返修(二)）· 会话 19bd0cab · 认领 2026-12-17T09:19Z
- 基线：#1752 b406dd5459374d78ed75c1130d2cfb88a6ce9f72 → 唯一分支 fix/QA-Trial-Viewport-T16-r1 → 草稿 PR 目标 collab/p07-t16-star-trial-r1
- 写入范围：tests/ui/test_p07_trial_star.gd、tools/p07/p07_trial_star.gd、本目录记录与专属证据
- 下次交接点：送键前尺寸有效、变换可逆，测试 12 条与回放 6 条 det == 0 归零，保留 971 项断言与 21 步回放

## r1 交件（2026-12-17）

- 代码 `0cc8b5222`，只改 `tests/ui/test_p07_trial_star.gd`、`tools/p07/p07_trial_star.gd`
- 原因同 T12（#1766）：Godot 4.7.1 `--headless` 下 `popup_centered` 让子窗停在 1×1（引擎空白 Window 同样），挑战窗内容缩放 1180×740，变换行列式为 0，`push_input` 求逆报 `det == 0`。图形下尺寸正常
- 修法：每次开窗（测试 3 处、回放 `_open` 3 次）后若尺寸退化按 `open()` 同一公式补回；新增「送键前窗口有实际尺寸、变换可逆」断言（测试中英各 3 项，回放每次开窗 1 项）。原断言、按键路径不变，不过滤报错
- 修前（b406dd545）：套件 1119 项 exit 0，`det == 0` 12 条；回放 21 步 exit 0，6 条
- 修后：套件 1125 项 exit 0，0 条；无头回放 中文 / 英文 / 中文大号 各 21 步 exit 0，0 条；图形（xvfb opengl3）中文大号、英文大号 1280×1000 各 21 步 exit 0，0 条，窗口 1180×740（补尺寸未触发）
- 负例：去掉补尺寸 → 套件 6 项失败 + 12 条报错，回放 3 处 BAD + 6 条
- warnings：本次 0 条（基线 bake.gd 3 条，#1364）
- 未做：真人实机键盘
- 证据：[docs/reports/testing/evidence/2026-12-17-fix02-trial-t16/](../../../../reports/testing/evidence/2026-12-17-fix02-trial-t16/)
- 下次交接点：检验线独立复测
