# MOD-55 调用点

| 一步 | 调谁 | 读写 |
|---|---|---|
| 背包与账本 | `Mod55PackFeint` 状态里只有一份 `s46`（`Mod46LightGrowth`：trial、ledger、trip、hide_card） | — |
| 升级 / 选牌 / 跳过 | `open_up / pick / skip` → `Mod46LightGrowth` → `Mod31Ledger`；战中拒 `mod55:in_fight` | 写账本（战前） |
| 换包 / 换轻 / 换样本 / 换趟 | `toggle / swap_light / switch / new_trip`；战中拒 | 写背包（战前） |
| 持牌 | `held(s)` = {feint, lean = 账本 momentum, hide = s46.hide_card, light = 账本 light_step} | 只读 |
| 趟号 | `trips`：原始字符串 → 首次出现的整数（1 起）；凭据另记 `trip_raw` | 写 trips |
| 方案 | `options / choose`（背包里选，开战沿用）；无 MOD-34 → `mod55:no_feint` | 写 choice |
| 开场预览 | `start_of` → `Mod49Fight.start_of` | 只读 |
| 固定方案 | `ticket / fix` → `Mod49Fight.ticket / fix`（唯一入口）；无 34 → `Mod46LightGrowth.ticket / confirm`（只普通开战） | 写本场 |
| 逐击 | `send` → `Mod49Fight.send`；无 34 → `Mod46LightGrowth.hit` | 写本场 |
| 战中新到升级 | `offer(s, up_id)`：记进 pending（同号一次） | 写 pending |
| 回背包 | `end_fight`：pending → ready_ups，场次 +1 | — |

重放：`tools/mod_55_pack_feint.gd --table`（固定输入，T22 事件 + E 取样 44 / 45）。
