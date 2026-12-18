# MOD-195 调用

- `Mod195PresetPay.new(flow)`：对象记着请求号 → 出发回执。
- `quote(chapter, preset, carry_funds = 0, extra_value = 0) -> {ok, why, ticket, missing, funds, tickets}`：
  - `ticket` 绑 `chapter / preset / kind（free、paid、advanced、self）/ items（清单摘要）/ price（原 preset_price）/ ticket（券种）/ value（原 preset_value）/ cash（付完后封顶的带入现金）/ extra_value（从仓库带的价值）`。
  - 拒绝：不在这一章的列表 `mod195:not_listed`；收费预设清单里有查不到的件 `mod195:missing_def`（`missing` 列出）；高级缺券 `mod195:no_ticket`；钱不够 `mod195:short_funds`。
  - 免费与自备：价钱 0、不用券，照原路。
- `confirm(chapter, preset, ticket, args, req) -> {ok, why, run, receipt, diff, replayed}`：
  - 同一请求号：重放回执，不再出发。另有一局还没结束：`mod195:busy`。
  - 重报一次，`ticket` 的绑定键有不同 → `mod195:stale`，`diff` 列出（同价换品看 `items`，调价看 `price`）。
  - 对上了才按报价调原 `GameFlow.begin`（价钱、券种、带入值、现金都取报价里的）。begin 没成：`mod195:begin_failed`，回执里扣款与用券都是 0。
  - 回执 `{paid, tickets_spent, cash, value, kit_ok}` 按出发前后实测：付给军需官的钱、用掉的券、局内钱包、倒计时拿到的带入值、预设的件是否都在局里。
- `matches(ticket, receipt)`：回执对不对得上报价。
- 不改：原 `begin`、计时、战利品发券、券不退。
