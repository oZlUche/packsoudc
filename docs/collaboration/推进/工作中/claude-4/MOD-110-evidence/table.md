# MOD-110 摊位购买与仓库入库（真实 GameFlow / Market / 仓库 / 包架）

## 调用点

- fixed stall item / quantity picker / loose stall cell (price tag + buy key) → `Mod110Purchase.quote(flow, cfg, line) — read only, shows what lands where and the price`
- player confirms the purchase → `Mod110Purchase.confirm(flow, cfg, book, ticket, rid); save mod110 before the original service runs`
- save / load (save mod110 with meta) → `Mod110Run.save / restore`
- 宿主需要：buy at once with no quote, version or request id; the host must call Mod110Purchase.quote then confirm（GameFlow.buy_listed / buy_listed_n / buy_market）
- 宿主需要：has buy_listed only (no buy_market / buy_listed_n); MOD-110 asks market.buy on the host then calls the GameFlow entry（Mod05CampHost）

## 三种买法（报价 = 存档副本上跑原购买逻辑；右 = 原 GameFlow 同一步）

| 买法 | 货 · 价 · 件数 | 报价预算的新件 | 余额 前 → 后 | 原服务后余额 | 存档一样 |
|---|---|---|---|---|---|
| 固定摊单件 | bandage · 5 · 1 | 1 bandage 页0(0,0) | 5000 → 4995（过） | 4995 | true |
| 固定摊按数量 3 | bandage · 5 · 3 | 2 bandage 页0(1,0)，3 bandage 页0(2,0)，4 bandage 页0(3,0) | 4995 → 4980（过） | 4980 | true |
| 散货摊第 0 格 | poison_arrows · 12 · 1 | 5 poison_arrows 页0(4,0) | 4980 → 4968（过） | 4968 | true |

同号重发 t1：`mod110:done`；余额 4968 不变。

## 拒与过期（每行之后余额、仓库、包架、货格都不变，回执本不记）

| 情形 | 结果 | 不变 |
|---|---|---|
| 同一格补上同名货（种子换了） | mod110:stale | true |
| 付费刷新后用旧报价 | mod110:stale | true |
| 报价后余额另减 1 | mod110:stale | true |
| 报价后仓库另进一件 | mod110:stale | true |
| 余额 0 | mod110:refused:[coin_short] | true |
| 关集市后确认 | mod110:off:off | true |
| camp.market = 3（坏值） | mod110:off:invalid | true |
| 没有请求号 | mod110:no_request | true |
| 仓满（又塞了 78 件） | mod110:refused:仓库放不下 | true |

关集市时估价照算：5（= Market.price_of）；关付费换货（camp.barter）时报价：`过`。

## 中断与读回重试

| 步 | 结果 | 余额 | 与原服务买一次同 |
|---|---|---|---|
| 原服务前断 | mod110:pending | 5000 | — |
| 两轮读回后重试 | 过 | 4995 | true |
| 原服务落账后、写结论前断 | mod110:pending | 4990 | true |
| 读回重试 | 过（补回执 true） | 4990 | true |
| 原服务前断、其间余额另加 9 再重试 | mod110:check | 4999 | — |
| 同一单子换号 i4 新报价 | mod110:held | 4999 | — |
| 开发工具裁决 i3 没写（过）后 i4 | 过 | 4994 | true |
