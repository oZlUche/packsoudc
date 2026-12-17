# QA-Trial-Viewport · T21 无头回放 · r1 · fix-02 认领

- 原单：[QA-Trial-Viewport#t21-input](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Trial-Viewport.md#t21-input)（「T21 单独待修」，依据 reports/testing/2026-12-17-qa-keys-clock.md；main 核对时无人认领、无在途分支）。经协调派给 fix-02，单独分支、单独 PR，不并入 T12/T16
- 分项：T21 无头回放，r1
- 线程：fix-02（修复验收返修(二)）· 会话 e0a59bc5 · 认领 2026-12-17T09:57Z
- 基线：#1760 最新候选 af38ea282b310f0d1a4c60b4fdc18d0aef9f5099（原单所列 373d10c7e 之后，工具仅改循环变量名）→ 唯一分支 fix/QA-Trial-Viewport-T21-r1 → 草稿 PR 目标 collab/p07-t21-ledger-trial-r1
- 写入范围：tools/p07/p07_trial_ledger.gd、本目录记录与专属证据
- 下次交接点：送键前尺寸有效、变换可逆，4 条 det == 0 归零，保留 28 步、焦点与变换检查

## r1 交件（2026-12-17）

- 代码 `7e8c36b85`，只改 `tools/p07/p07_trial_ledger.gd`
- 原因同 T12（#1766）、T16（#1769）：`--headless` 下 `popup_centered` 让子窗停在 1×1，内容缩放 1180×740 的变换不可逆，确认、取消送键时 `push_input` 报 `det == 0`。图形下尺寸正常
- 修法：每次开窗（回放 2 次）后若尺寸退化按 `open()` 同一公式补回；每次开窗加「送键前窗口有实际尺寸、变换可逆」检查。28 步、焦点检查不变，不过滤报错
- 修前（af38ea282）：无头回放 28 步 exit 0，4 条
- 修后：无头 中文 / 英文 / 中文大号 各 28 步 exit 0，0 条；图形（xvfb opengl3）中文大号、英文大号 1280×1000 各 28 步 exit 0，0 条，窗 1180×740（补尺寸未触发）
- 负例：去掉补尺寸 → 回放 2 处 BAD + 4 条
- warnings：本次 0 条（基线 bake.gd 3 条，#1364）
- 未做：真人实机键盘
- 证据：[docs/reports/testing/evidence/2026-12-17-fix02-trial-t21/](../../../../reports/testing/evidence/2026-12-17-fix02-trial-t21/)
- 下次交接点：检验线独立复测
