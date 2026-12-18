# MOD-27 · claude-1 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m27) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-27 借包从准备页接到真实出发 · r1（一线，MOD-237 后）
- 线程号与会话标识：`claude-1`（接力线）· 会话随机标识 `8676090b`
- 认领时间：2026-12-18T14:12:59Z
- 基线 SHA：`4bd2d9b4bb38d3455d0e3e1f23775046e2419925`（L1-19 collab/p07-l1-19-expedition-bags-r1）
- 远端分支：`collab/mod-27-loan-host-r1`，草稿 PR 目标 `collab/p07-l1-19-expedition-bags-r1`，候选勿合并
- 目标：取 MOD-16 3ab206576 的 core/run/mod_16/、专属测试工具与 UID；准备页、换包框、出发确认和 begin 读同一有效借包配置
- 允许写入范围：本文件与同级 `MOD-27-evidence/`（含 `.gdignore`）；取件文件；ui/game/setup_screen.gd、ui/game/p07_expedition_bags_box.gd、core/run/game_flow.gd 的借包调用点；core/run/mod_27/；新增 `test_mod_27_*`、`tools/mod_27_*` 及 UID。不改公共设置页、存档结构、实际归还算法或 MOD-14
- 交件点：A1 有效值接线 + 测试；A2 出发凭据、回滚与重登
