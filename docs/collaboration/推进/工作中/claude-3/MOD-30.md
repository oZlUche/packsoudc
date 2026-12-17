# MOD-30 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m30) · [原卡](../../发布/P07-L2-13.md) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-30 行动选单与资格 · r1（三线，MOD-25 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `e771adfd`
- 认领时间：2026-12-17T18:36:54Z
- 基线 SHA：`a3a5a5d12e63bf732d2d9b261a375f793dbf578b`（L2-13；`core/run/faith/p07_action_choice*.gd` 与原测试只读，保留 `test_p07_action_choice` 系列）
- 远端分支：`collab/mod-30-action-choice-r1`，草稿 PR 目标 `collab/p07-l2-13-action-choice-r1`，候选勿合并
- 前卡：MOD-23 / 24 / 25 已交，快速层在后台依次跑，完成后按原 PR 补记
- 允许写入范围：本文件与同级 `MOD-30-evidence/`；新增 `core/run/mod_30/`、`tests/**/test_mod_30_*`、`tools/mod_30_*` 与对应 UID。不改原选单、MOD-26 概率、MOD-28 选件、共享地图、战斗与存档
- 交件点：A1 逃跑 / 偷窃 / 偷袭 / 佯退分开停用（总开关关走旧版）；A2 显示与提交双复核、过期拒绝、按 ID 过滤与提交接口；七类遭遇逐类表
