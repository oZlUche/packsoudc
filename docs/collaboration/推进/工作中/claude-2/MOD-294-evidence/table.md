# MOD-294 赐福替换逐位对照表

命令：`godot --headless --path . --script res://tools/mod_294_bless_explain.gd -- --table`（退出 0）。真物品库（含赐福版、独一物）+ 真信仰表；样例按 id 文本排序取第一件：多神可换 armor_piercer、单神可换 amethyst_geode、无变体 ale、已赐福 amethyst_geode_nature、独一物 bengshan、背包 bag_leather、不存在 no_such_item_294。每组的「= 原函数」= 同种子 Blessings.substitute 的结果、顺序、件数、之后的下一个随机值都一样。

| 组 | 信仰 | 概率% | 位 | 原物品 | 判断 | 来源 | 候选 | 掷值 | 结果 | 换后 | = 原函数 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 混合 · 未奉 · 必中 | 未奉 | 100 | 0 | armor_piercer | 可换 | idle | brute,sun | 0.330 | 中 → sun | armor_piercer_sun | 是 |
| 混合 · 未奉 · 必中 | 未奉 | 100 | 1 | amethyst_geode | 可换 | idle | nature | 0.669 | 中 → nature | amethyst_geode_nature | 是 |
| 混合 · 未奉 · 必中 | 未奉 | 100 | 2 | ale | no_variant | idle | — | — | 不换 | ale | 是 |
| 混合 · 未奉 · 必中 | 未奉 | 100 | 3 | amethyst_geode_nature | faith_item | none | — | — | 不换 | amethyst_geode_nature | 是 |
| 混合 · 未奉 · 必中 | 未奉 | 100 | 4 | bengshan | unique | none | — | — | 不换 | bengshan | 是 |
| 混合 · 未奉 · 必中 | 未奉 | 100 | 5 | bag_leather | bag | none | — | — | 不换 | bag_leather | 是 |
| 混合 · 未奉 · 必中 | 未奉 | 100 | 6 | armor_piercer | 可换 | idle | brute,sun | 0.790 | 中 → sun | armor_piercer_sun | 是 |
| 混合 · 未奉 · 必中 | 未奉 | 100 | 7 | no_such_item_294 | not_found | none | — | — | 不换 | no_such_item_294 | 是 |
| 混合 · 未奉 · 一半 | 未奉 | 50 | 0 | armor_piercer | 可换 | idle | brute,sun | 0.703 | 不换 | armor_piercer | 是 |
| 混合 · 未奉 · 一半 | 未奉 | 50 | 1 | amethyst_geode | 可换 | idle | nature | 0.519 | 不换 | amethyst_geode | 是 |
| 混合 · 未奉 · 一半 | 未奉 | 50 | 2 | ale | no_variant | idle | — | — | 不换 | ale | 是 |
| 混合 · 未奉 · 一半 | 未奉 | 50 | 3 | amethyst_geode_nature | faith_item | none | — | — | 不换 | amethyst_geode_nature | 是 |
| 混合 · 未奉 · 一半 | 未奉 | 50 | 4 | bengshan | unique | none | — | — | 不换 | bengshan | 是 |
| 混合 · 未奉 · 一半 | 未奉 | 50 | 5 | bag_leather | bag | none | — | — | 不换 | bag_leather | 是 |
| 混合 · 未奉 · 一半 | 未奉 | 50 | 6 | armor_piercer | 可换 | idle | brute,sun | 0.213 | 中 → brute | armor_piercer_brute | 是 |
| 混合 · 未奉 · 一半 | 未奉 | 50 | 7 | no_such_item_294 | not_found | none | — | — | 不换 | no_such_item_294 | 是 |
| 混合 · 未奉 · 不中 | 未奉 | 0 | 0 | armor_piercer | 可换 | idle | brute,sun | 0.499 | 不换 | armor_piercer | 是 |
| 混合 · 未奉 · 不中 | 未奉 | 0 | 1 | amethyst_geode | 可换 | idle | nature | 0.715 | 不换 | amethyst_geode | 是 |
| 混合 · 未奉 · 不中 | 未奉 | 0 | 2 | ale | no_variant | idle | — | — | 不换 | ale | 是 |
| 混合 · 未奉 · 不中 | 未奉 | 0 | 3 | amethyst_geode_nature | faith_item | none | — | — | 不换 | amethyst_geode_nature | 是 |
| 混合 · 未奉 · 不中 | 未奉 | 0 | 4 | bengshan | unique | none | — | — | 不换 | bengshan | 是 |
| 混合 · 未奉 · 不中 | 未奉 | 0 | 5 | bag_leather | bag | none | — | — | 不换 | bag_leather | 是 |
| 混合 · 未奉 · 不中 | 未奉 | 0 | 6 | armor_piercer | 可换 | idle | brute,sun | 0.337 | 不换 | armor_piercer | 是 |
| 混合 · 未奉 · 不中 | 未奉 | 0 | 7 | no_such_item_294 | not_found | none | — | — | 不换 | no_such_item_294 | 是 |
| 短单 · 已奉 · 必中 | brute | 100 | 0 | armor_piercer | 可换 | active | brute | 0.900 | 中 → brute | armor_piercer_brute | 是 |
| 短单 · 已奉 · 必中 | brute | 100 | 1 | amethyst_geode | no_variant | active | — | — | 不换 | amethyst_geode | 是 |
| 短单 · 已奉 · 必中 | brute | 100 | 2 | ale | no_variant | active | — | — | 不换 | ale | 是 |
| 短单 · 已奉 · 必中 | brute | 100 | 3 | armor_piercer | 可换 | active | brute | 0.283 | 中 → brute | armor_piercer_brute | 是 |
| 短单 · 已奉 · 不中 | brute | 0 | 0 | armor_piercer | 可换 | active | brute | 0.561 | 不换 | armor_piercer | 是 |
| 短单 · 已奉 · 不中 | brute | 0 | 1 | amethyst_geode | no_variant | active | — | — | 不换 | amethyst_geode | 是 |
| 短单 · 已奉 · 不中 | brute | 0 | 2 | ale | no_variant | active | — | — | 不换 | ale | 是 |
| 短单 · 已奉 · 不中 | brute | 0 | 3 | armor_piercer | 可换 | active | brute | 0.835 | 不换 | armor_piercer | 是 |
| 短单 · 已奉末位 · 一半 | sun | 50 | 0 | armor_piercer | 可换 | active | sun | 0.909 | 不换 | armor_piercer | 是 |
| 短单 · 已奉末位 · 一半 | sun | 50 | 1 | amethyst_geode | no_variant | active | — | — | 不换 | amethyst_geode | 是 |
| 短单 · 已奉末位 · 一半 | sun | 50 | 2 | ale | no_variant | active | — | — | 不换 | ale | 是 |
| 短单 · 已奉末位 · 一半 | sun | 50 | 3 | armor_piercer | 可换 | active | sun | 0.982 | 不换 | armor_piercer | 是 |

隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变 · 对原函数 一致
