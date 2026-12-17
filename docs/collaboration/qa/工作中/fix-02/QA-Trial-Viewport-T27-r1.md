# QA-Trial-Viewport · T27 无头送键 · r1 · fix-02 认领

- 原单：QA-Trial-Viewport「12 月 17 日 · T21 界面独立通过，T27 两处待修」，依据 reports/testing/2026-12-17-qa-input-safe.md；main 核对时无人认领。经协调派给 fix-02，单独 PR
- 分项：T27 无头送键，r1
- 线程：fix-02（修复验收返修(二)）· 会话 d10415e8 · 认领 2026-12-17T11:57Z
- 基线：#1779 64db5635b25dfea5aac18ba68f75dd58f80cda88 → 唯一分支 fix/QA-Trial-Viewport-T27-r1 → 草稿 PR 目标 collab/p07-t27-casework-trial-r1
- 写入范围：tests/ui/test_p07_trial_casework.gd、tools/p07/p07_trial_casework.gd、本目录记录与专属证据
- 下次交接点：送键前尺寸有效、变换可逆，测试 8 条与工具 4 条 det == 0 归零，按键、焦点与原断言保留
