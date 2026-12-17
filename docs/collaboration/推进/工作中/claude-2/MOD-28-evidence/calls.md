# MOD-28 调用表（给一线接支付、实战战利品与界面）

`Mod28TheftRules` 全是静态纯函数，状态用 L2-15 的原池状态（`P07TheftPool.lock` 的结果），键用 `Mod28TheftKeys.resolve(cfg, dev)`（`res`）。

| 调用 | 何时 | 先后 / 结果 | 写什么 |
|---|---|---|---|
| `mark_look(res, s, marks, hidden)` | 页面显示暗记预告 | 预告键关 → `{tier: "", why: mod28:mark_off}`（不分有无货、几件、是否隐藏）；开着 → 原服务 `mark_preview` | 不写，不推手序、不耗次数、不碰随机流 |
| `eye_now(res, has_eye)` | 决定这一手给几件 | 持眼力且键开 | 不写 |
| `ticket(res, s, req, enc, has_eye)` | 打开确认 | `{req, enc, hand, ver, eye}` | 不写 |
| `submit(res, s, ticket, ctx)` | 点确认（`ctx`：`left`、`has_eye`、`case`、`insight`） | 同请求号已有判定 → 原服务原封重发（不看键，换遭遇或手序由原服务判过期）；否则版本或有效眼力变了 → `mod28:stale`（不收费）；再走 `P07TheftPoolHand.request`（空池、余量、失手照原规则） | 新判定写进原池状态，`pay` 由宿主从共用余量扣 |
| `pick(s, ctx, hand, batch, uid)` | 选物（`ctx`：`enemy`、`enc`） | 换敌 `mod28:enemy` → 跨遭遇 `mod28:stale` → 别的批次 `mod28:forged` → 原服务 `pick`（未给的 / 禁物 `not_offered`，已选 `picked`，同件回原结果，失手 `missed`，没这一手 `no_hand`） | 只移出选中的一件，另一件留池 |
| `facts(s)` | 对照 | 手序、版本、池、已取、丢弃、各手候选与所选、已知无货 | 不写 |

丢弃照用 `P07TheftPool.drop`（不回池），原始格数照用 `P07TheftPool.taken_cells(s, enc)` 交给 MOD-26。宿主要做的：原池状态随存档；`pay` 从 L2-14 共用余量扣；选中件进背包；打赢后用 `P07TheftPool.settle` 结算。本卡未做也未验：实局支付、实战战利品、实窗界面。
