# MOD-49 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m49) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-49 背包负重与佯退共用一场闪避 · r1（三线，MOD-47 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `b62b601e`
- 认领时间：2026-12-17T21:27:02Z
- 基线 SHA：`13d6a53e18a85995bd790faa9b975f206b364665`（#1877；`core/run/mod_33/` 与原闪避规则只读）
- 配套测试：仅取 #1885 `1d22d356782d345e6070a3ebf14bbb7bca555784` 的 `core/run/mod_34/`、`tests/run/test_mod_34_*`、`core/run/faith/p07_trial_dodge*.gd` 及 UID，只在临时副本配测，不提交
- 远端分支：`collab/mod-49-load-feint-r1`，草稿 PR 目标 `collab/mod-33-hide-load-r1`，候选勿合并
- 前卡：MOD-47（#1888）代码、记录、证据已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-49-evidence/`；新增 `core/run/mod_49/`、`tests/**/test_mod_49_*`、`tools/mod_49_*` 与对应 UID
- 交件点：A1 Mod33DodgeRules 的背包行 / 实重 / 空格 / start 结果取有效常驻与额外层交 Mod34FeintRules.fix 的 base.hide / base.light，固有层不重复，存档 / 趟 / 场次绑定，战中一份状态逐事件 send；A2 T24 换轻四份轻步（常驻 20、五层、45%）接 T22 必闪，四键 16 组
