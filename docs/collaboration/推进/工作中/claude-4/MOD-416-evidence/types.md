# MOD-416 通用构件注册类型与实例反查

登记 224 项；无基类指向的表：无

## 可选类型

| 基类 | 表 | 数量 | 同一批 | 原顺序 = 字母序 | 重名 | 原顺序前 4 个 |
| --- | --- | --- | --- | --- | --- | --- |
| Trigger | trigger | 11 | 是 | 否 | 无 | on_overtime, on_status_removed, on_status_applied, on_before_damage |
| Cadence | cadence | 3 | 是 | 否 | 无 | cooldown, cycle, always |
| Cost | cost | 9 | 是 | 否 | 无 | axis_cost, axis_condition, resource_condition, status_condition |
| CombatEffect | effect | 15 | 是 | 否 | 无 | grant_aegis, guard_status, fire_loaded, convert_damage_type |
| LootEffect | loot_effect | 4 | 是 | 否 | 无 | drop_owned_chance, category_bias, extra_rolls, rarity_bias |
| RunEffect | run_effect | 25 | 是 | 否 | 无 | shop_refresh, tag_weight_mult, tag_mods, ransom |
| BeltEffect | belt_effect | 4 | 是 | 是 | 无 | earth_camp, earth_walk, mend_vitality, smoke_escape |
| Effect | effect, loot_effect, run_effect | 44 | 是 | 否 | 无 | shop_refresh, tag_weight_mult, tag_mods, ransom |
| EventCondition | event_condition | 24 | 是 | 否 | 无 | ammo_to_refill, recipe_ready, vitality_not_full, skill_ready |
| EventOutcome | event_outcome | 36 | 是 | 否 | 无 | set_flag, refill_ammo, give_pool_item, jimie_ascend |
| RunModule | run_module | 12 | 是 | 否 | 无 | honor, belt, buff, altar |
| RunMechanic | run_mechanic | 12 | 是 | 否 | 无 | honor, belt, buff, altar |
| HunterBehavior | hunter_behavior | 5 | 是 | 否 | 无 | patrol, ambush, wander, flee |
| HunterLossOutcome | hunter_loss | 7 | 是 | 否 | 无 | expel, expel_and_guard, retreat, vanish |
| HunterLossPick | hunter_loss_pick | 2 | 是 | 否 | 无 | random, fixed |
| ErosionEffect | erosion_effect | 4 | 是 | 否 | 无 | drain_money, item_layer, damage_item, spend_vitality |
| RunSkill | run_skill | 5 | 是 | 否 | 无 | second_wind, slip, evade, assault |
| FaithDeed | faith_deed | 17 | 是 | 否 | 无 | mechanic, first_place, distinct_items_fired, item_acquired |
| FaithPerk | faith_perk | 22 | 是 | 否 | 无 | nature_cycle, nature_regrowth, sun_cycle, brute_rage |
| TechEffect | tech_effect | 7 | 是 | 否 | 无 | tech_board_size, tech_recipes, tech_facility, tech_belt_grant |

## 逐项问题

- 原 make 造出来不是该基类：run_mechanic:safe, run_mechanic:node_storage, run_mechanic:countdown, run_mechanic:crafting, run_mechanic:altar, run_mechanic:buff, run_mechanic:belt, run_mechanic:wear, run_mechanic:growth, run_mechanic:honor
- 反查写回名回不去：无
- 同一脚本登记在多张表（反查歧义）：run_module:erosion, run_module:hunters, run_module:safe, run_module:node_storage, run_module:countdown, run_module:crafting, run_module:altar, run_module:buff, run_module:belt, run_module:wear, run_module:growth, run_module:honor, run_mechanic:erosion, run_mechanic:hunters, run_mechanic:safe, run_mechanic:node_storage, run_mechanic:countdown, run_mechanic:crafting, run_mechanic:altar, run_mechanic:buff, run_mechanic:belt, run_mechanic:wear, run_mechanic:growth, run_mechanic:honor
- 默认值共用 / 串改：无

## 边界

| 调用 | 结果 |
| --- | --- |
| `make(Effect, rarity_bias)` | RarityBias（基类链 RarityBias → LootEffect → Effect） |
| `make(CombatEffect, rarity_bias)` | （空） |
| `make(Trigger, cycle)` | （空） |
| `make(Trigger, "")` | （空） |
| `make(Trigger, mod416_none)` | （空） |
| `make(ItemDef, mod416_any)` | ItemDef（基类链 ItemDef） |
| `make(RunMechanic, safe)` | SafeModule（基类链 SafeModule → RunModule） |
| `registry_name_of(ItemDef.new())` | ItemDef |
| `registry_name_of(null)` | （） |

## 类型化数组（原 empty_like 重建）

- mods → StatModifier：重建一致
- effects → ErosionEffect：重建一致
- recipes → RecipeDef：重建一致
- passive → Effect：重建一致
- rules → AbilityRule：重建一致
