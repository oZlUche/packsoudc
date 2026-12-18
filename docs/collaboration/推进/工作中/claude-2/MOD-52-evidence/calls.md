# MOD-52 调用点

| 一步 | 调谁 | 读写 |
|---|---|---|
| 升级供选 / 选牌 / 跳过 | `Mod52MomentumGrowth.open_up / pick / skip` → `Mod31Ledger.open_up / pick / skip`（card.momentum 只滤供选） | 写账本 |
| 实持份数 | `copies(s)` → `P07ActionLedgerCards.copies(ledger, "momentum")`；无配套 = 0 | 只读 |
| 读回 | `round_trip(s, cfg31)` → `Mod31Run.round_trip` | — |
| 战前自动取值 | `held(s)` = {feint, lean = 实持} → `ticket` = `Mod34FeintRules.ticket` | 只读 |
| 开战 | `start(res34, s, t, base)` → `Mod34FeintRules.fix`（份数或 dodge.lean 变了 = `mod34:stale`）→ `fight` | 写本场方案 |
| 战中自动结算 | `send(s, ev)` → `Mod34FeintRules.send`；回执加 want / over / next / stamina_now | 写本场 |
| 下一场 | `end_fight` | 清方案，下一场重读 |
| 汇总 | `summary(s)`：闪过、必闪、概率闪、应回、实回、截掉、耐力、层数、下一击、取样次数 | 只读 |

一线接公共入口时：升级页调 open_up / pick；战前页调 held → ticket → start；战斗逐事件调 send。原服务、公共宿主、设置与存档本卡只读。
重放：`tools/mod_52_momentum_growth.gd --table` 即可重放全部对照（固定种子，样本 T22 third_4）。
