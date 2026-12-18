# MOD-82 · 返程发现的类别偏好 · claude-4 认领

| 项 | 值 |
| --- | --- |
| 任务 | [MOD-82](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m82) |
| 轮次 | r1 |
| 线程 | claude-4 |
| 会话标记 | c4-fbfa39d7 · 7f678fd0 |
| 认领时间 | 2026-12-18 00:52 UTC |
| 基线 | `180e5f001bd527be15919b8cdb6d63df8453408d`（#1928，MOD-69） |
| 分支 | `collab/mod-82-return-preference-r1` → `collab/mod-69-return-gate-r1` |

## 写入范围

本记录与同级 `MOD-82-evidence/`；新增 `core/run/mod_82/`、`tests/**/test_mod_82_*`、`tools/mod_82_*` 及对应 UID。返程原服务、MOD-69 实现、真实持牌、判定流、存档、注册表、界面与双语总表只读；公共入口与正式接线交一线。

## 下一交件点

A1：07P1 类别偏好与返程发现分开；背包确认原有偏好类别，按本次有效持牌给 class_weights 与 draw_batch 传参，在真实命中路径核对抽取；关只去掉偏好倍率，保留已选值与既有批次；不改真实持牌、不替换判定流。同种子核未持、持有单关、偏好类空池与多类池，合法类权重 ×2、品质权重不变；对照初判、再试、遭遇暂存、恢复后下一批；看偏好不消耗随机数，关发现仍能行走，不引起额外命中或兑换。
