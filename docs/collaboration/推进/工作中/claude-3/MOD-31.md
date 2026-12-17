# MOD-31 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m31) · [原卡](../../发布/P07-L2-14.md) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-31 升级选牌与补次 · r1（三线，MOD-30 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `61f6dbc6`
- 认领时间：2026-12-17T18:47:47Z
- 基线 SHA：`7d991022c27eaa10cc0e93e0fcca3179af94c532`（L2-14；`core/run/faith/p07_action_ledger*.gd` 与原测试只读，保留 `test_p07_action_ledger` 系列）
- 远端分支：`collab/mod-31-action-ledger-r1`，草稿 PR 目标 `collab/p07-l2-14-action-ledger-r1`，候选勿合并
- 前卡：MOD-30（#1856）代码、记录、证据已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-31-evidence/`；新增 `core/run/mod_31/`、`tests/**/test_mod_31_*`、`tools/mod_31_*` 与对应 UID。不改共享账本、原牌定义、存档与战斗
- 交件点：A1 七个原 ID 分别控制普通升级供选 + 休息补次开关；A2 升级 ID 一次结算、预览后关拒旧选、rest 前复核；新趟 3/3 → 2/1/0 等对照表
