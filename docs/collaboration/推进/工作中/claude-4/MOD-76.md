# MOD-76 · 百草囊首笔有效治疗加成 · claude-4 认领

| 项 | 值 |
| --- | --- |
| 任务 | [MOD-76](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m76) |
| 轮次 | r1 |
| 线程 | claude-4 |
| 会话标记 | c4-fbfa39d7 · 37951c5b |
| 认领时间 | 2026-12-18 00:35 UTC |
| 基线 | `2a36a6b379c83124bdd6b80ad8782e9bd01ee0e5`（#1868，MOD-36） |
| 分支 | `collab/mod-76-mix-heal-r1` → `collab/mod-36-soup-seed-r1` |

## 写入范围

本记录与同级 `MOD-76-evidence/`；新增 `core/run/mod_76/`、`tests/**/test_mod_76_*`、`tools/mod_76_*` 及对应 UID。L2-11 园丁演练与战斗、MOD-36 实现、MOD-45 修复、存档、注册表、界面与双语总表只读；公共入口与正式接线交一线。

## 下一交件点

A1：在 06P1 与基础种类盾、06S1 汤之间加独立效果查询；用真实 pouch 结果生成本场 plan，只对 p1（首笔有效治疗加成）做开关处理，交原 play_plan 与原治疗事件执行；保留 MOD-36 的扣料、留籽与战斗次数，不碰 MOD-45。1/2/3/4 种核额外治疗档 0/4/8/12，关项仍有 3/6/9/12 盾；a1_mix_full、a1_soup_mix 对照满血、自然恢复、第一笔实回与后续治疗，核实回上限、汤与加成各自来源；关汤仍可由普通治疗触发，战中不弹窗。
