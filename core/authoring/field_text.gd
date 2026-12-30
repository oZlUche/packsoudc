## 编辑器里字段 / 类型 / 枚举值的**显示文字**（091，作者定：中文模式下界面写中文，字段名与变量名一律不改；每个属性有悬浮说明）。
##
## 三层，都只管「怎么显示」：
## 1. **标签** [method label]：字段名 → 短中文（`rarity` → 稀有度）。查 `类名.字段` 再查 `字段`，没有就原样显示字段名。英文模式直接显示字段名。
## 2. **说明** [method help]：从脚本源码里**读 `@export` 上面的 `##` 注释**（代码里本来就写着每个字段是什么），不另抄一份 —— 注释改了说明跟着改。
##    读不到源码（导出包剥了源码）就退回标签。结果按脚本缓存。
## 3. **类型 / 枚举 / 类名** [method type_label] / [method enum_label] / [method class_label]：注册表名（`say` → 说一句）、枚举值（`SELF` → 自己）、类名（`AbilityRule` → 规则）。
##
## [PropertyForm] 用它画每一行；别的编辑器要写字段名也走这里
class_name FieldText
extends RefCounted

## 字段名 → 中文。`类名.字段` 优先（同名字段在别的类里意思不同时用）
const LABELS := {
	"id": "id", "display_name": "名字", "display_names": "别的语言的名字", "description": "说明", "descriptions": "别的语言的说明",
	"title": "标题", "titles": "别的语言的标题", "text": "正文", "texts": "别的语言的正文", "label": "选项文字", "labels": "别的语言的选项文字", "hint_when_hidden": "没过时说一句", "hints_when_hidden": "没过时说一句（别的语言）",
	"image": "配图", "tags": "标签", "tag": "标签", "order": "先后", "hidden": "隐藏", "note": "备注", "tip": "弹词条", "internal": "内部标签", "icon": "图标", "category": "大类", "has_blurb": "有专属解说", "blurb": "解说", "blurbs": "解说（别的语言）",
	"amount": "数量", "value": "数值", "count": "件数", "percent": "百分比", "flat": "固定值", "mult": "倍率", "StatModifier.mode": "乘算 / 加算", "StatBonus.mode": "乘算 / 加算",
	"chance": "概率", "seconds": "秒", "step_seconds": "单次冷却（秒）", "steps": "步数", "min_steps": "最少步数", "max_steps": "最多步数", "min_value": "最少", "flag": "旗标",
	"absent": "反过来（要求没有）", "add": "累加", "clear": "拔掉", "target": "对象", "where": "在哪", "pick": "挑法", "item": "道具", "items": "道具",
	"include_bags": "包也算", "include_self": "含自己", "self_only": "只算自己", "invert": "反转", "enabled": "启用", "absolute": "绝对值", "only_total": "只算总量",
	# 道具
	"shape": "形状", "rarity": "稀有度", "rarity_cap": "稀有度上限", "weapon_rarity_cap": "武器稀有度上限",
	"weapon_no_true_damage": "不背真实伤害武器", "is_bag": "是包", "bag_accept_tags": "包只收的标签", "material": "材质", "stands_for": "能当哪一类材料", "keepsake_abilities": "代表的能力", "bag_mods": "包体加成", "bag_target_tags": "包体加成只给", "bag_amount_mult": "包内数值倍率", "bag_give_mult": "包内给出加成倍率", "bag_extra_uses": "包内限次规则多用几次", "bag_entrust_uses": "每趟远程托付几次", "bag_sacrifice": "牺牲匣（战败送回匣内）", "bag_homing": "回包架（每档唯一）", "bag_wear_save_chance": "里面晶石不耗耐久的概率",
	"set_id": "套装", "effects": "效果", "price": "价格", "starting_belt": "开局发的随身技能", "belt_stock": "随身那一排", "belt_grants": "发的随身技能", "wear": "耐久", "when": "什么时候能用",
	"max_charges": "满的时候几次", "prefixes": "前缀（从剩 1 次起，一档一个）", "prefixes_by_lang": "别的语言的前缀", "broken_prefix": "破碎的前缀", "broken_prefixes": "别的语言的破碎前缀",
	"broken_value_ratio": "破碎后卖价几成", "charge_band": "一档几次", "art_levels": "按次数换的图几张", "broken_rarity_drop": "破碎后稀有度低几档", "crystal_family": "魔晶石家族", "own_only": "只认这件自己打出的", "feed_mods": "供给的加成", "feed_rules": "供给的规则", "feed_filter": "只供给", "faith_bonuses": "信仰加成", "dormant_keeps_combat": "休眠仍保留战斗效果", "requires_unlock": "需要的解锁", "vanish_when_empty": "用完就没了", "ammo": "射箭",
	"growth": "生长", "stages": "各阶", "stage0_name": "还没长时叫什么", "stage0_names": "别的语言的（还没长）", "reset_on_leave": "离开棋盘就清零",     # 207
	"name": "名字", "names_by_lang": "别的语言的名字", "prefix": "前缀", "after": "再走几步", "lock": "锁什么", "bonus_pool": "额外效果池", "bonus_count": "抽几条",
	"combat": "战斗", "adjacency": "邻接", "base_stats": "基础属性", "rules": "规则", "rule_texts": "别的语言的规则", "trigger": "触发", "cadence": "节奏", "costs": "消耗",
	"use_haste": "受急速影响", "cooldown": "冷却", "resource_key": "资源", "damage_type": "伤害类型", "damage_stat": "伤害用的属性", "amount_stat": "数量改从属性取（留空 = 用上面的数量）",
	"stat": "属性", "stat_scale": "属性系数", "direct_override": "算攻击（−1 按来源定）", "source_filter": "造成者", "route_filter": "途径", "armor_absorbable": "可被护甲吸收", "provokes": "招致反应", "on_self": "对自己", "same_side": "同一边",
	"buff": "增益", "buff_id": "增益 id", "stacks": "叠层", "stackable": "可叠层（不限层）", "per_stack": "按叠层", "duration_sec": "持续秒数",
	"by_self": "只认本方施加", "from": "转化前", "to": "转化成", "ratio": "换算比例", "keep_from": "保留原状态",     # 130
	"source_tags": "只听带这些标签的", "full": "回满", "crit_only": "只在暴击时", "receive_rules": "受益规则", "min_percent": "至少百分之", "max_percent": "至多百分之",
	"absolute_min": "至少点数", "absolute_max": "至多点数", "negate": "取反", "percent_of": "按生命比例", "percent_of_target": "比例按谁的生命",
	"per_target_stack": "乘目标身上的层数", "stack_bonus_of": "按对手身上这个状态的层数加伤", "stack_bonus": "每层加几点", "stack_bonus_max": "最多算几层", "last": "排在己方别的开战规则后面", "percent_of_damage": "按这一下伤害的百分比", "all_debuffs": "清光全部减益", "all_buffs": "清光全部增益",     # 132
	"axis": "标准轴", "axes": "每层带的标准轴", "BuffAxis.stacks": "每层带几层",     # 152
	"element": "元素印", "heal_cut": "截走治疗（%）", "heal_boost": "有效治疗多几成（%）", "any_debuff": "任意一种减益", "heal_echo": "恢复时叠的状态", "heal_echo_per_point": "每点叠几层",     # 175
	"heal_cut_tags": "只截这些标签道具的治疗", "regen_cut": "每秒回复少几成（%）", "regen_cut_below": "低于上限百分之几才生效",     # 255
	"seconds_per_stack": "每层持续几秒（按层计时）", "decay_halve_on": "层数减半的时机", "per_stack_percent": "每层百分之几", "damage_taken_by_type": "受到某类伤害每层加成（%）",
	"pure": "真实伤害", "overflow_to": "满了溢出到", "guard": "保底层数",     # 175 补充四
	"family": "伤害大类", "applies": "造成伤害后施加", "landed_only": "只认打中的", "blocked_only": "只认格挡挡下的", "stopped_only": "只认整个挡住的", "applies_buff": "附带施加的状态", "applies_stacks": "施加几层",     # 175 补充五
	"elements": "两种元素", "scaling": "随反应量变的数",     # 175
	"is_debuff": "是减益", "refresh_on_restack": "再叠刷新时长", "on_apply": "施加时", "on_expire": "到期时", "mods": "属性加成", "consume": "消耗掉",
	"grant_cells": "增益格", "receive_cells": "受益格", "grant_mods": "给邻居的加成", "grant_rules": "给邻居挂的规则", "receive_mods": "邻居给的加成", "grant_filter": "只给", "receive_filter": "只收",
	"uses": "次数", "one_battle": "只管下一场", "max_uses": "最多次数", "hp_fraction": "生命比例", "rest_recharge": "休息点补几次", "fuel": "靠什么长", "honor_by_type": "各类战斗记几点军功", "honor_default": "别的战斗记几点", "ransom": "求饶", "show_prebattle": "战前屏给键", "direction": "方向", "source": "来源", "weapon_tag": "武器标签", "min_amount": "最少量",
	"speed": "速度", "cells": "格", "pieces": "件", "tiers": "档位", "count_mode": "计数方式", "common_tags": "通用标签",
	# 事件
	"options": "选项", "requires": "条件", "outcomes": "后果", "hide_when_locked": "条件不满足时隐藏", "event": "事件", "node_type": "点的类型", "share": "换成它的机会", "hunter_hp": "当猎手时生命再乘", "node_types": "点的类型",
	"min_bracket": "最低段位", "max_bracket": "最高段位", "min_depth": "最浅", "max_depth": "最深", "action_cost": "步数", "actions": "步数",
	# 章节 / 地图
	"map_source": "地图来源", "mode": "方式", "preset_path": "预设文件", "generator_id": "生成器", "generator_config": "生成参数",
	"enemy_pool": "敌人池", "difficulty": "难度", "drop_rule": "掉落规则", "carry_rule": "携带规则", "bag_pool": "包池", "encumbrance_rules": "负重规则", "weight": "重量", "weight_capacity": "负重上限", "own_gear": "自备行装", "node_rules": "节点规则", "economy_rules": "经济规则",
	"step_limit": "全局倒计时", "blessings": "赐福模板", "blessed_of": "从哪件派生",
	"name_prefix": "名字前缀", "name_prefix_en": "英文前缀", "add_tags": "多出的标签", "rarity_up": "稀有度加几", "value_mult": "价值倍率", "convert_chance": "包内转化概率", "prayer_cap": "祈愿上限", "convert_per_tier": "每级加的转化概率",
	"bless_chance": "赐福替代概率（没激活）", "bless_chance_active": "赐福替代概率（激活了）", "cost": "花费", "carry_budget": "带入预算（价值）", "carry_over_cost": "每超多少价值倒计时 −1", "event_groups": "成组限量的事件", "events": "事件与权重", "offerings": "献祭品", "perks": "信仰效果", "multiplier": "倍率", "cap": "每场上限",
	"count_dealt": "算造成的", "count_taken": "算受到的", "min_cells": "最少格子数", "exact_grade": "体积恰好", "per_cell": "乘格子数", "first_amount": "首次给", "again_amount": "再次给", "has_stat": "显式带有的属性", "rarity_pow": "按 2^稀有度给", "plus": "再加", "first_kind_only": "同种一局只算一次", "by_type": "按节点类型", "closing_extract": "过半关一个撤离点", "safe_size": "托付格子大小",
	"profile": "所属档案", "grants_unlock": "通关给的解锁", "hidden_by_unlock": "拿到此解锁后收起", "characters": "可选角色", "vitality_bonus": "额外体力", "starting_items": "开局道具",
	"starting_keepsakes": "开局特殊道具", "next_chapter": "教程下一章", "main_role": "正式主图（entry 首图 / stage 后续）", "main_successor": "核心首胜开放的主图 ID", "allow_carry_in": "允许从仓库带入", "presets": "能挑的预设套", "fuse_hint": "第一次能合成时说一句", "chapter_only": "只给点名它的章节", "auto_spawn": "直接站在出生点", "skip_setup": "不走开局屏",
	"intro_event": "开场事件", "departure_event": "出发前的交代", "coaches": "界面教程", "outro_event": "收尾事件", "node_tooltips": "节点浮窗", "tooltip_mode": "浮窗模板", "tooltip_texts": "浮窗文字", "rings": "环", "kind": "种类",
	"slots": "槽位数", "node_count": "点数", "quota": "配额", "type_weights": "类型权重", "ring_template": "环模板", "scales": "规模", "routes": "路线",
	"mix": "配比", "min_share": "最低占比", "risk_band": "风险区间", "reward_band": "回报区间", "ends_at": "终点类型", "spawns_zones": "岔出高危区", "type_risk": "类型风险", "type_reward": "类型回报",
	"mandatory_types": "必有的类型", "danger_risk_multiplier": "危险等级风险倍率", "danger_reward_multiplier": "危险等级回报倍率", "ev_tolerance": "期望容差",
	"coverage": "覆盖", "no_adjacent": "不许相邻", "zone_spec": "高危区", "zone_rules": "高危区规则", "entries": "出生点数", "zones": "高危区数", "zone_size": "高危区大小",
	"pivots": "枢纽数", "nodes_by_rings": "按环数的点数", "extract_gap": "撤离点间距", "extract_bands": "撤离点环带", "haven_at": "安全点位置", "placeholder": "占位",
	"width": "宽", "floors": "层数", "base_width": "底宽", "shrink_per_row": "每层收窄", "half_rows": "半边行数", "neck_rows": "颈部行数",
	# 规则表
	"random_weights": "随机点权重", "event_weights": "事件权重", "events_by_type": "各类点的事件表", "event_restore": "事件回体力", "event_item_rarity_cap": "事件道具稀有度上限",
	"loss_cost": "战败代价", "rest_restore": "休息回体力", "search": "搜索", "reveal_seconds": "揭示秒数", "items_per_search": "每次搜几件", "max_searches": "最多搜几次",
	"boss_extracts": "打完核心直接撤离", "fail_vitality": "失败扣体力", "fail_buff": "失败背的 buff", "boss_rarity": "核心保底稀有度", "elite_rarity": "精英宝箱稀有度", "elite_random_items": "精英宝箱随机几件", "elite_include_treasure": "精英宝箱能出珍宝", "held_floor_percent": "持有物最低掉落占比（百分数）", "gear_cap_battle": "普通战配装上限抬几档", "gear_cap_elite": "精英战配装上限抬几档", "elite_extra_items": "精英多带几件", "allow_true_damage": "低档敌人也拿真实伤害武器", "enemy_weapon_quality": "敌人武器品质", "rest_keep_percent": "休息点留几成（百分数）", "no_paid_extract": "不设付费撤离点", "boss_hp_percent": "首领生命多几成（百分数）", "boss_speed_percent": "首领加速（百分数）", "hunter_loss_extra": "输给猎手多扣体力", "boss_upgrades": "首领强化版", "guard_core": "守卫核心", "enemy_hp_percent": "敌人生命多几成（百分数）", "enemy_stamina_percent": "敌人耐力多几成（百分数）", "difficulty_mults": "各档难度系数", "advanced_percent": "换成强敌的份额（百分数）", "advanced_skip_first": "开头几场不换", "hunter_hp_percent": "猎手生命多几成（百分数）", "hunter_damage_percent": "猎手攻击多几成（百分数）", "faith_threshold_percent": "信仰门槛多几成（百分数）", "countdown_percent": "倒计时多扣几成（百分数）", "hunter_chase_percent": "猎手追击加速（百分数）", "hunter_chase_window": "追击安全窗口（步）", "guarantee_pool": "保底从这些里挑", "bounty_weights": "科技额外奖励（稀有度权重）", "bounty_materials": "额外奖励收的素材", "shop_refresh_price": "商店刷新价", "base_chance": "基础概率", "treasure_chance": "珍宝概率", "min_drops": "至少掉几件",
	"bags_always_drop": "包必掉", "rarity_weights": "稀有度权重", "item_rarity_weights": "开出物品的稀有度权重", "shop_stock": "商店货量", "shop_purse_base": "商人钱袋", "shop_purse_depth": "商人钱袋随深度", "shop_sell_ratio": "出售折价", "shop_price_mult": "商店价格倍率", "valuable_price_mult": "贵重品买价倍率", "times": "次数",
	"extract_fee": "撤离费", "reward_base": "打赢基础进账", "warehouse_size": "仓库大小", "first_kit": "第一套",
	# 角色 / 敌人 / 猎手 / 信仰
	"board_size": "棋盘尺寸", "starting_bags": "初始包", "vitality_max": "体力上限", "carry_max_items": "最多带几件", "carry_rarity_cap": "带入稀有度上限", "skills": "技能", "flaw": "短板", "fixed_items": "随身之物", "board_mask": "棋盘缺格", "FixedItem.origin": "摆在哪（左上角）", "FixedItem.rot": "朝向",
	"bags": "包", "board": "棋盘", "signature": "招牌道具", "signature_by_strength": "按档位的招牌", "combos": "相邻组合", "builds": "套路", "carry_mult": "携带倍率", "main_damage": "主武器伤害倍率", "traits": "自带本事", "element_body": "元素之躯", "element_body_taken": "元素之躯倍率", "build_chance": "套路概率", "bad_build_mult": "坏套路权重倍率", "quality": "好坏", "loose": "不成组", "schools": "流派", "item_tags": "道具标签", "item_count": "道具件数",
	"strength": "档位", "strength_rule": "档位规则", "loadout": "装备", "behavior": "行动逻辑", "visibility": "可见性", "loss_options": "战败结果档", "loss_pick": "选档方式", "HunterLossOption.weight": "权重", "LossPickFixed.index": "第几档（从 0 数）", "loss_type": "战败类型",
	"god": "神", "camp": "阵营", "thresholds": "阈值", "deeds": "行为", "single_faith": "只认一位神", "grants": "给的解锁", "level": "档",
	"mechanics": "机制", "warn_lead_actions": "预警提前量", "first_at_action": "第一次在第几步", "interval_actions": "间隔步数",
	"from_depth": "从第几层起", "per_depth": "每层", "hunter_ids": "猎手", "bracket_steps": "段位表", "hp_from": "段首生命倍率", "hp_to": "段尾生命倍率", "hp_last_span": "最后一段走几步到段尾", "inputs": "输入", "output": "产物",
	"group": "大类", "funds": "钱", "rows": "行数", "pages": "页数", "effect": "效果",     # 110：局外科技
	"chest": "宝箱", "chest_skin": "宝箱皮肤", "map_skin": "地图底图", "rarity_by_tier": "各档位的宝箱稀有度权重", "danger_bonus": "高危区稀有度加几", "hold_seconds": "开锁要按几秒",
	"release_decay": "松手回退倍速", "items_by_rarity": "各档出几件", "floor_by_rarity": "各档收获下限", "include_treasure": "能开出珍宝", "haul_board": "收获箱大小",
	"background": "背景图", "ChestSkinDef.closed": "闭箱图（按稀有度）", "ChestSkinDef.open": "开箱图（按稀有度）", "lock_offset": "锁孔位置", "ring_radius": "进度环半径", "ring_width": "进度环粗细",
	"unlock_frames": "开锁序列帧", "unlock_fps": "开锁帧率", "trying_frames": "尝试开锁序列帧", "trying_fps": "尝试开锁帧率", "open_frames": "开箱序列帧", "open_fps": "开箱帧率",     # 154
	"bag_escape": "能扔掉脱身", "bag_solo": "独占时每个空格的加成", "build_sample": "P04 构筑小样（新局生成词条）",
	"chill_rule": "寒意与火堆规则", "steps_per_level": "几步升一级", "max_level": "最高几级", "vitality_cost": "满级后每次扣几点体力", "stacks_per_level": "每级开战带几层【寒冷】",
	"fire_size": "火堆几格大", "cells_per_level": "每占几格降一级", "fire_cost": "点一次火花几点行动钟", "fuel_materials": "能烧的材质", "fuel_items": "点名能烧的道具", "fixed_fuel": "每件固定降几级",     # MAP05-B
	"root_rule": "根须规则", "steps_per_root": "每走几步长一格", "old_after": "长出来几步后变老", "cells_per_knot": "一片里几格老根换一块", "knot_item": "老根换成什么",
	"pull_cost": "拔一片花几点行动钟", "root_weight": "每格根须多重", "root_haste": "每格让挨着的武器急速变多少（%）", "root_spares": "不受影响的武器材质",     # MAP06-B
	"hull_rule": "船身规则", "period": "每几点行动钟换一次", "climb_cost": "往高处走多花几点", "search_shift": "低舷多搜、高舷少搜几次", "slide_limit": "开战最多滑几格", "low_find": "低舷头一次搜多翻出哪件", "low_find_chance": "翻出的机会", "slide_hold": "船歪时拴住什么", "slide_damage": "每滑一格加多少伤害", "slide_damage_max": "滑动加伤上限",     # MAP07-A
	"side_area": "小型区域", "requires_core": "要先击败哪张图的核心", "reopen_after": "再完成几次主图出征才又开", "advances_main": "推不推进主图", "clock_returns_home": "行动钟走完回营地",     # AREA-01
	"lantern_rule": "没有人的集市", "kinds": "外围各摊卖哪一类", "goods": "每摊几件货", "table": "台面几列几行", "goods_cells": "一摊的货最多占几格", "rarity_from": "外围最低档", "rarity_to": "外围最高档",
	"centre_rarity": "中间那摊必有的一档", "chance_each": "每直接拿一件遇敌加几（%）", "chance_max": "遇敌最高（%）", "foe_hp_percent": "对手生命多几成（%）",
	"moving_rule": "帮人搬家", "cart": "板车几列几行", "floor_size": "屋里地面几列几行", "per_room": "一间屋几件家当", "notes": "纸条写几条", "load_min": "至少装几格纸条才算",
	"pick_rarity": "第几条挑哪一档", "pick_choices": "每次几件里挑", "row_coins": "装满一排几金", "coins_max": "装满排最多几金",     # AREA-02
	"bee_rule": "蜂坡", "hives": "每箱压着什么", "over_best": "最值钱那件压几块蜂脾", "box": "箱子几列几行", "lid": "箱盖几列几行", "combs": "一箱几块蜂脾", "stir": "火气几点起会蜇", "angry": "火气几点起次次蜇", "burst": "火气几点全飞出来", "sting": "刚起火时挨蜇的概率", "lift": "拿一块加几点火气", "last_lift": "最后一箱拿一块加几点", "smoke": "烟能用几次", "smoke_thanked": "道过谢的能用几次", "smoke_calm": "一次烟压几点", "gentle": "带着它头一块不加火气", "thanks": "门口多的那件",     # AREA-04
	"well_rule": "一口旧井", "sack": "布袋几列几行", "pail": "吊桶几列几行", "per_level": "一层几件", "item_side": "一件最长几格", "level_rarity": "每层哪一档", "bottom_rarity": "最底下必有的一档",
	"wet_from": "第几层起渗水", "dark_from": "第几层起没有光", "bell_pulls": "能拉几次铃", "ring_time": "桶几点钟下来", "keep_cells": "钟走完留几格",     # AREA-03
     # P04（字段名标签在 LABELS，不在 ENUM_LABELS）
}

## 注册表名 → 中文
const TYPE_LABELS := {
	"on_schedule": "按节奏出手（自发）", "on_battle_start": "开战时", "on_item_fired": "某件出手时",
	"on_stacks_at_least": "叠层达到时", "on_resource_below": "资源低于时", "on_damage": "受伤时", "on_before_damage": "受伤前",
	"on_status_applied": "某状态被施加时", "status_condition": "状态条件", "convert_status": "转化状态",     # 130
	"on_status_removed": "某状态掉光时", "on_overtime": "加时开始时", "resource_condition": "资源条件", "axis_condition": "标准轴条件", "axis_cost": "消耗轴层数",
	"convert_damage_type": "改伤害类型",     # 132
	"grant_aegis": "给自己庇护", "raise_own_block": "自己的格挡提高", "wear_own_block": "自己的格挡降低", "swell_next": "挨着的武器下一次命中加伤", "push_neighbors": "挨着的武器提前出手", "heal_missing": "恢复一部分已损生命",     # 411 / GEAR-01
	"always": "每次都行", "cooldown": "冷却", "every_nth_fire": "每出手 N 次（只数主动出手）",
	"cycle": "轮读（单次冷却 + 总冷却）", "fire_loaded": "按轮读晶石造成伤害", "arrow_trick": "这种箭的本事", "ring_instrument": "乐器响一次",     # 175
	"guard_status": "锁定层数（不可解除）",     # 175 补充四
	"resource": "消耗资源", "status_stack": "消耗叠层", "charge": "充能", "uses": "限次", "chance": "概率",
	"deal_damage": "造成伤害", "change_resource": "改资源", "apply_status": "施加状态", "remove_status": "移除状态", "stagger_weapons": "停住对手的武器", "modify_damage": "改伤害", "reflect_damage": "反弹伤害",
	"extra_rolls": "额外掉落次数", "rarity_bias": "稀有度偏移", "category_bias": "类别偏移", "drop_owned_chance": "掉身上有的概率",
	"vitality_max_bonus": "体力上限加成", "god_card": "神的牌（数）", "keep_on_death": "战败保住钱", "extra_searches": "额外搜索次数", "shop_price_mult": "商店价格倍率", "shop_refresh": "商店换货",
	"luck_bonus": "幸运加成", "scout_range": "侦察范围", "stealth": "潜行", "flee_bonus": "逃跑加成", "free_losses": "免扣体力次数", "loss_discount": "败仗少扣体力", "stat_bonus": "属性加成", "carry_capacity_bonus": "负重上限加成", "damage_amp": "独立伤害加成",
	"shop_first_discount": "商店首件折扣", "keep_small": "战败保小钱",
	"passive": "被动", "assault": "突击", "evade": "躲避",
	# 136：角色的套装
	"slip": "脱身", "second_wind": "咬牙", "travel_discount": "熟门熟路（免费步）", "rest_bonus": "休息多回体力", "erosion_resist": "侵蚀少扣体力",
	"ransom": "求饶（天平开价倍数）", "tag_mods": "按标签给道具挂修饰", "tag_weight_mult": "按标签打重量折扣",     # 256
	"battle_reward_mult": "打赢的钱倍率", "every": "每几步", "factor": "倍数",
	"skill_ready": "技能能用", "skill": "技能",
	"place_item": "置入道具", "battle": "打仗", "travel": "走路", "earn_money": "进账", "spend_money": "花钱", "explore": "搜索", "event_choice": "事件里选特定选项",
	"has_buff_tag": "有带标记的增益", "has_map_buff": "有某地图增益", "can_afford": "钱够", "vitality_at_least": "体力至少", "steps_within": "步数在区间",
	"bracket_within": "段位在区间", "erosion_depth_within": "侵蚀深度在区间", "has_item": "身上有道具", "node_type_is": "点的类型是", "has_flag": "有局外旗标", "facility_at_least": "设施到几级", "owned_nowhere": "这些独一道具哪儿都没有",
	"give_item": "给道具", "give_random_item": "给随机道具", "restore_vitality": "回体力", "spend_vitality": "扣体力", "change_money": "钱加减",
	"grant_map_buff": "给地图增益", "remove_map_buff": "去掉地图增益", "start_battle": "开战", "open_search": "开搜索", "open_shop": "开商店", "next_event": "接下一个事件",
	"say": "说一句", "hunter_fight": "迎战猎手", "hunter_flee": "逃离猎手", "flee_encounter": "逃跑（几成）", "teleport": "传送", "change_node_type": "改点的类型", "proceed": "照常发生", "extract": "撤离",
	"pass_time": "原地耗时", "lose_item": "失去道具", "set_flag": "立局外旗标", "commission_ready": "委托这一步能办", "commission_act": "办委托这一步", "entrust_ready": "能托付", "extract_open": "撤离点没关", "open_safe": "打开托付",     # 336
	# 093 信仰流派
	"damage": "造成 / 受到伤害", "vitality_lost": "失去体力", "item_cycle": "道具成功循环", "heal": "战斗内回血", "item_triggered": "触发某类道具", "enter_node": "进入空白节点",
	"item_acquired": "获得道具", "distinct_items_fired": "不同名字的道具出手", "first_place": "每局首次置入一种道具",
	"faith_active": "激活了信仰", "rest_part_unused": "休息点这一份没用过", "ammo_to_refill": "包里有没满的箭", "refill_ammo": "削箭补回一部分", "open_altar": "打开神坛", "errand_deal": "和赶羊的、收拾的人说好的事", "open_forge": "打开铸炉", "open_hands": "摆开小板子", "forge_unused": "铸炉没用过", "next_event_random": "随机接一个事件", "open_stall": "逛夜市的摊子", "stall": "第几个摊子", "revisit_later": "先回地图（回来再弹）", "jimie_ready": "寂灭的献祭备齐了", "jimie_sacrifice": "献祭换寂灭", "jimie_ascend": "结算回基地", "vitality_not_full": "体力没满", "recipe_ready": "凑得齐配方原料", "recipe": "局内配方", "give_pool_item": "从奖励池给", "takeable": "只算拿得走的", "family": "赐福版也算", "reward_key": "按哪份奖励定价", "reward_price_mult": "定价倍率", "deep_mult": "最深处倍率", "hard_mult": "每档难度倍率", "min_depth": "最浅深度", "level_rarity_gain": "每档难度偏高稀有度", "level_depth_relax": "每档难度放宽最浅深度", "event_max_per_map": "每张图最多几处", "chapter_events": "本章另加的事件", "low_hp_empower": "低血增伤", "prime_next_hit": "下一下加伤", "hasten_item": "下一次出手提前", "gain_armor": "获得护甲", "fire_enchant": "火焰附魔", "shelf_ready": "公灶有留着的饭", "shelf_eat": "吃公灶留的饭", "rescue_ready": "随行救护能帮伤员", "rescue_give": "帮伤员问路",
	"cycle_damage": "几下一轮的伤害", "wear_damage": "越用越钝的伤害", "sip_remedy": "挨着的药剂起一次作用", "delay_foe_weapon": "推迟对手最快的武器", "return_hit": "飞回来再打一下", "answer_hit": "过一会儿再打一下", "throw_status": "扔出去的状态", "strip_armor": "打掉护甲", "throw_out": "扔出去", "throw_ready": "有东西可扔",     # WEAPON-01
	"learn_hit": "学伙伴的伤害", "echo_peck": "造成伤害或学到的伤害",     # TAMER-03
	"time_left": "倒计时够花", "mend_place": "交材料修东西", "fell_pick": "看过上回倒下的地方", "pick": "选了哪一项",
	"take_side": "两方争一件事，帮一边（一辈子一次）", "against": "另一方是谁", "gain": "帮的声望加几", "lose": "另一方声望减几",     # DISPUTE-01
	"old_map_turn": "老图上才有的那件事", "what": "哪一件", "old_event_share": "老图事件出现的机会",     # EVENT-MORE-03
	"sky_turn": "夜里、天候里才有的那件事", "open_buckets": "摆桶接雨", "sky_event_share": "夜里、天候事件出现的机会",     # NIGHT-EVENT-01
	"later_promise": "撤离时才知道结果的事", "stake": "押几金", "prize": "赢了营地得几金", "later_share": "撤离时才知道结果的事出现的机会", "loot_depth": "收获按更深多少算", "search_bag_chance": "搜索点多翻到一只包的机会", "few_bags": "包少，出征时提醒",     # LATER-01
	"give_trip_item": "借一件，只管这一趟", "role_event_turn": "专属事件里的事", "here": "这张图多几次", "later": "之后每张图多几次",     # ROLE-EVENT-01
	"give_heavy_item": "几件重武器里挑的一件", "min_weight": "至少多重", "odds": "各稀有度的机会",     # ROLE-EVENT-01-BRUTUS
	"give_pool_pick": "从奖励池摆出几件挑一件", "from_pool": "哪张奖励池",     # ROLE-EVENT-01-MARCUS
	"mark_next_event": "把后一段事件标在地图上",     # CHAIN-01
	"give_pick_item": "几件里挑的一件", "slot": "第几件（0 起）", "even_kept": "锁着的也交", "any_of": "任意一样就行", "needs_flag": "立过这面旗标才列出",     # CHAIN-02
	"character_is": "角色是谁", "character": "角色", "win_money": "碰运气赢钱",     # EVENT-ROLE-01
	"change_reputation": "一方的声望加减（一局各一次）", "event_factions": "这一方到了营地才有的事件",     # EVENT-MORE-02
	"stat_mod": "属性修饰（信仰级）", "enchant_weapons": "武器火焰附魔", "food_armor": "按食物给护甲", "food_double": "食物效果翻倍",
	"altar_sacrifice_hp": "神坛：献祭生命上限", "altar_pray_fire": "神坛：祈祷火焰", "altar_food_vitality": "献祭食物回体力", "altar_train_board": "神坛：锻炼（棋盘 +1 行）",
	"altar_reshape_node": "神坛：改造此点", "smite": "秒杀（耗体力）", "extra_drop_by_node": "按点类型必掉额外一件", "gift_on_enter": "踩上点给对应道具", "overtime_regen": "加时阶段回春", "on_axis_at_least": "标准轴到 N 层时", "shift_axis": "改标准轴层数", "axis_boost": "开战带几层标准轴", "undying": "血归零后坚持几秒", "altar_bless": "神坛：祈求赐福", "bless_item": "赐福一件", "mechanic": "战斗机制真发生了几次", "skill_momentum": "技巧：巧劲", "hunt_dismantle": "狩猎：拆解", "earth_heaven": "大地：天地", "brute_rage": "蛮神：怒气", "sun_cycle": "日神：烈日", "nature_regrowth": "自然：生息", "nature_cycle": "自然：枯萎与新生",
	"erosion": "侵蚀", "hunters": "猎手", "safe": "托付（免费撤离点）", "node_storage": "按点暂存", "countdown": "全局倒计时", "crafting": "合成", "altar": "神坛", "buff": "一局的 buff", "belt": "腰带", "wear": "道具耐久", "growth": "生长", "honor": "军功",     # 101：一局的模块（本体功能与难度机制同一张表）；256 军功
	"approach": "逼近", "flee": "逃跑", "wander": "游荡", "ambush": "伏击", "patrol": "巡逻",
	"nothing": "没事", "kill": "击杀", "vanish": "消失", "retreat": "撤退", "expel_and_guard": "驱逐并守卫", "expel": "驱逐（退回上一步）", "random": "按权重随机", "fixed": "固定一档",
	"damage_item": "损坏道具", "item_layer": "道具侵蚀层数", "drain_money": "掉钱",
	"warehouse_pages": "仓库加页",     # 110 / 163：局外科技的效果
	"level_rerolls": "升级选牌可重选次数", "level_removals": "升级选牌可禁用次数", "level_defers": "升级选牌可暂缓次数", "haul_frame": "驮架", "prayers_left": "神坛还能祷告", "altar_pray": "神坛祷告", "gain_xp": "给经验值",     # 372
	"belt_slots_bonus": "腰带扩格", "smoke_escape": "烟雾：这一场不打", "mend_vitality": "回体力（随身）", "earth_walk": "穿行（随身）", "earth_camp": "扎营（随身）",     # 147
	"starting_belt": "开局发随身技能", "tech_belt_grant": "开局发随身技能（科技）", "grant_belt": "给随身技能",     # 160 补一
	"tech_run_buff": "每级给一条局外 buff", "tech_safe_size": "托付格子扩格",     # 118
	"tech_board_size": "角色背包扩格",     # 432
	"tech_bag_fold": "给背包折角", "tech_board_stack": "背包里能叠着放", "tech_bag_tune": "给背包装配重扣、衬板、穿带", "tech_run_mode": "这一局的探索规则",     # TECH-FOLD-01 / TECH-TUNE-01
	"tech_rule": "规则写在代码里，说明照级数取",     # TECH-LAB-01
	"tech_facility": "基地铺子（集市 / 铁匠铺）",     # 251
	"tech_recipes": "解锁铁匠铺配方",     # 252
}

## 枚举值 → 中文
const ENUM_LABELS := {
	"SELF": "自己", "OPPONENT": "对手", "BOTH": "两边", "BOARD": "棋盘", "STORAGE": "地上", "RANDOM": "随机", "MOST_VALUABLE": "最值钱的",
	"LEAST_VALUABLE": "最不值钱的", "BY_ID": "指定 id", "NEAREST": "最近的", "FARTHEST": "最远的", "FIXED": "指定的", "HIDDEN": "隐藏", "VISIBLE": "可见",
	"NEAR": "靠近才可见", "ANY": "任意", "INCREASE": "增加", "DECREASE": "减少", "GODS": "诸神", "CHURCH": "新教", "META": "局外", "MAP": "地图",
	"PRESET": "预设", "UNVISITED": "没去过", "VISITED": "去过", "TOTAL": "总数", "DISTINCT": "不重复",
	"OWN": "自己的", "OTHER": "别人的", "ALLY": "同伴", "DEALT": "打出的", "TAKEN": "受到的", "FOE_TAKEN": "对手受到的", "BELOW": "降到以下", "ABOVE": "涨到以上",     # 132
	"ADD": "加算", "MULT": "乘算",     # 133
	"PREBATTLE": "战前准备屏",     # 147
	"ENEMY": "敌人", "NONE": "无来源", "DEFAULT": "默认", "ATTACK": "攻击", "DOT": "持续伤害", "REACTION": "元素反应", "EFFECT": "效果",     # 411：造成者 / 途径
	"none": "不锁", "item": "锁这件", "bag": "连包一起锁",     # 207：生长每阶锁什么
	"kind": "类别", "element": "属性", "source": "本源", "affiliation": "归属", "internal": "内部",     # 171 / 250：标签大类
	"metal": "金属", "wood": "木", "leather": "皮革", "cloth": "织物", "bone": "骨", "stone": "石", "gem": "晶体", "clay": "陶", "flesh": "血肉", "herb": "草药",     # 250：材质
	"blade": "刀剑", "hammer": "斧锤", "bow": "弓", "staff": "法杖", "shield": "盾", "armor": "护甲", "trinket": "饰物", "charm": "写符", "output_count": "一次出几件（只给冶炼）",     # 251 补充一：铁匠铺配方的大类
	# 468：独立道具编辑器里还显示成英文字段名的
	"bag_wear_free": "里面晶石不耗耐久", "bag_value_mult": "包内卖价倍率", "bag_weight_mult": "包内负重倍率", "bag_new_place_every": "每第几次到新地方免一步", "bag_exhibit": "展示柜（里面的东西停用）",
	"eat_trait": "器官特性", "eat_steps": "吃下后持续步数", "eat_axes": "吃下后带的轴层数", "eat_road": "饱腹期间的走图效果", "learned_at": "从哪一章撤离学会",
	"rest_vitality": "第一次休息多回体力", "free_search": "免时间的搜索次数", "carry_pct": "负重百分比", "scout": "看得见的距离", "chill_calm": "头几步寒意不涨", "root_calm": "头几步根须不长",
	"wild": "魔兽持有时的战斗", "wild_applies": "魔兽持有时打中后施加", "enchant": "预置附魔",
	"grant_need": "增益格要凑成一对（same_tempo 间隔相近 / same_name 同名）", "weapons_only": "只作用于武器", "weapon_auras": "给自己武器的加成",
	"free_when_loaded": "装着东西时不付消耗", "grant_filter_all": "只给（全要带上的标签）", "grant_limit": "最多给几件（0 = 不限，按增益格先后挑）", "load_cells": "装载格", "load_filter": "能装上来的",
	"stamina": "回几点耐力", "purge": "去掉几层减益", "hurry": "剩余等待缩短百分之几",     # INSTR-01
	"cheer": "挨着的武器下一次加伤", "delay": "推迟几秒", "delay_every": "同一件隔几秒", "hits": "一箭几下", "hit_percent": "每下几成伤害", "keep": "收回来的机会",     # ARROW-01
	"grant_link": "只记下点亮了谁，给自己的规则用", "least": "最低减到几",     # SHIELD-01
	"grant_early": "点亮的邻居每场头 8 秒急速加百分之几",     # MINE-BOSS-03
	"grant_push": "命中后点亮的邻居提前几秒出手", "hurry_on_foe": "对手武器每出手一次缩短几秒冷却", "hurry_on_hit": "自己每命中一次缩短几秒冷却", "most": "最多几份", "step_percents": "一轮每下的伤害百分数", "wear": "每命中一次伤害减几点", "wear_floor": "减到几点为止",     # WEAPON-01
	"power_mult": "威力系数", "penetration": "穿透（跳过护甲）", "hp_percent": "生命百分比", "source_uids": "来源实例（制作内容用不上）", "broken_into": "归零换成",
	"BuffDef.system": "系统效果（不可解除）", "ChargeCost.n": "次数", "ExtraRolls.rolls": "多抽几次", "FaithBonus.notes": "补充一句", "GodCard.values": "数值表",
	"EnchantDef.rate": "时机稀有度", "EnchantDef.tier": "效果稀有度", "EnchantDef.magnitude": "数值", "ModifyDamage.cancel": "完全取消这一次",
	"OnAxisAtLeast.layer": "谁身上", "ScoutRange.range": "范围", "ShiftAxis.delta": "层数（带符号）",
}

## 类名 → 中文
const CLASS_LABELS := {
	"ItemDef": "道具", "BuffDef": "增益", "EventDef": "事件", "EventOption": "选项", "CombatProfile": "战斗", "AbilityRule": "规则", "AdjacencyProfile": "邻接",
	"StatModifier": "属性修饰", "ItemShape": "形状", "FaithBonus": "信仰加成", "RingSpec": "环", "RingMapConfig": "环形图参数", "MapSource": "地图来源",
	"ChapterDef": "章节", "CharacterDef": "角色", "EnemyDef": "敌人", "DifficultyDef": "难度", "HunterDef": "猎手", "HunterLossOption": "战败结果档", "FaithDef": "信仰", "RecipeDef": "配方",
	"AchievementDef": "成就", "TagDef": "标签", "DamageTypeDef": "伤害类型", "LoadoutDef": "开局装备", "NodeRules": "节点规则", "DropRule": "掉落规则", "EconomyRules": "经济规则", "MetaRules": "局外规则",
	"SearchRules": "搜索规则", "ItemSetDef": "套装", "SetTier": "套装档位", "RunBuffDef": "局外 / 地图增益", "EnemyPool": "敌人池", "StrengthRule": "档位规则",
	"TechDef": "局外科技", "TechTier": "科技一级", "TechAlt": "另一种选法", "TechEffect": "科技效果",
	"BuffAxis": "带标准轴",     # 152
	"BeltUse": "随身用法", "BeltEffect": "随身效果", "WearProfile": "耐久", "GrowthProfile": "生长", "GrowthStage": "生长的一阶", "GrowthBonus": "额外效果",     # 147 / 148 / 207
	"ChestRules": "宝箱规则", "ChestSkinDef": "宝箱皮肤",     # 154
	"BeltSkillDef": "随身技能", "BeltStock": "随身那一排的一种",     # 160 补一
	"FixedItem": "随身之物",     # 255
	"ElementApply": "施加元素", "EnchantDef": "附魔",     # 468
}

## 脚本路径 → {字段名 → 说明}；"" 键 = 类的说明
static var _doc_cache: Dictionary = {}


static func zh() -> bool:
	return UiText.lang == "zh"


## 字段的显示标签
static func label(owner: Object, key: String) -> String:
	if not zh():
		return key
	var cls := String(ContentSchema.class_name_of(owner)) if owner != null else ""
	if cls != "" and LABELS.has(cls + "." + key):
		return String(LABELS[cls + "." + key])
	return String(LABELS.get(key, key))


## 字段的说明：脚本里 `@export` 上面的 `##` 注释（含父类的）；读不到就退回标签
static func help(owner: Object, key: String) -> String:
	var doc := doc_of(owner, key)
	return doc if doc != "" else label(owner, key)


## 悬浮窗文字：标签（字段名）+ 说明
static func tip(owner: Object, key: String) -> String:
	var l := label(owner, key)
	var head := l if l == key else "%s（%s）" % [l, key]
	var doc := doc_of(owner, key)
	return head if doc == "" else head + "\n" + doc


## 注册表里的类型名怎么显示
static func type_label(name: StringName) -> String:
	if not zh():
		return String(name)
	return String(TYPE_LABELS.get(String(name), CLASS_LABELS.get(String(name), String(name))))


## 一个构件 / 定义的说明：类顶上的 `##` 注释
static func type_help(inst: Object) -> String:
	if inst == null:
		return ""
	var name := String(ContentSchema.registry_name_of(inst))
	var doc := doc_of(inst, "")
	var head := type_label(name)
	head = head if head == name else "%s（%s）" % [head, name]
	return head if doc == "" else head + "\n" + doc


static func enum_label(name: String) -> String:
	return String(ENUM_LABELS.get(name, name)) if zh() else name


static func class_label(cls: StringName) -> String:
	return String(CLASS_LABELS.get(String(cls), String(cls))) if zh() else String(cls)


#region 从源码读注释
## 这个对象的脚本（含父类）里，字段 [param key] 上面的 `##` 注释；[param key] 为空 = 类顶上的注释。读不到源码返回空串
static func doc_of(owner: Object, key: String) -> String:
	if owner == null:
		return ""
	var script := owner.get_script() as GDScript
	while script != null:
		var table := _docs(script)
		if table.has(key) and String(table[key]) != "":
			return String(table[key])
		if key == "":
			break
		script = script.get_base_script() as GDScript
	return ""


static func _docs(script: GDScript) -> Dictionary:
	var path := script.resource_path
	if path != "" and _doc_cache.has(path):
		return _doc_cache[path]
	var table := _parse(script.source_code)
	if path != "":
		_doc_cache[path] = table
	return table


## 解析一份源码：`@export… var name` 上面连续的 `##` 行（中间允许夹 `@export_group` 行）；文件头的 `##` 段是类的说明
static func _parse(source: String) -> Dictionary:
	var out := {}
	if source == "":
		return out
	var lines := source.split("\n")
	# 类的说明：开头连续的 ## 行（允许空的 ## 行），到第一行别的东西为止
	var head: Array[String] = []
	for line in lines:
		var s := line.strip_edges()
		if s.begins_with("##"):
			head.append(_clean(s))
		elif s == "" and head.is_empty():
			continue
		else:
			break
	out[""] = "\n".join(head).strip_edges()
	var export_re := TextTemplate.cached_regex("^\\s*@export\\w*(\\([^)]*\\))?\\s+var\\s+(\\w+)")
	for i in lines.size():
		var m := export_re.search(lines[i])
		if m == null:
			continue
		var name := m.get_string(2)
		var doc: Array[String] = []
		var j := i - 1
		while j >= 0:
			var s := lines[j].strip_edges()
			if s.begins_with("##"):
				doc.push_front(_clean(s))
			elif s.begins_with("@export_group") or s.begins_with("@export_subgroup"):
				pass
			else:
				break
			j -= 1
		if not doc.is_empty():
			out[name] = "\n".join(doc).strip_edges()
	return out


## 去掉 `## ` 前缀与文档标记（[b]、[method x] 这类）
static func _clean(s: String) -> String:
	var t := s.trim_prefix("##").strip_edges()
	t = t.replace("[b]", "").replace("[/b]", "").replace("[i]", "").replace("[/i]", "")
	t = TextTemplate.cached_regex("\\[(method|member|constant|signal|enum|param|code)\\s+([^\\]]+)\\]").sub(t, "$2", true)
	return TextTemplate.cached_regex("\\[/?code\\]").sub(t, "", true)
#endregion
