# QA-Trial-Viewport · T27 无头送键 · r1 · fix-02 认领

- 原单：QA-Trial-Viewport「12 月 17 日 · T21 界面独立通过，T27 两处待修」，依据 reports/testing/2026-12-17-qa-input-safe.md；main 核对时无人认领。经协调派给 fix-02，单独 PR
- 分项：T27 无头送键，r1
- 线程：fix-02（修复验收返修(二)）· 会话 d10415e8 · 认领 2026-12-17T11:57Z
- 基线：#1779 64db5635b25dfea5aac18ba68f75dd58f80cda88 → 唯一分支 fix/QA-Trial-Viewport-T27-r1 → 草稿 PR 目标 collab/p07-t27-casework-trial-r1
- 写入范围：tests/ui/test_p07_trial_casework.gd、tools/p07/p07_trial_casework.gd、本目录记录与专属证据
- 下次交接点：送键前尺寸有效、变换可逆，测试 8 条与工具 4 条 det == 0 归零，按键、焦点与原断言保留

## r1 交件（2026-12-17）

- 代码 `976c9992e`，只改 `tests/ui/test_p07_trial_casework.gd`、`tools/p07/p07_trial_casework.gd`
- 原因同 T12 / T16 / T21：`--headless` 下 `popup_centered` 让子窗停在 1×1，内容缩放 1180×740 的变换不可逆，`push_input` 报 `det == 0`。图形下尺寸正常
- 修法：开窗后若尺寸退化按 `open()` 同一公式补回；测试流程段每次开窗断言送键前变换可逆（中英 × 2 = 4 项），回放开窗加同样检查。按键、焦点和原断言不变，不过滤报错
- 修前（64db5635b）：套件 974 项 exit 0，det 8 条；回放 27 步 exit 0，det 4 条
- 修后：无头套件 978 项 exit 0，0 条；无头回放 中文 / 英文 / 中文大号 各 27 步 exit 0，0 条；图形（xvfb opengl3）套件 978 项、英文大号 1280×1000 回放 27 步，均 exit 0、0 条，窗 1180×740（补尺寸未触发）
- 负例：去掉补尺寸 → 套件 4 项失败 + 8 条，回放 2 处 BAD + 4 条
- warnings：本次 0 条（基线 bake.gd 3 条，#1364）
- 证据：[docs/reports/testing/evidence/2026-12-17-fix02-trial-t27/](../../../../reports/testing/evidence/2026-12-17-fix02-trial-t27/)
- 下次交接点：检验线独立复测

## 给 Codex 的建议：做成共用测试辅助，写进开发线测试规范

这是同一原因的第五次返修（T12 #1766、T16 #1769、T21 #1775 / #1786、本单 T27；MOD-02 test_p07_bag_plan.gd:58 疑同因）。每张演练卡都复制了同样的「开窗 → push_input」写法，新卡一出就带着无头 `det == 0` 交件，然后再派修。建议：

1. 新增共用辅助，例如 `tests/support/headless_window.gd`（class `HeadlessWindow`）：`fit(w: Window, design: Vector2i)` 按窗口 `open()` 的公式在尺寸退化时补回尺寸并居中；`keys_ok(w) -> bool` 判断尺寸 >1 且 `get_final_transform().determinant() != 0`；可再给一个 `key(w, action)`，内部先 fit、再断言、再送按下 / 释放。测试与 `tools/p07/*` 回放共用
2. 在开发线测试规范（如 推进/验证方式.md 或多线程接单方案的自测要求）加一条：凡测试或回放向子窗 `push_input`，必须经共用辅助送键；自测时无头跑一次并 `grep -c "det == 0"` 为 0 才交件
3. 已修的 T12 / T16 / T21 / T27 各自的 `_fit` / `_keys_ok` 可在下一次碰到这些文件时换成共用辅助，不必专门返工

是否采纳、放哪个文件、谁来写，由 Codex 定；本单没有新建共用文件（不在写入范围）。
