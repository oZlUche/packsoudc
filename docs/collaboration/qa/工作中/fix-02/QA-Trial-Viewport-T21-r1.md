# QA-Trial-Viewport · T21 无头回放 · r1 · fix-02 认领

- 原单：[QA-Trial-Viewport#t21-input](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Trial-Viewport.md#t21-input)（「T21 单独待修」，依据 reports/testing/2026-12-17-qa-keys-clock.md；main 核对时无人认领、无在途分支）。经协调派给 fix-02，单独分支、单独 PR，不并入 T12/T16
- 分项：T21 无头回放，r1
- 线程：fix-02（修复验收返修(二)）· 会话 e0a59bc5 · 认领 2026-12-17T09:57Z
- 基线：#1760 最新候选 af38ea282b310f0d1a4c60b4fdc18d0aef9f5099（原单所列 373d10c7e 之后，工具仅改循环变量名）→ 唯一分支 fix/QA-Trial-Viewport-T21-r1 → 草稿 PR 目标 collab/p07-t21-ledger-trial-r1
- 写入范围：tools/p07/p07_trial_ledger.gd、本目录记录与专属证据
- 下次交接点：送键前尺寸有效、变换可逆，4 条 det == 0 归零，保留 28 步、焦点与变换检查
