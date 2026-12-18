# MOD-141 调用

- `Mod141ShopRestock.new(shop: ShopSession, cfg := {})`：`cfg["shop.refresh"]` 默认开。`bind(shop)` 换接新店，回执照旧。
- `why() -> String`：空 = 能换。顺序：开关 `mod141:off` → 店没开 `mod141:shop` → 没次数 `mod141:locked` → 次数用完 `mod141:used` → 交易盘有物或有钱 `mod141:table` → 钱不够 `mod141:poor`（后四条同原 `refresh_reason`）。
- `quote() -> {ok, why, ticket, left, balance}`：只读，不调 `_fill`、不动随机数。凭据 `node / seed / seq`（已刷几次）`/ price / stock`（可换的货 `[uid, 道具, x, y, 朝向]`）`/ keep`（卖入物、包、金银，同格式）`/ purse`。
- `confirm(ticket, req)`：回执重放（同号异凭据 `mod141:req`）→ 开关 → 店 → 点与种子 `mod141:node` → 序次 `mod141:seq` → `why()` → 凭据一致 `mod141:stale` → 调一次原 `ShopSession.refresh`。
  - 成功核对：只扣一次 `refresh_price`、`refreshed` +1、留着的货原位原朝向、钱袋不动、原来的可换货全换掉、`node.content.shop.refreshed` 写入、`restocked` 通知一次。
  - 失败（摆不出新货）：`mod141:empty`，核对不扣钱、不记次数、原货原位原朝向、无通知。
  - 结果对不上回 `mod141:diff`（照实回报）。成交与 `empty` 都记回执；前置拒绝不记。
- `snapshot()` / `after_reopen(before, new_shop) -> {ok, diff}`：关店前快照（点、刷新数、两类货位、钱袋）对照重开后的新店（原 `NodeEvents.reopen_shop` → `_open_shop` 从节点内容读回）。
- `to_dict / from_dict`：开关与回执（存读后整数归一）。
- 不碰：交易盘成交（`deal`）、营地集市、界面。
