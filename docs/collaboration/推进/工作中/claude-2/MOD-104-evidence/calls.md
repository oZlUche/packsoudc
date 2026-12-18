# MOD-104 调用

- `Mod104ForgeQuote.new(host: Mod05CampHost)`
- `preview(id, dust = {}, picks = {}) -> {ok, why, ticket, auto}`：先过 `host.ask("smithy.forge")`（锻造键 + 铁匠铺资格），再过原 `Smithy.can_forge`（缺料、尘、钱、仓位，拒因是原服务那句话）。不给 picks = 原【填满】`Smithy.fill_picks` 自动选材；给了 = 手选，必须 `Smithy.picks_ok`（件数、合格、一件只顶一行），否则 `mod104:picks`。只读，不动存档。
- 凭据：`recipe / output / picks（键 → 升序 UID）/ items（UID → [种类, 品质]）/ dust（键 → 件数）/ fee / dust_cost / smithy / smithy_open`。
- `confirm(ticket, req) -> {ok, why, made, removed, spent, dust_spent, saved, replay}`：
  1. 请求号已成交：凭据一致 → 回原结果（`replay`），未写盘的只重试 `save_meta`，不再造；凭据不同 → `mod104:req`；
  2. 开关 / 设施不过 → `mod05:<why>`；
  3. 选中件有不在仓库的 → `mod104:gone`（同名新件不自动顶上）；现状与凭据任一项不同 → `mod104:stale`；
  4. 原 `Smithy.can_forge` 不过 → 原服务那句话；
  5. 存档副本（`MetaState.from_dict(to_dict())`）上调一次原 `Smithy.forge` 得出应有的去件、扣钱、扣尘与产物 UID；
  6. 调一次真实 `host.forge(id, dust, picks)`（原 `GameFlow.forge`：`Smithy.forge` + 委托记账 + `save_meta`），核对与副本一致、去件 = 凭据 picks，再 `save_meta` 一次取写盘结果。
- `to_dict / from_dict`：成交回执（存读后整数归一）。
- 拒绝不记请求号：同一请求号重新预览后可再提交。
