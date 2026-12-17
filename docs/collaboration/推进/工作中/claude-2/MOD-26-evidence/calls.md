# MOD-26 调用表（给一线接实局宿主）

规则层 `Mod26ChaosRules` 全是静态纯函数，状态用 L2-16 的 `P07EscapeOddsTry` 状态（`try_state`），键用 `Mod26ChaosKeys.resolve(cfg, dev)` 的结果（`res`）。`ctx` 同 `P07EscapeOddsTry.why_not`：`card`、`picking`、`forced`、`fight_why`、`cells`（本遭遇原始实格，`P07EscapeOdds.stolen_cells(taken, enc)`）、`enc`、`weight`（整理后真实负重，旧物照算）、`capacity`、`rules`（章节档位，可空）、`probe`（本敌已付探头点数）。

| 调用 | 何时 | 先后 / 结果 | 写什么 |
|---|---|---|---|
| `odds(ctx)` | 整理回页后显示概率 | 原服务 `odds_of` | 不写 |
| `estimate(ctx, candidate)` | 选物时预估 | `P07EscapeOdds.estimate`，标 estimate | 不写，不改实取记录 |
| `why_not(res, s, ctx)` | 按钮可否 | 键关 → `mod26:off`；否则原服务（无牌 / 选物中 / 失手 / 不能开战 / 本遭遇没偷到 / 已试） | 不写 |
| `preview(res, s, ctx, req)` | 打开确认 | 凭据 `{req, enc, ver, pct, cells, weight, bonus, why}` | 不写 |
| `submit(res, s, ctx, ticket)` | 点确认 | 已锁定同请求号：同遭遇回原结果（不看键），换遭遇 `mod26:stale`；否则键关 `mod26:off` → 版本 / 遭遇 / 取数变了 `mod26:stale` → 原服务 `request` | 成功的新判定写进 `try_state`（不扣共用次数，不付费） |
| `settle(ledger, s, enc)` | 应用去向（成功留原点所得照留，失败立刻开战） | 无结果 `mod26:no_result`；已结清 `mod26:settled` | 账本记一次去向 |
| `facts(s)` | 对照 | 判定、取样次数、版本 | 不写 |

宿主要做的：存 `try_state` 与结清账本（随存档）；`settle` 成功后把去向交给原来的开战 / 留原点流程，不加奖励、不再给操作。普通离开、偷取、探头、共用次数、求饶和赎金不经这里，照原样。演练替身 `Mod26ChaosHost` 只把这些接到 `P07EscapeOddsPractice` 上，不代表实局支付。
