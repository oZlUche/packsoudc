# MOD-96 · 战后耐久、破损和荣誉一致提交 · claude-4 认领

| 项 | 值 |
| --- | --- |
| 任务 | [MOD-96](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m96) |
| 轮次 | r1 |
| 线程 | claude-4 |
| 会话标记 | c4-fbfa39d7 · 29414ad9 |
| 认领时间 | 2026-12-18 01:38 UTC |
| 基线 | `025a33dc9ed91cb31197bb7b82cfe9ec698f8e56`（#1806，MOD-08） |
| 分支 | `collab/mod-96-gear-commit-r1` → `collab/mod-08-items-r1` |

## 写入范围

本记录与同级 `MOD-96-evidence/`；新增 `core/run/mod_96/`、`tests/**/test_mod_96_*`、`tools/mod_96_*` 及对应 UID。MOD-08 实现、物品原规则、存档、注册表、界面与双语只读；公共入口与正式接线交一线。

## 下一交件点

A1：针对 Mod08ItemHost.apply_battle 的逐件处理，用实际装备 UID 与开战快照预演耐久、破损与荣誉，全部核完再提交；破损通知按战斗 + 实例去重，提交前不触发外部回调，提交后回调失败只重试通知。核两件同破、同名换件、末件校验失败、回调重入、存读重放；分别关耐久、荣誉与同关。
