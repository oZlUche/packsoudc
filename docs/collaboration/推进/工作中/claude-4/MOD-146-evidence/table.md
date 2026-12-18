# MOD-146 首次取得与临时占位（free_mode；本层差异 / 登记 vs 原对账）

## 调用点

- diff：acquisition ledger / debug panel: Mod146Owned.diff(run) (per-instance status owned/new/merchant, first source, first-seen def, gone, trades read-only)
- register：where RunState.reconcile_owned is called today (leaving a node, step): Mod146Run.register(rid, ticket) instead; trades stay with ShopSession.deal -> _trade_committed
- notices：first-acquisition notices: read Mod146Run.notices (one row per UID, only while stats.first_acquired is on)
- save：run save: to_dict under key mod146 (cfg + receipts + notices); on load attach(run, cfg, saved)

## 一件商人货与一件自己的口粮

| 步骤 | 状态 | 来源 | 定义首见 | 待对账件数 | 已对账 | 通知行 |
|---|---|---|---|---|---|---|
| 商人货拖上板（未成交） | merchant |  |  | 0 | 否 | 0 |
| 登记一次 | merchant |  |  | 0 | 否 | 0 |
| 撤单 | （不在手上） |  |  | 0 | 否 | 0 |
| 再拖上并成交 | new | shop | true | 1 | 否 | 0 |
| 登记 | owned | shop |  | 0 | 是 | 1 |
| 重复对账 | owned | shop |  | 0 | 是 | 1 |
| 口粮落在地上（拾取前） | new | found | true | 1 | 否 | 1 |
| 登记 | owned | found |  | 0 | 是 | 2 |
| 拿进包（搬动） | owned | found |  | 0 | 是 | 2 |
| 卖给商人（成交 true） | （不在手上） |  |  | 0 | 是 | 2 |
| 回购拖回（未成交） | merchant | found |  | 0 | 是 | 2 |
| 回购成交 | owned | found |  | 0 | 是 | 2 |
| 登记 | owned | found |  | 0 | 是 | 2 |

## 交易只读

- 交易笔数 3；买到 [11, 13]；卖出 [13]
- 口粮最初来源：{"def":"ration","source":"found"}
