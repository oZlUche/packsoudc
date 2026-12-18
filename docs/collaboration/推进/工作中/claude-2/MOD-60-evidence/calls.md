# MOD-60 调用点与接线

| 调用 | 位置 | 说明 |
|---|---|---|
| `Mod60EscapeLedger.open(cfg30, keys26, {role, seed, run})` | core/run/mod_60/mod60_escape_ledger.gd | 演练到敌人面前，账本 fresh + enter 同一遭遇 |
| `check()` | 同上 | 位置（敌人与遭遇号）、阶段、已偷数与格数、余次、角色；不一致 = `mod60:mismatch:<项>` |
| `rows()` / `row(id)` | 同上 | Mod48EscapeMenu.rows() 再叠账本 why_not；不一致时每行都拒 |
| `ticket(id)` | 同上 | 48 凭据 + enc60、ver、lreq（`m60|<run>|<48 请求号>`） |
| `submit(t, write_ok)` | 同上 | 回执重放 → 核对 → 版本 → 账本 why_not → 48 副本 submit → 账本 request 一次 → attempt；成功才换上副本并照账本回写演练余次 |
| `settle()` | 同上 | 当前遭遇结清一次（普通逃跑与迎战走 48，趁乱走 MOD-26） |
| `steal / take / took_only / tidied / drop` | 同上 | 另路：账本与演练一起走 |
| `to_dict / from_dict(d, cfg30, keys26)` | 同上 | 账本 to_text / from_text + 48 存读 + 回执；读回可换键 |

正式接线（一线后接）：宿主在固定战点打开选单时用同一趟账本建本层；提交与结清都只走本层；存档存 to_dict。
