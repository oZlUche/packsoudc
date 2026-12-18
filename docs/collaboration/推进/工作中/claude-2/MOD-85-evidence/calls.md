# MOD-85 调用点与接线

| 调用 | 说明 |
|---|---|
| `Mod85Route.fresh(trip)` | {trip, rec（MOD-67 回执）, to（请求号 → 目的地）} |
| `rev(p)` | 图修订：地图内容 + 日志内容的摘要（整数统一后算，读档不变） |
| `parts / ticket(st, p, cfg, path)` | 趟、图、章、位置、修订、整条路径、路标目标、次数、有效配置（关着与待接的键） |
| `quote(st, p, cfg, path)` | Mod67Route.quote（副本逐步调原 step_to）+ ticket |
| `step(st, p, cfg, {req, ticket, path})` | 同号回原回执（目的地不同拒 `mod85:other`）→ 报价开着核凭据（不对拒 `mod85:stale`，附新报价，不扣）→ Mod67Route.step 走 path 第一步；回执 rest = 要重报的剩余路 |
| 关报价 | `{req, to}` 不带凭据普通行走 |
| `to_dict / from_dict` | 本层状态存读（MOD-67 回执经 Mod67Run） |

替换点：Mod67Route.rev / stamp 用日志条数；宿主（一线后接）把地图页的报价与确认换成本层 quote / step。
