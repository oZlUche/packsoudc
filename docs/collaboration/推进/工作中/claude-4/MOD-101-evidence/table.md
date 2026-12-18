# MOD-101 仓库单件、整包和批量卖出共用确认（真实 GameFlow 仓库 / 包架 / 余额）

## 开关

| 键 | 归属 | 默认 | 依赖 | 存档 | 在 |
|---|---|---|---|---|---|
| camp.sell | MOD-101 | true | [] | mod101 (switch + sale receipts by request id) | true |
| camp.* | MOD-05 | true | — | 交 MOD-05 快照 | — |

## 调用点

- warehouse hover 「出售」 / rack 「出售」 / quick-sell strip → `Mod101Sale.preview(flow, cfg, [{kind: item|bag|batch, ...}]) — read only, shows the UID set and total`
- player confirms → `Mod101Sale.confirm(flow, cfg, book, ticket, rid)`
- save / load (save mod101 with meta) → `Mod101Run.save / restore`
- 宿主需要：each sells at once with no preview, ticket or request id; the host must call Mod101Sale.preview then confirm（GameFlow.sell_item / sell_bag / sell_selected）
- 宿主需要：asks camp.market; the ruling moves selling to camp.sell (market off still sells)（Mod05CampHost.sell_item）

## 三种入口（左 = 本层，右 = 原 GameFlow）

| 入口 | 预览（UID 来源 位置 原估价） | 跳过 | 本层合计 / 余额 | 原得 / 余额 |
|---|---|---|---|---|
| 单件 | 1 broadsword warehouse 页0(0,0) 18 币 | — | 18 / 1018 | 18 / 1018 |
| 整包 | 6 bag_leather rack 第0只 22 币 | — | 22 / 1040 | 22 / 1040 |
| 批量 | 2 broadsword warehouse 页0(1,0) 18 币；4 bitter_root warehouse 页0(3,0) 6 币 | 3 favorite, 5 locked | 24 / 1064 | 24（2 件，锁 1 收藏 1）/ 1064 |

仓库与包架两边一字不差：true；同号重发 s3：mod101:done，余额 1064。

## 拒与过期（每行之后余额、仓库、包架都不变）

| 情形 | 结果 | 不变 |
|---|---|---|
| 批量里同一件两次 | mod101:duplicate:3 | true |
| 整包与批量重叠 | mod101:duplicate:6 | true |
| 预览后同名换件 | mod101:stale | true |
| 预览后改价（回收 0.5 → 0.25） | mod101:stale | true |
| 扣到第 3 件失败（前 2 件放回） | mod101:remove_failed | true |
| 关卖出：单件 | mod101:off:disabled | true |
| 关卖出：估价 / 购买 | 12 / true | — |
| 关集市：本层卖出 | 成交 | — |
