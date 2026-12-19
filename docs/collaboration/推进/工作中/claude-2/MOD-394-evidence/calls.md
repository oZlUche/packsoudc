# MOD-394 调用点（只读，不执行交易）

| 位置 | 写 / 读 | 用法 |
|---|---|---|
| `core/text/ui_text.gd` `notice.extract_fee`、`act.short`、`market.no_funds`、`smithy.no_funds` 等 | 写 | 整句就是 `[coin_short]` 或 `[coin_short=%d]` |
| `core/text/ui_text.gd` `event.extract_fee_line` | 写 | `\n费用：[coin=%d]` / `\nFee: [coin=%d]` |
| `core/run/node_events.gd:478` | 写 | `node.extract_unaffordable % CoinShort.coin(fee)`：记号夹在括号里 |
| `core/run/action_preview.gd:202/206` | 写 | `"−" + CoinShort.coin(n)`，只在 n > 0 时写 |
| `ui/game/shop_screen.gd:266/578`、`meta_screen.gd:1607`、`warehouse_panel.gd:423`、`ui/widgets/sell_strip.gd:88` | 写 | 句末接 `CoinShort.coin(n)` |
| `ui/widgets/notice_scroll.gd:63–75` | 读 | `has` 或 `has_coin` 就显示 `strip` 后的字；`has` → `amount` 画红币，否则 `coin_amount` 画墨色币 |
| `ui/widgets/tip_button.gd:34–35`、`recipe_scroll.gd:218/222` | 读 | `has` 判「钱不够」把价钱币染红；悬停字用 `strip` |
| `ui/widgets/shop_scale.gd:95–96` | 读 | `coin_amount ≥ 0` 才用 `strip` 后的字 |
| `ui/game/map_screen.gd:518/1508`、`smithy_panel.gd:219` | 读 | 只能写字的地方用 `strip` |
| `ui/widgets/coin_label.gd:63–65` | 读 | 正文里的 `[coin=N]` 换成金币图 |

读的一侧多数只看 `has` / `has_coin`（前缀），再取数；前缀在但不合法时取到 −1，`strip` 也不去掉，纯文本里会露出记号。
