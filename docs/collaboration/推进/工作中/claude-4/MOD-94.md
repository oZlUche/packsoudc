# MOD-94 · 关借包后直接摆放自有装备 · claude-4 认领

| 项 | 值 |
| --- | --- |
| 任务 | [MOD-94](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m94) |
| 轮次 | r1 |
| 线程 | claude-4 |
| 会话标记 | c4-fbfa39d7 · 16172866 |
| 认领时间 | 2026-12-18 01:20 UTC |
| 基线 | `fa877fa0410b4aab489f136ab8e477dca6beb8a8`（#1860，MOD-32） |
| 分支 | `collab/mod-94-own-layout-r1` → `collab/mod-32-loan-layout-r1` |

## 写入范围

本记录与同级 `MOD-94-evidence/`；新增 `core/run/mod_94/`、`tests/**/test_mod_94_*`、`tools/mod_94_*` 及对应 UID。MOD-32 实现、借包原服务、物品库、占位规则、存档、注册表、界面与双语只读；MOD-27 宿主不写，公共入口与正式接线交一线。

## 下一交件点

A1：不产生临时借物的空布局初始化，按自有 UID 与位置直接摆放（原物品库与占位规则）；借包、推荐初摆可分别关，旧借物照原规则归还。核空仓、自有同名不同件、满格、占位冲突、重复放入、失败重试，逐步对仓库、背包与出发清单；禁借时借物构造调用为零，拒绝不消耗 UID，存读后原物守恒，正常借包与离场归还照旧。
