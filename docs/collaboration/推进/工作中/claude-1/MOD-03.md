# MOD-03 · claude-1 工作记录

[任务卡](../../发布/功能开关与背包决策.md#m03) · [共同交付要求](../../发布/功能开关与背包决策.md) · [设计答复](../../acceptance.md#feature-control) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-03 信仰独立开关和实局接入 · r1（一线，MOD-01 交件后）
- 线程号与会话标识：`claude-1`（接力线）· 会话随机标识 `feb595c1`
- 认领时间：2026-12-17T11:36:05Z
- 基线 SHA：`40243912981b89151de3a4504653f99038d65589`（L1-23）
- 远端分支：`collab/mod-03-faith-run-r1`，草稿 PR 目标 `collab/p07-l1-23-marcus-practice-r1`，候选勿合并
- 目标：A1 分开大地、狩猎、日神的试用与演练入口（各自独立开关），保留普通赐福与既有选牌；三神试用 8 组；全量赐福 / 强化 / 质变清单；旧 `earth_trial` 只作兼容输入。A2 只取 MOD-02 明确可测的文件，接入整理、遇敌重验、开战锁定、战后清本场覆盖与读回（MOD-02 未到先交 A1）
- 允许写入范围：本文件与同级 `MOD-03-evidence/`（含 `.gdignore`）；本候选设置（`core/settings/game_settings.gd`）、出发与续玩（`core/run/game_flow.gd`、`core/run/run_state.gd`）、地图背包、战前、对应试用与发现接线（`core/run/p07/`、`ui/game/p07_*`、万神院页调用点）；新增 `core/run/p07/faith_switches*.gd`、`tests/{run,ui}/test_mod03_*.gd`、`tools/mod03/` 及 UID。不动战斗公式、正式牌池及 MOD-02 原件
- 交件点：A1 开关拆分 + 8 组试用 + 清单；A2 MOD-02 接入（视 MOD-02 交件）
