# QA-Trial-Viewport · T21 界面测试 · r1 · fix-02 认领

- 原单：[QA-Trial-Viewport#star-ledger-merged](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Trial-Viewport.md#star-ledger-merged)「T21 界面测试工具待修」，依据 reports/testing/2026-12-17-qa-three-rechecks.md；main 核对时无人认领。经协调派给 fix-02，单独分支、单独 PR，不重复修回放
- 分项：T21 界面测试，r1
- 线程：fix-02（修复验收返修(二)）· 会话 d056fb8d · 认领 2026-12-17T10:57Z
- 基线：collab/p07-t21-ledger-trial-r1 49fadb25d75a81717d17e06fc3354e66d645c685（#1775 已合回）→ 唯一分支 fix/QA-Trial-Viewport-T21-ui-r1 → 草稿 PR 目标 collab/p07-t21-ledger-trial-r1
- 写入范围：tests/ui/test_p07_trial_ledger.gd、本目录记录与专属证据
- 下次交接点：送键前尺寸有效、变换可逆，第 57 行 8 条 det == 0 归零，777 项原断言与实际键入保留

## r1 交件（2026-12-17）

- 代码 `8c2a5b91f`，只改 `tests/ui/test_p07_trial_ledger.gd`
- 原因同 #1775：`--headless` 下子窗停在 1×1，内容缩放变换不可逆，第 57 行 `push_input` 报 `det == 0`
- 修法：流程段每次开窗后若尺寸退化按 `open()` 同一公式补回，并断言送键前变换可逆（中英 × 2 次 = 4 项）。原断言与实际键入不变，不过滤报错；尺寸适配段不送键，未动
- 修前（49fadb25d）：777 项 exit 0，`det == 0` 8 条
- 修后：无头 781 项 exit 0，0 条；图形（xvfb opengl3）781 项 exit 0，0 条
- 负例：去掉补尺寸 → 4 项失败 + 8 条报错
- warnings：本次 0 条（基线 bake.gd 3 条，#1364）
- 证据：[docs/reports/testing/evidence/2026-12-17-fix02-trial-t21-ui/](../../../../reports/testing/evidence/2026-12-17-fix02-trial-t21-ui/)
- 下次交接点：检验线独立复测
