# MOD-97 调用

- `Mod97ArrowQuote.new(host: Mod05CampHost)`
- `quote(uid) -> {ok, why, cost, ticket, enough}`：先过 `host.arrow_quote`（`fletch.quote`：补箭键 + 铁匠铺资格），凭据 = `uid / def / left / max / unit / cost / fletch / smithy_open`。不扣钱；钱不够照报，`enough = false`。
- `confirm(uid, ticket, req) -> {ok, why, paid, replay, fresh}`：
  1. 请求号已成交：凭据与 UID 一致 → 回原结果（`replay`），否则 `mod97:req`；
  2. `host.ask("fletch.refill")` 不过 → `mod05:<why>`；
  3. UID 与凭据不符 → `mod97:other`；仓库没这捆 → `mod97:gone`；
  4. 现状与凭据任一项不同 → `mod97:stale` + `fresh` 新报价（已满则 `mod97:full`）；
  5. 余额 < 报价 → `mod97:funds`；
  6. 调一次 `host.refill_arrows(uid)`（原 `GameFlow.refill_arrows` → `Fletching.refill` + `save_meta`），核实扣 = 报价、这捆补满，记请求号。
- `to_dict / from_dict`：成交回执（存读后整数归一）。
- 拒绝一律不记请求号：同一请求号拿新报价或补足余额后可以再提交。
