# MOD-84 · 返程整批换料和单件拆分 · claude-4 认领

| 项 | 值 |
| --- | --- |
| 任务 | [MOD-84](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m84) |
| 轮次 | r1 |
| 线程 | claude-4 |
| 会话标记 | c4-fbfa39d7 · 673f51cf |
| 认领时间 | 2026-12-18 01:10 UTC |
| 基线 | `180e5f001bd527be15919b8cdb6d63df8453408d`（#1928，MOD-69） |
| 分支 | `collab/mod-84-return-exchange-r1` → `collab/mod-69-return-gate-r1` |

## 写入范围

本记录与同级 `MOD-84-evidence/`；新增 `core/run/mod_84/`、`tests/**/test_mod_84_*`、`tools/mod_84_*` 及对应 UID。返程原服务、MOD-69 实现、真实持牌、判定流、存档、注册表、界面与双语总表只读；公共入口与正式接线交一线。

## 下一交件点

A1：swap_offer、split_offers 与实际提交分别核 07S1、07S3；按批次版本、原 UID 集与目标约束提交，互斥结清，共用一次落地；关一项不吞另一项，全关时旧待选仍能 keep_batch，战中暂存不弹选择。核最高品级缺料、同名不同件、绿色换两件同类白物且总卖价不超原价；报价后关项、战后恢复、连点两种选择、存储失败重试，核原件去向、新 UID 和地面数，不能二换或重抽。
