# MOD-44 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m44) · [35～37 答复](../../acceptance.md#chaos-risk-soup-tray) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-44 脱身失败到求饶结账 · r1（三线，MOD-43 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `fa4c2620`
- 认领时间：2026-12-17T20:36:03Z
- 基线 SHA：`cdf139fd32e9d68f893ddb76be947d8ba07859b9`（#1870 MOD-37 记录提交；`core/run/mod_37/` 与 T20 试摆只读）
- 配套测试：仅取 #1858 `2286f891e9da77abf2ca394e71b2fe79528f35bc` 的 `core/run/mod_26/`、`tests/run/test_mod_26_*` 及 UID，只在临时副本配测，不提交
- 远端分支：`collab/mod-44-escape-ransom-r1`，草稿 PR 目标 `collab/mod-37-ransom-tray-r1`，候选勿合并
- 前卡：MOD-43（#1879）代码、记录、证据已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-44-evidence/`；新增 `core/run/mod_44/`、`tests/**/test_mod_44_*`、`tools/mod_44_*` 与对应 UID
- 交件点：A1 P07EscapeOddsPractice 真实阶段经 Mod26ChaosHost 取唯一结果，成功离开不进求饶，失败进战斗、原服务判负后才建一次求饶账；A2 同一遭遇接 Mod37Tray.look / deal，趁乱 / 谈判 / 讨价八组合，84 / 85 对比，构造对照 100 / 40 / 1 / 只交 A，只成交一次
