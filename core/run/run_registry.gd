## 一局那一层的构件注册表（101 第 5 刀，从 [EffectRegistry] 拆出来）：类型名 → 脚本路径（架构文档第 10 节）。
##
## 一局的规则、模块与机制、事件的条件与后果、局内技能、信力行为与信仰级效果、猎手、侵蚀都在这里。
## 战斗那一层的（扳机、频率、消耗、战斗效果）在 [EffectRegistry]，战利品的在 [LootRegistry] ——
## **拆开是为了依赖方向**：战斗层不该认识一局的构件。内容管线要的是三张合起来，见 [ContentRegistries]。
##
## 内容管线的关键约束不变：**导入器不认识任何具体构件**，只按这些表解析类型名。
## 新增一种 = 加一个脚本 + 在这里登记一行。
class_name RunRegistry
extends RefCounted

## 一局的规则（059 的 buff 骨架）：体力上限、多搜几次、商店价、幸运。**不依赖扳机，激活即生效。**
const RUN_EFFECTS := {
	&"vitality_max_bonus": "res://core/run/effects/vitality_max_bonus.gd",
	&"god_card": "res://core/run/effects/god_card.gd",     # 388
	&"level_rerolls": "res://core/run/effects/level_rerolls.gd",     # 372
	&"level_removals": "res://core/run/effects/level_removals.gd",     # 372
	&"level_defers": "res://core/run/effects/level_defers.gd",     # TECH-TREE-03【暂缓】
	&"haul_frame": "res://core/run/effects/haul_frame_bonus.gd",     # TECH-TREE-03【驮架】
	&"keep_on_death": "res://core/run/effects/keep_on_death.gd",
	&"extra_searches": "res://core/run/effects/extra_searches.gd",
	&"shop_price_mult": "res://core/run/effects/shop_price_mult.gd",
	&"shop_first_discount": "res://core/run/effects/shop_first_discount.gd",     # TECH-TREE-01【大单】
	&"keep_small": "res://core/run/effects/keep_small.gd",     # TECH-TREE-01【保小钱】
	&"luck_bonus": "res://core/run/effects/luck_bonus.gd",
	&"scout_range": "res://core/run/effects/scout_range.gd",
	&"stealth": "res://core/run/effects/stealth.gd",
	&"flee_bonus": "res://core/run/effects/flee_bonus.gd",
	&"free_losses": "res://core/run/effects/free_losses.gd",
	&"stat_bonus": "res://core/run/effects/stat_bonus.gd",
	&"carry_capacity_bonus": "res://core/run/effects/carry_capacity_bonus.gd",     # 129
	# 136：角色的机制类被动
	&"travel_discount": "res://core/run/effects/travel_discount.gd",
	&"rest_bonus": "res://core/run/effects/rest_bonus.gd",
	&"erosion_resist": "res://core/run/effects/erosion_resist.gd",
	&"battle_reward_mult": "res://core/run/effects/battle_reward_mult.gd",
	&"belt_slots_bonus": "res://core/run/effects/belt_slots_bonus.gd",     # 147
	&"starting_belt": "res://core/run/effects/starting_belt.gd",     # 160 补一
	&"loss_discount": "res://core/run/effects/loss_discount.gd",     # 149：科技「不屈」
	&"ransom": "res://core/run/effects/ransom.gd",     # 256：安德烈乌斯「求饶」
	&"tag_mods": "res://core/run/effects/tag_mods.gd",     # 256：马库斯「操练」（战斗侧）
	&"tag_weight_mult": "res://core/run/effects/tag_weight_mult.gd",     # 256：马库斯「操练」（负重侧）
	&"damage_amp": "res://core/run/effects/damage_amp_bonus.gd",     # 478：独立伤害加成
	&"shop_refresh": "res://core/run/effects/shop_refresh.gd",     # 319：局内商店刷新
}

## 147：随身技能点一下的效果（[BeltUse.effects]；160 补一：挂在 [BeltSkillDef] 上）
const BELT_EFFECTS := {
	&"smoke_escape": "res://core/run/effects/smoke_escape.gd",
	&"mend_vitality": "res://core/run/effects/mend_vitality.gd",
	&"earth_walk": "res://core/run/effects/earth_walk.gd",     # 大地之神【密道】
	&"earth_camp": "res://core/run/effects/earth_camp.gd",     # 大地之神【驻扎】
}

## 一局的机制（069）：难度清单里开的那些
## 101 第 0 刀：一局的模块 —— 本体功能与难度机制同一张表（[RunModule]；[RunMechanic] 是它的子类）
const RUN_MODULES := {
	&"erosion": "res://core/run/mechanics/erosion_mechanic.gd",
	&"hunters": "res://core/run/mechanics/hunter_mechanic.gd",
	&"safe": "res://core/run/modules/safe_module.gd",
	&"node_storage": "res://core/run/modules/node_storage_module.gd",
	&"countdown": "res://core/run/modules/countdown_module.gd",
	&"crafting": "res://core/run/modules/crafting_module.gd",
	&"altar": "res://core/run/modules/altar_module.gd",
	&"buff": "res://core/run/modules/buff_module.gd",
	&"belt": "res://core/run/modules/belt_module.gd",     # 147
	&"wear": "res://core/run/modules/wear_module.gd",     # 148
	&"growth": "res://core/run/modules/growth_module.gd",     # 207
	&"honor": "res://core/run/modules/honor_module.gd",     # 256：军功牌
}

## 事件层（063）：选项的条件（只读）与后果（做一件事或立一面旗）
const EVENT_CONDITIONS := {
	&"commission_ready": "res://core/run/events/conditions/commission_ready.gd",     # 336
	&"entrust_ready": "res://core/run/events/conditions/entrust_ready.gd",     # 287
	&"extract_open": "res://core/run/events/conditions/extract_open.gd",     # 反馈 11-21
	&"has_buff_tag": "res://core/run/events/conditions/has_buff_tag.gd",
	&"has_map_buff": "res://core/run/events/conditions/has_map_buff.gd",
	&"can_afford": "res://core/run/events/conditions/can_afford.gd",
	&"vitality_at_least": "res://core/run/events/conditions/vitality_at_least.gd",
	&"steps_within": "res://core/run/events/conditions/steps_within.gd",
	&"bracket_within": "res://core/run/events/conditions/bracket_within.gd",
	&"erosion_depth_within": "res://core/run/events/conditions/erosion_depth_within.gd",
	&"has_item": "res://core/run/events/conditions/has_item.gd",
	&"node_type_is": "res://core/run/events/conditions/node_type_is.gd",
	&"has_flag": "res://core/run/events/conditions/has_flag.gd",
	&"faith_active": "res://core/run/events/conditions/faith_active.gd",
	&"rest_part_unused": "res://core/run/events/conditions/rest_part_unused.gd",
	&"prayers_left": "res://core/run/events/conditions/prayers_left.gd",     # 372
	&"rescue_ready": "res://core/run/events/conditions/rescue_ready.gd",     # FACTION-01
	&"shelf_ready": "res://core/run/events/conditions/shelf_ready.gd",     # FACTION-04
	&"forge_unused": "res://core/run/events/conditions/forge_unused.gd",     # 194
	&"jimie_ready": "res://core/run/events/conditions/jimie_ready.gd",     # 281
	&"facility_at_least": "res://core/run/events/conditions/facility_at_least.gd",     # 282
	&"owned_nowhere": "res://core/run/events/conditions/owned_nowhere.gd",     # 282
	&"skill_ready": "res://core/run/events/conditions/skill_ready.gd",     # 136
	&"time_left": "res://core/run/events/conditions/time_left.gd",     # MAP06-F
	&"character_is": "res://core/run/events/conditions/character_is.gd",     # EVENT-ROLE-01
	&"vitality_not_full": "res://core/run/events/conditions/vitality_not_full.gd",     # 事件方案 2026-11-11
	&"recipe_ready": "res://core/run/events/conditions/recipe_ready.gd",     # 309：v5.85 体验 E01
	&"ammo_to_refill": "res://core/run/events/conditions/ammo_to_refill.gd",     # 453
}

const EVENT_OUTCOMES := {
	&"commission_act": "res://core/run/events/outcomes/commission_act.gd",     # 336
	&"give_item": "res://core/run/events/outcomes/give_item.gd",
	&"give_random_item": "res://core/run/events/outcomes/give_random_item.gd",
	&"restore_vitality": "res://core/run/events/outcomes/restore_vitality.gd",
	&"spend_vitality": "res://core/run/events/outcomes/spend_vitality.gd",
	&"change_money": "res://core/run/events/outcomes/change_money.gd",
	&"win_money": "res://core/run/events/outcomes/win_money.gd",     # EVENT-ROLE-01
	&"grant_map_buff": "res://core/run/events/outcomes/grant_map_buff.gd",
	&"remove_map_buff": "res://core/run/events/outcomes/remove_map_buff.gd",
	&"start_battle": "res://core/run/events/outcomes/start_battle.gd",
	&"open_search": "res://core/run/events/outcomes/open_search.gd",
	&"open_shop": "res://core/run/events/outcomes/open_shop.gd",
	&"open_stall": "res://core/run/events/outcomes/open_stall.gd",     # NIGHT-01
	&"next_event": "res://core/run/events/outcomes/next_event.gd",
	&"give_pick_item": "res://core/run/events/outcomes/give_pick_item.gd",     # CHAIN-02
	&"mark_next_event": "res://core/run/events/outcomes/mark_next_event.gd",     # CHAIN-01
	&"say": "res://core/run/events/outcomes/say.gd",
	&"hunter_fight": "res://core/run/events/outcomes/hunter_fight.gd",
	&"hunter_flee": "res://core/run/events/outcomes/hunter_flee.gd",
	&"errand_deal": "res://core/run/events/outcomes/errand_deal.gd",     # HUNTER-04
	&"flee_encounter": "res://core/run/events/outcomes/flee_encounter.gd",
	&"teleport": "res://core/run/events/outcomes/teleport.gd",
	&"change_node_type": "res://core/run/events/outcomes/change_node_type.gd",
	&"proceed": "res://core/run/events/outcomes/proceed.gd",
	&"extract": "res://core/run/events/outcomes/extract.gd",
	&"pass_time": "res://core/run/events/outcomes/pass_time.gd",
	&"lose_item": "res://core/run/events/outcomes/lose_item.gd",
	&"set_flag": "res://core/run/events/outcomes/set_flag.gd",
	&"open_altar": "res://core/run/events/outcomes/open_altar.gd",
	&"gain_xp": "res://core/run/events/outcomes/gain_xp.gd",     # 372
	&"altar_pray": "res://core/run/events/outcomes/altar_pray.gd",     # 372
	&"open_forge": "res://core/run/events/outcomes/open_forge.gd",     # 194
	&"open_hands": "res://core/run/events/outcomes/open_hands.gd",     # HANDS-01
	&"later_promise": "res://core/run/events/outcomes/later_promise.gd",     # LATER-01
	&"rescue_give": "res://core/run/events/outcomes/rescue_give.gd",     # FACTION-01
	&"shelf_eat": "res://core/run/events/outcomes/shelf_eat.gd",     # FACTION-04
	&"open_safe": "res://core/run/events/outcomes/open_safe.gd",     # 287
	&"next_event_random": "res://core/run/events/outcomes/next_event_random.gd",
	&"revisit_later": "res://core/run/events/outcomes/revisit_later.gd",     # 作者 2026-10-12：门禁事件的退路
	&"bless_item": "res://core/run/events/outcomes/bless_item.gd",
	&"grant_belt": "res://core/run/events/outcomes/grant_belt.gd",     # 160 补一
	&"jimie_sacrifice": "res://core/run/events/outcomes/jimie_sacrifice.gd",     # 281
	&"jimie_ascend": "res://core/run/events/outcomes/jimie_ascend.gd",     # 281
	&"give_pool_item": "res://core/run/events/outcomes/give_pool_item.gd",     # 事件方案 2026-11-11 §8.4
	&"refill_ammo": "res://core/run/events/outcomes/refill_ammo.gd",     # 453：休息点削箭
	&"change_reputation": "res://core/run/events/outcomes/change_reputation.gd",     # EVENT-MORE-02
	&"take_side": "res://core/run/events/outcomes/take_side.gd",     # DISPUTE-01
	&"fell_pick": "res://core/run/events/outcomes/fell_pick.gd",     # FELL-01
	&"mend_place": "res://core/run/events/outcomes/mend_place.gd",     # TRACE-01
	&"give_trip_item": "res://core/run/events/outcomes/give_trip_item.gd",     # ROLE-EVENT-01
	&"role_event_turn": "res://core/run/events/outcomes/role_event_turn.gd",
	&"give_heavy_item": "res://core/run/events/outcomes/give_heavy_item.gd",     # ROLE-EVENT-01-BRUTUS
	&"give_pool_pick": "res://core/run/events/outcomes/give_pool_pick.gd",     # ROLE-EVENT-01-MARCUS
	&"old_map_turn": "res://core/run/events/outcomes/old_map_turn.gd",     # EVENT-MORE-03
	&"sky_turn": "res://core/run/events/outcomes/sky_turn.gd",     # NIGHT-EVENT-01
	&"open_buckets": "res://core/run/events/outcomes/open_buckets.gd",     # NIGHT-EVENT-01
}

## 局内技能（082）：被动常驻 + 可选的主动一击
const RUN_SKILLS := {
	&"passive": "res://core/run/skills/passive_skill.gd",
	&"assault": "res://core/run/skills/assault_skill.gd",
	&"evade": "res://core/run/skills/evade_skill.gd",
	&"slip": "res://core/run/skills/slip_skill.gd",     # 136
	&"second_wind": "res://core/run/skills/second_wind_skill.gd",     # 136
}

## 信力（082）：信仰指定的行为
const FAITH_DEEDS := {
	&"place_item": "res://core/run/faith/deeds/place_item_deed.gd",
	&"battle": "res://core/run/faith/deeds/battle_deed.gd",
	&"travel": "res://core/run/faith/deeds/travel_deed.gd",
	&"earn_money": "res://core/run/faith/deeds/earn_money_deed.gd",
	&"spend_money": "res://core/run/faith/deeds/spend_money_deed.gd",
	&"explore": "res://core/run/faith/deeds/explore_deed.gd",
	&"event_choice": "res://core/run/faith/deeds/event_choice_deed.gd",
	# 093（作者表）：按量累计的行为
	&"damage": "res://core/run/faith/deeds/damage_deed.gd",
	&"vitality_lost": "res://core/run/faith/deeds/vitality_lost_deed.gd",
	&"item_cycle": "res://core/run/faith/deeds/item_cycle_deed.gd",
	&"heal": "res://core/run/faith/deeds/heal_deed.gd",
	&"item_triggered": "res://core/run/faith/deeds/item_triggered_deed.gd",
	&"enter_node": "res://core/run/faith/deeds/enter_node_deed.gd",
	# 104（作者表）：技巧 / 狩猎的行为
	&"item_acquired": "res://core/run/faith/deeds/item_acquired_deed.gd",
	&"distinct_items_fired": "res://core/run/faith/deeds/distinct_items_fired_deed.gd",
	&"first_place": "res://core/run/faith/deeds/first_place_deed.gd",
	&"mechanic": "res://core/run/faith/deeds/mechanic_deed.gd",     # 信仰重构 C / D：战斗机制真发生了几次
}

## 093：信仰级的效果（写在信仰上、按阶生效）
const FAITH_PERKS := {
	&"stat_mod": "res://core/run/faith/perks/stat_mod_perk.gd",
	&"enchant_weapons": "res://core/run/faith/perks/enchant_weapons_perk.gd",
	&"food_armor": "res://core/run/faith/perks/food_armor_perk.gd",
	&"food_double": "res://core/run/faith/perks/food_double_perk.gd",
	&"altar_sacrifice_hp": "res://core/run/faith/perks/altar_sacrifice_hp_perk.gd",
	&"altar_pray_fire": "res://core/run/faith/perks/altar_pray_fire_perk.gd",
	&"axis_boost": "res://core/run/faith/perks/axis_boost_perk.gd",
	&"altar_food_vitality": "res://core/run/faith/perks/altar_food_vitality_perk.gd",
	&"altar_train_board": "res://core/run/faith/perks/altar_train_board_perk.gd",
	&"altar_reshape_node": "res://core/run/faith/perks/altar_reshape_node_perk.gd",
	&"smite": "res://core/run/faith/perks/smite_perk.gd",
	&"extra_drop_by_node": "res://core/run/faith/perks/extra_drop_by_node_perk.gd",
	&"gift_on_enter": "res://core/run/faith/perks/gift_on_enter_perk.gd",
	&"overtime_regen": "res://core/run/faith/perks/overtime_regen_perk.gd",
	&"altar_bless": "res://core/run/faith/perks/altar_bless_perk.gd",
	&"skill_momentum": "res://core/run/faith/perks/skill_momentum_perk.gd",     # 信仰重构 C
	&"hunt_dismantle": "res://core/run/faith/perks/hunt_dismantle_perk.gd",
	&"earth_heaven": "res://core/run/faith/perks/earth_heaven_perk.gd",     # 大地之神【天地】（11-26）
	&"brute_rage": "res://core/run/faith/perks/brute_rage_perk.gd",     # 信仰重构 D
	&"sun_cycle": "res://core/run/faith/perks/sun_cycle_perk.gd",
	&"nature_regrowth": "res://core/run/faith/perks/nature_regrowth_perk.gd",
	&"nature_cycle": "res://core/run/faith/perks/nature_cycle_perk.gd",     # 388 第 3 批
}

## 猎手（069 / 071）：行动逻辑与战败后果
const HUNTER_BEHAVIORS := {
	&"approach": "res://core/run/hunters/behaviors/approach_behavior.gd",
	&"flee": "res://core/run/hunters/behaviors/flee_behavior.gd",
	&"wander": "res://core/run/hunters/behaviors/wander_behavior.gd",
	&"ambush": "res://core/run/hunters/behaviors/ambush_behavior.gd",
	&"patrol": "res://core/run/hunters/behaviors/patrol_behavior.gd",
}

const HUNTER_LOSSES := {
	&"spend_vitality": "res://core/run/hunters/losses/loss_spend_vitality.gd",
	&"nothing": "res://core/run/hunters/losses/loss_nothing.gd",
	&"kill": "res://core/run/hunters/losses/loss_kill.gd",
	&"vanish": "res://core/run/hunters/losses/loss_vanish.gd",
	&"retreat": "res://core/run/hunters/losses/loss_retreat.gd",
	&"expel_and_guard": "res://core/run/hunters/losses/loss_expel_and_guard.gd",
	&"expel": "res://core/run/hunters/losses/loss_expel.gd",     # 134：驱逐（退回上一步、不驻守）
}

## 134：生成猎手时怎么选战败结果档
const HUNTER_LOSS_PICKS := {
	&"random": "res://core/run/hunters/picks/loss_pick_random.gd",
	&"fixed": "res://core/run/hunters/picks/loss_pick_fixed.gd",
}

## 侵蚀（5.7 / 075）：被侵蚀的点结算时过门的效果
const EROSION_EFFECTS := {
	&"spend_vitality": "res://core/run/erosion/effects/erode_spend_vitality.gd",
	&"damage_item": "res://core/run/erosion/effects/erode_damage_item.gd",
	&"item_layer": "res://core/run/erosion/effects/erode_item_layer.gd",     # 320 A9
	&"drain_money": "res://core/run/erosion/effects/erode_drain_money.gd",
}

## 110：局外科技每升一级做的事（[TechEffect]）。科技本身是局外的，挂在这张「一局之外」的表里是因为三张表里只有这张归 run / meta 一侧
const TECH_EFFECTS := {
	&"warehouse_pages": "res://core/meta/techs/warehouse_pages.gd",
	&"tech_run_buff": "res://core/meta/techs/tech_run_buff.gd",     # 118
	&"tech_safe_size": "res://core/meta/techs/tech_safe_size.gd",     # 118
	&"tech_belt_grant": "res://core/meta/techs/tech_belt_grant.gd",     # 160 补一
	&"tech_facility": "res://core/meta/techs/tech_facility.gd",     # 251
	&"tech_recipes": "res://core/meta/techs/tech_recipes.gd",     # 252
	&"tech_board_size": "res://core/meta/techs/tech_board_size.gd",     # 432
	&"tech_bag_fold": "res://core/meta/techs/tech_bag_fold.gd",     # TECH-FOLD-01
	&"tech_board_stack": "res://core/meta/techs/tech_board_stack.gd",     # STACK-01
	&"tech_bag_tune": "res://core/meta/techs/tech_bag_tune.gd",     # TECH-TUNE-01
	&"tech_run_mode": "res://core/meta/techs/tech_run_mode.gd",     # TECH-TREE-02
	&"tech_rule": "res://core/meta/techs/tech_rule.gd",     # TECH-LAB-01
}


const TABLES := {
	&"run_effect": RUN_EFFECTS,
	&"belt_effect": BELT_EFFECTS,
	&"event_condition": EVENT_CONDITIONS,
	&"event_outcome": EVENT_OUTCOMES,
	&"run_module": RUN_MODULES,
	&"run_mechanic": RUN_MODULES,     # 101：旧键名的别名（DifficultyDef.mechanics 还叫机制）
	&"hunter_behavior": HUNTER_BEHAVIORS,
	&"hunter_loss": HUNTER_LOSSES,
	&"hunter_loss_pick": HUNTER_LOSS_PICKS,
	&"erosion_effect": EROSION_EFFECTS,
	&"tech_effect": TECH_EFFECTS,
	&"run_skill": RUN_SKILLS,
	&"faith_deed": FAITH_DEEDS,
	&"faith_perk": FAITH_PERKS,
}


static func instantiate(kind: StringName, type_name: StringName) -> Resource:
	return RegistryLookup.instantiate(TABLES, kind, type_name)


static func has_type(kind: StringName, type_name: StringName) -> bool:
	return RegistryLookup.has_type(TABLES, kind, type_name)


static func type_names(kind: StringName) -> Array:
	return RegistryLookup.type_names(TABLES, kind)
