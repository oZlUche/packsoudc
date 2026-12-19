# MOD-402 调用点（只读）

| 函数 | 调用处（26 处） | 用法 |
|---|---|---|
| `UiText.count(n, unit)` | 仓库件数 / 页数、`records.col_steps`、`unit.item`、`unit.page` | `t(key_for(unit, n)) % n`：模板必须恰好一个整数占位 |
| `UiText.key_for(key, n)` | `ledger.items`、`ledger.items_safe`、`records.ledger`、设置页 spec 表 | 只拿键，调用方自己 `%` 填多个参数 |
| `UiText.tn(key, n)` | `altar.offer_line`、`altar.preview`、`enemy.summary`、`log.offered`、`map.row_items`、`meta.sell_skip_fav`、`node.stash`、`repair.*`、`safe.title_count`、`setup.ground_count`、`tip.battle_data`、`tip.cycle_slots(_ammo)` | 取模板，调用方 `%` 填值 |
| `UiText.pick(entry, fallback)` | `t()` 与所有 `{zh, en}` 小表 | 当前语言 → zh → fallback；空串照取，不回退 |
| `UiText.lang` | 主菜单切换、`UiText.apply(settings)` | 静态变量；本卡只在子进程 `tools/mod_402_probe.gd` 里改 |

子进程：`godot --headless --path . --script res://tools/mod_402_probe.gd -- zh,en,fr,zh`，结果一行 `MOD402:<十六进制 UTF-8 JSON>`（不受管道编码影响）。
