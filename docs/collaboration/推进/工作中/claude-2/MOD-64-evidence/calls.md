# MOD-64 调用点与接线

| 调用 | 说明 |
|---|---|
| `Mod64SearchGear.config(raw, dev)` | 一份原始配置 → {c43 (Mod43Config), c35 (Mod35Config 或 null)}；缺 35 修正键原因 `mod64:mod35_absent` |
| `fresh(save, cards, opts)` | Mod43Desk.fresh + risk {searches} |
| `look(st, cfg)` | Mod43Desk.look + 遇敌率（Mod35Risk.preview，只读）+ 三组实例（本章查过 / 在身 / 在身未加工）+ 报价戳 |
| `intent / submit / act / fight` | 原样交 Mod43Desk（查槽、鉴定、换装、开战）；本层不另调 check |
| `risk(st, cfg, k)` | Mod35Risk.preview；缺 35 = 基础率 |
| `quote(st, cfg)` | {sid = 存档:趟种子:章:本章搜索号, k, pct, stamp}；只读，不取掷点 |
| `confirm(st, cfg, q, roll)` | 同 sid 已结算 → 原结果；戳变 → `mod64:stale` + 新报价、不写；否则 Mod35Risk.settle 一次（缺 35 自记基础率） |
| `roll_of(sid)` | 宿主不给掷点时按 sid 取 |
| `to_dict / from_dict / round_trip` | 演练、开战锁定、搜索结算一起存读 |

正式接线（一线后接）：搜索宿主在普通搜索前调 quote，确认时 confirm；装备页继续走 Mod43Desk 意图；存档存 to_dict。
