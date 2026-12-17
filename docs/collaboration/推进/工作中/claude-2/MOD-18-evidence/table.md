# MOD-18 开关表与路由表（tools/mod_18_practice.gd --table 原样输出，基线 402439129）

## 角色组可见行（神明组各情形都同原版）

| 情形 | 角色组可见 ID | 组 | 与原版一致 |
|---|---|---|---|
| 未配置 | faithless, opener, star, scavenger, marcus_guard, marcus_honor | gods, roles | 是 |
| 两项开 | faithless, opener, star, scavenger, marcus_guard, marcus_honor | gods, roles | 是 |
| 只开协防 | faithless, opener, star, scavenger, marcus_guard | gods, roles | 否 |
| 只开军功牌 | faithless, opener, star, scavenger, marcus_honor | gods, roles | 否 |
| 两项关 | faithless, opener, star, scavenger | gods, roles | 否 |
| 协防坏值 | faithless, opener, star, scavenger, marcus_honor | gods, roles | 否 |
| 开发覆盖关军功牌 | faithless, opener, star, scavenger, marcus_guard | gods, roles | 否 |
| 开发覆盖开（原配置关） | faithless, opener, star, scavenger, marcus_honor | gods, roles | 否 |
| 两项开 · 马库斯移除 | faithless, opener, star, scavenger | gods, roles | — |
| 两项开 · 神的定义全没（改信对照） | faithless, opener, star, scavenger, marcus_guard, marcus_honor | gods, roles | — |

## 进入与返回（窗口替身计数）

| 步骤 | 结果 | 打开服务调用 | 样本 | 回焦 |
|---|---|---|---|---|
| 开协防 | ok | 1 | add_up |  |
| 再按军功牌（开着） | mod18:busy | 0 |  |  |
| 关窗 |  | 0 |  | marcus_guard |
| 开军功牌 | ok | 1 | into_bag |  |
| 窗里关掉军功牌后关窗 |  | 0 |  | marcus_guard |
| 恢复开关 | 不重开 | 0 |  |  |
| 关协防后按旧按钮 | mod18:stale | 0 |  |  |
| 缺打开服务 | mod18:no_service | 0 |  |  |
| 开协防 → 目录整个关 → 关窗 | ok | 1 | add_up | （回上级） |
| 第 1 轮 marcus_guard | ok | 1 | add_up | marcus_guard |
| 第 1 轮 marcus_honor | ok | 1 | into_bag | marcus_honor |
| 第 2 轮 marcus_guard | ok | 1 | add_up | marcus_guard |
| 第 2 轮 marcus_honor | ok | 1 | into_bag | marcus_honor |

打开次数：{ &"marcus_guard": 4, &"marcus_honor": 3 }

隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变
