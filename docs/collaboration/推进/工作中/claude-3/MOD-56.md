# MOD-56 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m56) · [接单流程](../../多线程接单方案.md) · [答复](../../acceptance.md#pack-fight)

## 认领

- 任务号与轮次：MOD-56 偷袭与迎战按实际乘机份数开战 · r1（三线第七次续单首单）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `2a0e21fd`
- 认领时间：2026-12-17T22:36:35Z
- 基线 SHA：`a20a83a97859ef8150dcd8ca123f076beee5d0da`（#1897 MOD-51 记录提交；`core/run/mod_51/`、`core/run/mod_41/` 与原服务只读）
- 配套测试：#1856 `a7f159cd4` 的 MOD-30 + p07_action_choice_practice，#1859 `53e42e932` 的 MOD-31 + p07_action_ledger / _cards / _practice，#1900 `b385c2639` 的 MOD-53，按配测文件表只在临时副本取件，不提交
- 远端分支：`collab/mod-56-ambush-seize-r1`，草稿 PR 目标 `collab/mod-51-ambush-start-r1`，候选勿合并
- 允许写入范围：本文件与同级 `MOD-56-evidence/`；新增 `core/run/mod_56/`、`tests/**/test_mod_56_*`、`tools/mod_56_*` 与对应 UID
- 交件点：A1 背包用 Mod53Seize.offer / pick 取真实牌，同档同趟 copies 显式交 Mod51Start.go 的 q.wait（含零份），只由 51 扣行动并开战一次，53.fight 仅对照，缺 53 或账本不虚构一份；A2 action.ambush × card.seize × combat.wait_hit 八组合，零 / 一 / 两份普通偷袭与抢先数值，迎战满血，拒旧单、重发、换敌、首击落空不提前耗乘机
