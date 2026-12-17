# QA-Trial-Viewport · 共用送键辅助 · r1 · fix-02 认领

- 原单：[QA-Trial-Viewport#shared-input](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Trial-Viewport.md#shared-input)，依 #1799 指定 fix-02；规范 [推进/验证方式.md#window-input](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/%E6%8E%A8%E8%BF%9B/%E9%AA%8C%E8%AF%81%E6%96%B9%E5%BC%8F.md#window-input)。T27 #1796 已合回，无返修占用；main 核对时无同范围持有人、无在途分支或 PR
- 分项：共用送键辅助，r1（不含 MOD-02，MOD-02 另见 #1805）
- 线程：fix-02（修复验收返修(二)）· 会话 e34ae2fe · 认领 2026-12-17T13:09Z
- 基线：main c9d6cf186f69e4b38ba20488f83ab79cc6cc33d2 → 唯一分支 fix/qa-trial-viewport-shared-input-r1 → 草稿 PR 目标 main
- 写入范围：新增 tests/support/headless_window.gd 及 UID、专属测试与回放样例、本目录交件记录；不改游戏窗口、正式输入和导出；不回改 T12/T16/T21/T27
- 已有等价辅助核对：main 的 tests/、tools/ 无 get_final_transform / determinant 用法，无现成辅助
- 下次交接点：辅助 + 专属测试（无头退化恢复、正常窄窗保持、无效变换拒绝、关闭重开、焦点、禁用恢复的负例）+ 回放样例，给出依赖清单与固定提交
