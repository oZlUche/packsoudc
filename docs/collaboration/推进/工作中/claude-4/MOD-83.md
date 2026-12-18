# MOD-83 · 返程失手储备和命中兑现 · claude-4 认领

| 项 | 值 |
| --- | --- |
| 任务 | [MOD-83](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m83) |
| 轮次 | r1 |
| 线程 | claude-4 |
| 会话标记 | c4-fbfa39d7 · 12a4b127 |
| 认领时间 | 2026-12-18 01:01 UTC |
| 基线 | `180e5f001bd527be15919b8cdb6d63df8453408d`（#1928，MOD-69） |
| 分支 | `collab/mod-83-return-reserve-r1` → `collab/mod-69-return-gate-r1` |

## 写入范围

本记录与同级 `MOD-83-evidence/`；新增 `core/run/mod_83/`、`tests/**/test_mod_83_*`、`tools/mod_83_*` 及对应 UID。返程原服务、MOD-69 实现、真实持牌、判定流、存档、注册表、界面与双语总表只读；公共入口与正式接线交一线。

## 下一交件点

A1：在 _miss、_hit 的实际失手与命中事件外给 07P2 独立开关和账目；按趟、章、点和最终判定去重；关闭冻结既存储备（不累计、不兑现、不追补），基础命中与原抽取不变。对照同点再试、两个不同点最终落空、储满再失手、无白材料、跨章与重发；最多存一份，每章最多兑现两次；失败不扣份额，兑现 UID 只入批一次；保持 07P1、07S4 和携带减重。
