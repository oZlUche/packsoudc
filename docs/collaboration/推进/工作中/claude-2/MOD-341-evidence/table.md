# MOD-341 对照表

`godot --headless --path . --script res://tools/mod_341_recipe_reach.gd -- --table`（退出 0）。「原结论」= `MaterialSupplyAudit.audit` 那一格的 status；「新档 / 全开」= 本卡追踪：拿得到给第一条链（`件(渠道)` 是外部来源，`件[配方]` 是配方做出），拿不到给阻断原因（逐层往下）。


## 最小互依组合

### 没有外部种子

| 配方 / 格 | 原结论 | 渠道 | 新档 | 全开 | 对 |
|---|---|---|---|---|---|
| smelt/id:t_ore | thin | search | t_ore(search@c) | t_ore(search@c) | 是 |
| loop/id:t_loop | no_source | — | loop[t_loop > t_loop] | loop[t_loop > t_loop] | 是 |
| up/id:t_sword | thin | shop | t_sword(shop@c) | t_sword(shop@c) | 是 |
| up/metal | ok | chest,derived | t_ore(search@c) → t_ingot[smelt] | t_ore(search@c) → t_ingot[smelt] | 是 |
| relic/id:t_blade | thin | derived | t_sword(shop@c) → t_ore(search@c) → t_ingot[smelt] → t_blade[up] | t_sword(shop@c) → t_ore(search@c) → t_ingot[smelt] → t_blade[up] | 是 |
| relic/metal | gated | chest | locked(ach_t) | t_rare(chest@c) | 是 |
| ab/id:t_b | no_source | — | loop[t_b > t_a > t_b] | loop[t_b > t_a > t_b] | 是 |
| ba/id:t_a | no_source | — | loop[t_a > t_b > t_a] | loop[t_a > t_b > t_a] | 是 |
| orphan/id:t_orphan | no_source | — | no_source | no_source | 是 |
| none/cloth | no_item | — | no_item | no_item | 是 |

追踪集合 = 原 reachable：是。

### t_a 有外部来源（打破 a、b 的环）

| 配方 / 格 | 原结论 | 渠道 | 新档 | 全开 | 对 |
|---|---|---|---|---|---|
| smelt/id:t_ore | thin | search | t_ore(search@c) | t_ore(search@c) | 是 |
| loop/id:t_loop | no_source | — | loop[t_loop > t_loop] | loop[t_loop > t_loop] | 是 |
| up/id:t_sword | thin | shop | t_sword(shop@c) | t_sword(shop@c) | 是 |
| up/metal | ok | chest,derived | t_ore(search@c) → t_ingot[smelt] | t_ore(search@c) → t_ingot[smelt] | 是 |
| relic/id:t_blade | thin | derived | t_sword(shop@c) → t_ore(search@c) → t_ingot[smelt] → t_blade[up] | t_sword(shop@c) → t_ore(search@c) → t_ingot[smelt] → t_blade[up] | 是 |
| relic/metal | gated | chest | locked(ach_t) | t_rare(chest@c) | 是 |
| ab/id:t_b | thin | derived | t_a(node:grove@c) → t_b[ba] | t_a(node:grove@c) → t_b[ba] | 是 |
| ba/id:t_a | thin | node | t_a(node:grove@c) | t_a(node:grove@c) | 是 |
| orphan/id:t_orphan | no_source | — | no_source | no_source | 是 |
| none/cloth | no_item | — | no_item | no_item | 是 |

追踪集合 = 原 reachable：是。

### 存在 不等于 凑足件数（配方 pair：矿 ×2 + 金属 ≥ 蓝 ×2 + 金属 ≥ 金 ×1；三种都拿得到）

| 现有 | 够 | 缺 | 用掉 |
|---|---|---|---|
| {"t_ingot":1,"t_ore":1,"t_rare":1} | 否 | id:t_ore 1/2, metal@0 1/2 | {"t_ingot":1,"t_ore":1,"t_rare":1} |
| {"t_ingot":2,"t_ore":3,"t_rare":1} | 是 | — | {"t_ingot":2,"t_ore":2,"t_rare":1} |
| {"t_ore":2,"t_rare":3} | 是 | — | {"t_ore":2,"t_rare":3} |

## 实配方（正式物品库，free_mode + clockwork_hourglass，种子 1..2）

格 91：原结论 {"gated":1,"ok":90}；新档拿得到 90 格，全开 91 格；追踪集合 = 原 reachable：是。

| 配方 | 产物 | 新档 | 全开 |
|---|---|---|---|
| forge_flame_berserker_twin_axes | flame_berserker_twin_axes | fire_gland(chest@clockwork_hourglass,chest@free_mode 等 8 条) → amethyst_pillar(chest@clockwork_hourglass,chest@free_mode 等 9 条) → silver_ingot(chest@clockwork_hourglass,chest@free_mode 等 11 条) → flame_berserker_twin_axes[forge_flame_berserker_twin_axes] | fire_gland(chest@clockwork_hourglass,chest@free_mode 等 8 条) → amethyst_pillar(chest@clockwork_hourglass,chest@free_mode 等 9 条) → silver_ingot(chest@clockwork_hourglass,chest@free_mode 等 11 条) → flame_berserker_twin_axes[forge_flame_berserker_twin_axes] |
| forge_flame_bonesteel_broadsword | flame_bonesteel_broadsword | fire_gland(chest@clockwork_hourglass,chest@free_mode 等 8 条) → amethyst_pillar(chest@clockwork_hourglass,chest@free_mode 等 9 条) → silver_ingot(chest@clockwork_hourglass,chest@free_mode 等 11 条) → flame_bonesteel_broadsword[forge_flame_bonesteel_broadsword] | fire_gland(chest@clockwork_hourglass,chest@free_mode 等 8 条) → amethyst_pillar(chest@clockwork_hourglass,chest@free_mode 等 9 条) → silver_ingot(chest@clockwork_hourglass,chest@free_mode 等 11 条) → flame_bonesteel_broadsword[forge_flame_bonesteel_broadsword] |
| forge_flame_bonesteel_spear | flame_bonesteel_spear | fire_gland(chest@clockwork_hourglass,chest@free_mode 等 8 条) → amethyst_pillar(chest@clockwork_hourglass,chest@free_mode 等 9 条) → silver_ingot(chest@clockwork_hourglass,chest@free_mode 等 11 条) → flame_bonesteel_spear[forge_flame_bonesteel_spear] | fire_gland(chest@clockwork_hourglass,chest@free_mode 等 8 条) → amethyst_pillar(chest@clockwork_hourglass,chest@free_mode 等 9 条) → silver_ingot(chest@clockwork_hourglass,chest@free_mode 等 11 条) → flame_bonesteel_spear[forge_flame_bonesteel_spear] |
| forge_flame_composite_bow | flame_composite_bow | fire_gland(chest@clockwork_hourglass,chest@free_mode 等 8 条) → amethyst_pillar(chest@clockwork_hourglass,chest@free_mode 等 9 条) → beast_claw(chest@clockwork_hourglass,chest@free_mode 等 10 条) → flame_composite_bow[forge_flame_composite_bow] | fire_gland(chest@clockwork_hourglass,chest@free_mode 等 8 条) → amethyst_pillar(chest@clockwork_hourglass,chest@free_mode 等 9 条) → beast_claw(chest@clockwork_hourglass,chest@free_mode 等 10 条) → flame_composite_bow[forge_flame_composite_bow] |
| forge_flame_execution_blade | flame_execution_blade | fire_gland(chest@clockwork_hourglass,chest@free_mode 等 8 条) → amethyst_pillar(chest@clockwork_hourglass,chest@free_mode 等 9 条) → silver_ingot(chest@clockwork_hourglass,chest@free_mode 等 11 条) → flame_execution_blade[forge_flame_execution_blade] | fire_gland(chest@clockwork_hourglass,chest@free_mode 等 8 条) → amethyst_pillar(chest@clockwork_hourglass,chest@free_mode 等 9 条) → silver_ingot(chest@clockwork_hourglass,chest@free_mode 等 11 条) → flame_execution_blade[forge_flame_execution_blade] |
| forge_flame_executioner_axe | flame_executioner_axe | fire_gland(chest@clockwork_hourglass,chest@free_mode 等 8 条) → amethyst_pillar(chest@clockwork_hourglass,chest@free_mode 等 9 条) → silver_ingot(chest@clockwork_hourglass,chest@free_mode 等 11 条) → flame_executioner_axe[forge_flame_executioner_axe] | fire_gland(chest@clockwork_hourglass,chest@free_mode 等 8 条) → amethyst_pillar(chest@clockwork_hourglass,chest@free_mode 等 9 条) → silver_ingot(chest@clockwork_hourglass,chest@free_mode 等 11 条) → flame_executioner_axe[forge_flame_executioner_axe] |
| forge_imperial_sword | imperial_sword | missing → smith:forge_imperial_sword → metal@0 → locked(ach_boss) | pale_shard(chest@clockwork_hourglass,chest@free_mode 等 3 条) → gilded_goblet(chest@clockwork_hourglass,chest@free_mode 等 11 条) → imperial_sword[forge_imperial_sword] |
| smith_grand_magus_staff / staffcraft | grand_magus_staff | grand_magus_staff(chest@clockwork_hourglass,chest@free_mode 等 7 条) | grand_magus_staff(chest@clockwork_hourglass,chest@free_mode 等 7 条) |
| smith_mage_staff / staffcraft | mage_staff | mage_staff(chest@clockwork_hourglass,chest@free_mode 等 8 条) | mage_staff(chest@clockwork_hourglass,chest@free_mode 等 8 条) |
| smith_magic_staff / staffcraft | magic_staff | magic_staff(chest@clockwork_hourglass,chest@free_mode 等 9 条) | magic_staff(chest@clockwork_hourglass,chest@free_mode 等 9 条) |
| smith_magus_staff / staffcraft | magus_staff | magus_staff(chest@clockwork_hourglass,chest@free_mode 等 7 条) | magus_staff(chest@clockwork_hourglass,chest@free_mode 等 7 条) |
| smith_mithril_ingot / mithril_smelting | mithril_ingot | mithril_ingot(chest@clockwork_hourglass,chest@free_mode 等 7 条) | mithril_ingot(chest@clockwork_hourglass,chest@free_mode 等 7 条) |
| smith_mithril_sword / mithril_smelting | mithril_sword | locked(ach_extract_3) → smith:smith_mithril_sword mithril_smelting | mithril_sword(chest@clockwork_hourglass,chest@free_mode 等 8 条) |

（只列前 6 张两口径都拿得到、不要科技的配方，其余拿不到或要科技的全列。）

隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变 · 各行结论 合预期
