# MOD-122 调用

- `Mod122ArrowBatch.new(host: Mod05CampHost)`
- `facts()`（只读）：按原 `Fletching.bundles` 顺序逐捆 `uid / def / left / max / unit / cost`，再按原 `refill_all` 规则从头累加，第一捆付不起即停，得 `count / spent / left` 与受影响页 `pages`（`warehouse.page_of`），另带 `fletch / smithy_open`。
- `quote() -> {ok, why, ticket}`：先过 `host.ask("fletch.quote")`（补箭键 + 铁匠铺资格）；范围为空 → `mod122:none`（凭据照给）。不扣钱。
- `confirm(ticket, req) -> {ok, why, count, spent, left, filled, pages, replay, fresh}`：
  1. 请求号已成交：凭据一致 → 回原结果（`replay`），否则 `mod122:req`；
  2. `host.ask("fletch.refill")` 不过 → `mod05:<why>`；
  3. 复算 `facts()`，与凭据任一处不同（清单、顺序、单价、范围、开关）→ `mod122:stale` + `fresh` 新报价；范围为空 → `mod122:none`；
  4. 调一次原整单入口 `host.flow.refill_all_arrows()`（`Fletching.refill_all` + `save_meta`；不循环调单捆付款），核对 count / spent / left 与报价一致、余额只少 spent、范围内各捆补满、范围外不动。
- `to_dict / from_dict`：回执（存读后整数归一）。拒绝不记请求号。
- 页通知沿用原 `Fletching._touch`：只有补到的那几页各 `touch()` 一次（测试连 `changed` 核对，第 1 页不响）。
