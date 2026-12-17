# MOD-13 · claude-1 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m13) · [11 A2 答复](../../acceptance.md#manifest-workshop) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-13 工坊候选接线 · r1（一线，MOD-10 后）
- 线程号与会话标识：`claude-1`（接力线）· 会话随机标识 `d2182e65`
- 认领时间：2026-12-17T23:23:03Z
- 基线 SHA：`360af4397061248e45660883a678f94f9da805f8`（collab/mod-p05-snapshot-r1）
- 远端分支：`collab/mod-13-workshop-host-r1`，草稿 PR 目标 `collab/mod-p05-snapshot-r1`，候选勿合并
- 目标：取 #1815 d787cf548 的 core/meta/mod_11/、两套测试、工具与 UID；接 Mod11WorkshopSwitches.resolve 与 rules_for 到本候选工坊设置、报价、提交、待选恢复和界面入口，保留原分档规则；A1 各开关与按钮及直调一致，A2 实跑刷新→关新刷新→存退选定→补槽→禁转移及逆序
- 允许写入范围：本文件与同级 `MOD-13-evidence/`（含 `.gdignore`）；工坊设置、报价、提交、待选恢复与界面入口调用点；取件文件；新增 `tests/**/test_mod_13_*`、`tools/mod_13_*` 及 UID。不写回原整合或修复分支，不改正式默认值
- 交件点：A1 开关与按钮、直调一致 + 测试；A2 实跑链路及逆序 + 回退套件复跑
