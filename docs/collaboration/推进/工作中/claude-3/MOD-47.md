# MOD-47 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m47) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-47 行动选单到共享次数结算 · r1（三线，MOD-45 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `8c1a7f19`
- 认领时间：2026-12-17T21:07:24Z
- 基线 SHA：`52fd69c502a7a925bb45a0d90dfc5eda3edbba10`（#1859 MOD-31 交付记录提交；`core/run/mod_31/` 与行动账本原件只读）
- 配套测试：仅取 #1856 `a7f159cd49ccab660bd8b9a57a8c188c7689979d` 的 `core/run/mod_30/`、`tests/run/test_mod_30_*`、`core/run/faith/p07_action_choice*.gd` 及 UID，只在临时副本配测，不提交
- 远端分支：`collab/mod-47-choice-ledger-r1`，草稿 PR 目标 `collab/mod-31-action-ledger-r1`，候选勿合并
- 前卡：MOD-45（#1884）代码、记录、证据已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-47-evidence/`；新增 `core/run/mod_47/`、`tests/**/test_mod_47_*`、`tools/mod_47_*` 与对应 UID
- 交件点：A1 选单（Mod30Choice.view / intent）由 P07ActionLedger 的敌人、遭遇、阶段、手序、余量生成，提交先认已结请求、再核动作费用对象版本，只由账本 request 记一次实付；A2 3/3 分路、Mod31Ledger.rest 休息补次对照、旧价换敌零次写入失败与两次读回
