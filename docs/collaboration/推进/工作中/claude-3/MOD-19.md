# MOD-19 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m19) · [接口与交付](../../发布/模块化核查与分批改造.md#接口与交付) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-19 拾荒返程与旧物取回 · r1（三线角色模块，MOD-17 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `dc1f0e26`
- 认领时间：2026-12-17T15:48:24Z
- 基线 SHA：`ffb7dbec5c8c1189eeb4dd407386be72476ddebf`（L2-08；演练入口 `core/run/faith/p07_scavenger_return_practice.gd`）
- 远端分支：`collab/mod-19-scavenger-return-r1`，草稿 PR 目标 `collab/p07-l2-08-scavenger-return-r1`，候选勿合并
- 前卡：MOD-17（#1827）代码、记录、证据已交，只差快速层补记（局部暂停点）
- 允许写入范围：本文件与同级 `MOD-19-evidence/`；新增 `core/run/mod_19/`、`tests/**/test_mod_19_*`、`tools/mod_19_*` 与对应 UID。演练原文件、卡牌定义、公共设置和正式存档只读
- 交件点：A1 返程新判定 / 07S4 预备加时 / 07S2 失手再试分开（look、step_to、walk_to、again）；A2 07P3 携带减重、07P4 返程盾另查资格，已落地 / 待安置按原 UID，已生成待选按原批保留一次；同种子前后表
