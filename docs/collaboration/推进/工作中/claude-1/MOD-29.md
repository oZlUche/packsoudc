# MOD-29 · claude-1 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m29) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-29 万神院目录与返回焦点 · r1（一线，MOD-27 后）
- 线程号与会话标识：`claude-1`（接力线）· 会话随机标识 `0590c4fe`
- 认领时间：2026-12-18T15:04:23Z
- 基线 SHA：`40243912981b89151de3a4504653f99038d65589`（L1-23 collab/p07-l1-23-marcus-practice-r1）
- 远端分支：`collab/mod-29-pantheon-focus-r1`，草稿 PR 目标 `collab/p07-l1-23-marcus-practice-r1`，候选勿合并
- 目标：取 MOD-18 15f16d09c 的 core/run/mod_18/、专属工具、测试与 UID；万神院目录窗的开窗、建组、行来源、返回与焦点恢复接 MOD-18，注入 P07PantheonMarcusOpen.open
- 允许写入范围：本文件与同级 `MOD-29-evidence/`（含 `.gdignore`）；取件文件；ui/game/p07_pantheon_groups_window.gd 的开窗、建组、行来源、返回及焦点恢复；新增 `test_mod_29_*`、`tools/mod_29_*` 及 UID。不改角色牌、正式设置和全局翻译
- 交件点：A1 接线 + 测试 + 真实窗口证据
