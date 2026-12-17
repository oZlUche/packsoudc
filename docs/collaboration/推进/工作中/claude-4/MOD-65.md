# MOD-65 · 先手准备与识破的自动结算 · claude-4 认领

| 项 | 值 |
| --- | --- |
| 任务 | [MOD-65](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m65) |
| 轮次 | r1 |
| 线程 | claude-4 |
| 会话标记 | c4-fbfa39d7 · b04ea8c2 |
| 认领时间 | 2026-12-17 23:34 UTC |
| 基线 | `fe399ddbf7b1ecd351fd00ffefca93ffbdb4f827`（#1754，T23） |
| 分支 | `collab/mod-65-headstart-view-r1` → `collab/p07-t23-headstart-trial-r1` |

## 写入范围

本记录与同级 `MOD-65-evidence/`；新增 `core/run/mod_65/`、`tests/**/test_mod_65_*`、`tools/mod_65_*` 及对应 UID。T23 样例、原闪避服务、战斗编译、存档、注册表、界面与双语总表只读；公共入口与正式接线交一线。

## 下一交件点

A1：在背包冻结 01P1 资格与既有识破份数，分开查询 `combat.head_start` 与 `combat.see_through`；用 P07TrialHeadstart 的事件与原闪避服务自动结算。核洞察 1 / 2、直伤 8、掷 99：抵扣 6 / 8，实掉 2 / 0，仅后者两次自主命中 +3、+6；关先手仍可全挡，关识破保留首次加伤；一项关闭不清另一项、洞察或持牌。补自损、反击、落空、多段、重复事件、中途读回；逐次记抵扣、实损与来源；坏值、缺件、交叉关闭、同号重放与两轮存读。
