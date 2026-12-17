# MOD-23 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m23) · [原卡](../../发布/P07-L2-09.md) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-23 马库斯阵型牌与出手顺序 · r1（三线，MOD-21 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `a4e282a3`
- 认领时间：2026-12-17T18:07:26Z
- 基线 SHA：`782eb2db3b767f57570575f06af9fe1ed1ad7923`（L2-09；演练入口 `core/run/faith/p07_marcus_formation_practice.gd` 的 plan_of、play、three_way）
- 远端分支：`collab/mod-23-formation-r1`，草稿 PR 目标 `collab/p07-l2-09-marcus-formation-r1`，候选勿合并
- 前卡：MOD-21（#1832）已交、快速层通过、已转就绪
- 允许写入范围：本文件与同级 `MOD-23-evidence/`；新增 `core/run/mod_23/`、`tests/**/test_mod_23_*`、`tools/mod_23_*` 与对应 UID。演练原文件、卡牌定义、公共设置和正式存档只读；不导入 MOD-17 协防或 MOD-18 目录
- 交件点：A1 02P2 / 02P4 / 02S1 / 02S2 布局各自停用；A2 02P1 / 02P3 / 02S3 / 02S4 时序各自停用；八个 ID 逐关、全关、未持、合法组合、两轮读回
