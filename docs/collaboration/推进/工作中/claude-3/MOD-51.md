# MOD-51 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m51) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-51 偷袭选单到首击自动结算 · r1（三线，MOD-50 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `8d889867`
- 认领时间：2026-12-17T22:01:00Z
- 基线 SHA：`cfe03022c8dbe707f82be82d9235b69b303eb80f`（#1874 MOD-41 记录提交；`core/run/mod_41/`、T26 演练与原服务只读）
- 配套测试：仅取 #1856 `a7f159cd49ccab660bd8b9a57a8c188c7689979d` 的 `core/run/mod_30/`、`tests/run/test_mod_30_*` 及 `core/run/faith/` 下 p07_action_choice_practice 脚本与随附 UID，只在临时副本配测，不提交；起点已有的 p07_action_choice.gd 保留；抢先只读 rush_ok
- 远端分支：`collab/mod-51-ambush-start-r1`，草稿 PR 目标 `collab/mod-41-wait-hit-r1`，候选勿合并
- 前卡：MOD-50（#1894）代码、记录、证据已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-51-evidence/`；新增 `core/run/mod_51/`、`tests/**/test_mod_51_*`、`tools/mod_51_*` 与对应 UID
- 交件点：A1 Mod30Choice.intent / check 复核偷袭、敌、遭遇、费用、手序，只有原服务确认的偷袭进 Mod41Fight.fight，关 / 已偷 / 零余量 / 过期不伤不扣，普通迎战另走，同请求重放不扣不开战；A2 T26 普通偷袭敌余 140 敌先动乘机 +4、抢先敌余 160 我先动 +8、关乘机两路 0，补抢先无资格、同刻顺序、首击落空、换敌重放
