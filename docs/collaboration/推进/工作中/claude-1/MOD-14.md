# MOD-14 · claude-1 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m14) · [四项答复](../../acceptance.md#encounter-12) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-14 遭遇候选接线 · r1（一线，MOD-13 后）
- 线程号与会话标识：`claude-1`（接力线）· 会话随机标识 `9007b6ad`
- 认领时间：2026-12-18T08:16:58Z
- 基线 SHA：`636ad7e95f6e200d894748a3839d2ed5678ad8c6`（collab/p07-l1-22-four-second-r1）
- 远端分支：`collab/mod-14-encounter-host-r1`，草稿 PR 目标 `collab/p07-l1-22-four-second-r1`，候选勿合并
- 目标：取 #1802 456906c50 的 core/run/mod_12/、tests/run/test_mod_12_encounter.gd 及 UID；用 Mod12Config.from、query 解析，按 Mod12Run.stamp、save_of、load_into 显式保存与恢复；A1 去掉通用能力对大地试用总键的强绑，旧配置按原义迁移；A2 核逃跑与偷取四组合、未知敌、重返同点、已偷后存退、跳过与普通战斗
- 允许写入范围：本文件与同级 `MOD-14-evidence/`（含 `.gdignore`）；候选开局、遭遇状态、战前展示、战后实收与恢复入口的调用点；取件文件；新增 `tests/**/test_mod_14_*`、`tools/mod_14_*` 及 UID。不改信仰规则，不引入别版宿主，不改正式默认值
- 交件点：A1 解析与迁移 + 测试；A2 四组合与存退实跑
