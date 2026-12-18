# MOD-267 对照表

`godot --headless --path . --script res://tools/mod_267_fusion_verdict.gd -- --table`（Godot 4.7.1，退出 0）

| 两件 | 当前信仰 | 原解析 | 结论码 | 成品 | 留 | 丢 | 依据 | 警告 | 换左右一样 |
|---|---|---|---|---|---|---|---|---|---|
| knife + knife | — | ready · twin_blades | ready | twin_blades | — | — | none | — | 是 |
| knife_brute + knife | — | ready · twin_blades_brute | ready | twin_blades_brute | brute | — | single | — | 是 |
| knife_brute + knife_brute | — | ready · twin_blades_brute | ready | twin_blades_brute | brute | — | single | — | 是 |
| cleaver_brute + beast_fang_nature | — | ready · bloodletter_brute | ready | bloodletter_brute | brute | nature | price | faith_dropped | 是 |
| cleaver_brute + beast_fang_nature | earth | ready · bloodletter_brute | ready | bloodletter_brute | brute | nature | price | faith_dropped | 是 |
| cleaver_brute + beast_fang_nature | brute | ready · bloodletter_brute | ready | bloodletter_brute | brute | nature | active_faith | faith_dropped | 是 |
| cleaver_brute + beast_fang_nature | nature | ready · bloodletter | ready | bloodletter | nature | brute | active_faith | faith_dropped, blessing_lost | 是 |
| shortbow + antler_nature | — | ready · horn_bow | ready | horn_bow | nature | — | single | blessing_lost | 是 |
| knife_brute + knife_sun | brute | unavailable · — · forbidden_pending | forbidden_pending | — | — | — | none | — | 是 |
| knife + smoked_fish | — | （空） | no_recipe | — | — | — | none | — | 是 |

| 构造 | 原解析 | 结论码 |
|---|---|---|
| 配方成品改成库里没有的 id | invalid · — · output_missing | output_missing |
| 神表给空（赐福匕首查不到来源神） | invalid · — · faith_unknown | faith_unknown |
| 少一件 | （空） | no_item |

| 预览后改信（棋盘上蛮神切肉刀 + 自然神兽牙） | 预览 | 确认时 | 变了的项 |
|---|---|---|---|
| 蛮神 → 自然神 | bloodletter_brute（留 brute） | bloodletter（留 nature） | sig, output_id, kept_faith, dropped_faith, warnings |

道具库 892 条 → 892 条；局内记下的配方 0 条。

隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变 · 对原解析 一致
