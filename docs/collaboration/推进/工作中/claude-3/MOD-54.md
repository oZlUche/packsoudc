# MOD-54 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m54) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-54 游走升级到实付攻击补层 · r1（三线，MOD-53 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `92edee13`
- 认领时间：2026-12-17T22:18:10Z
- 基线 SHA：`5fc352eb89f1626a12950f85e756b8bfdae18abd`（#1892 MOD-38 提交；`core/run/mod_38/`、T25 演练、L2-17 闪避与宿主只读）
- 配套测试：仅取 #1859 `53e42e932ec24a9e5e3c91a06ae2a34b9ab2009b` 的 `core/run/mod_31/`、`tests/run/test_mod_31_*` 及 `core/run/faith/` 下 p07_action_ledger、p07_action_ledger_cards、p07_action_ledger_practice 脚本与随附 UID，只在临时副本配测，不提交
- 远端分支：`collab/mod-54-scurry-growth-r1`，草稿 PR 目标 `collab/mod-38-rat-restack-r1`，候选勿合并
- 前卡：MOD-53（#1900）代码、记录、证据已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-54-evidence/`；新增 `core/run/mod_54/`、`tests/**/test_mod_54_*`、`tools/mod_54_*` 与对应 UID
- 交件点：A1 逐次从普通升级拿 scurry，P07ActionLedgerCards.copies 交 Mod38RatRules.start 的 rat，零至三份与封顶后不再供选，card.scurry 关不撤已持，dodge.rat 关只停计数补层，过期选项、同号重发、取消改选核升级余量；有效开关改变才调 retune；A2 T25 三份 0 / 5 / 10 补到 4 层、39 / 40 冷却分界，立即与等 0.1 秒在 51 的实损、触发号与取样，两轮读档、下一场开关与重送不多记攻击
