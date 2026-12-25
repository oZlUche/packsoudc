## 内容 id 的改名表（098）：**旧 id → 新 id**。存档只写 id（架构文档 3.1），所以内容改了名，老存档里的
## 道具、标签、信仰就查不到定义了 —— 道具会被容器的 `from_dict` 告警后丢弃、图鉴计数对不上。
## 这里一张静态表就够：改名是内容的事，不是存档格式的事，所以**不进版本链**（[MetaMigrations]）。
##
## 查的时机都是「先按真名查，查不到才问这里」：[method ItemDatabase.get_def]、[method TagRegistry.get_def]、
## [method FaithPower.restore]（旧信仰的点数并进新池子）、[method RunSave.load_chapter] / [method GameFlow.chapter_of]（章节）。
##
## 规矩（测试 `tests/test_save_migration.gd` 守着）：
## - 表里的**新 id 必须存在**（道具在库里、标签登记过、信仰装得回来）；
## - **旧 id 不许再被内容引用**（作者数据里不该再出现老名字），否则就不是改名而是两个东西撞名。
class_name IdAliases
extends RefCounted

## 道具 id：旧 → 新
const ITEMS := {
}

## 173：**删掉了、没有接班的道具**（不是改名）。老存档里读到它时怎么处置（[SaveReconcile]）：
## `{"refund": true, "value": 最后一次的价值}` 折钱（局外进 funds、一局进钱包）/ `{"replace": "<新 id>"}` 换成另一件 / `{"drop": true}` 丢掉。
## 三处（真名、[constant ITEMS]、这里）都查不到的默认也折钱（价值按 0）并写进报告。删道具时**在这里补一行**，
## 内容快照测试（`tests/content/test_content_snapshot.gd`）守着
const RETIRED_ITEMS := {
	# 短护手单手剑只占四格，原大地赐福不再适用，旧档保留剑本体。
	&"imperial_sword_earth": {"replace": "imperial_sword"},
	&"mithril_sword_earth": {"replace": "mithril_sword"},
	&"bloodletter_earth": {"replace": "bloodletter"},     # 放血刀收成 3 格，不再满足大地赐福的 5 格门槛
	&"twin_blades_earth": {"replace": "twin_blades"},     # 双刀收回 4 格（作者 12-25），同上
	&"steel_twin_blades_earth": {"replace": "steel_twin_blades"},
	&"bonefang_twin_blades_earth": {"replace": "bonefang_twin_blades"},
	&"bloodthirst_twin_blades_earth": {"replace": "bloodthirst_twin_blades"},
	&"thunder_bloodthirst_twin_blades_earth": {"replace": "thunder_bloodthirst_twin_blades"},
	&"veteran_twin_blades_earth": {"replace": "veteran_twin_blades"},
	# 作者 10-31「棉甲……一件甲的图怎么可能才 1×1，而且也不该给护盾增加护甲，删除这种错误定位的道具」
	&"gambeson": {"refund": true, "value": 12},
	&"gambeson_nature": {"refund": true, "value": 30},
	&"gambeson_sun": {"refund": true, "value": 30},
	&"aid_pack": {"refund": true, "value": 12},     # 160 补一：腰带道具搬去 belt_skills
	&"smoke_bomb": {"refund": true, "value": 12},     # 同上
	&"smg": {"refund": true, "value": 24},     # 155：冲锋枪删了
	&"sniper": {"refund": true, "value": 300},     # 155：狙击枪删了
	&"mana_crystal": {"refund": true, "value": 24},     # 148：换成三色魔晶石
	&"mana_shard": {"refund": true, "value": 8},     # 同上
	&"blood_flesh_scrap": {"replace": "toad_leg"},     # 394：三件【血肉】占位换成按野兽分的肉
	&"blood_flesh": {"replace": "eel_cut"},     # 同上
	&"blood_flesh_prime": {"replace": "bear_paw"},     # 同上
	&"quartz_cluster_nature": {"replace": "quartz_cluster"},     # 244 补充一：两块宝石去了【自然】、并入魔晶石，自然之神的赐福版跟着没了，换回原件
	&"raw_amber_nature": {"replace": "raw_amber"},     # 同上
	# 250（作者定）：现代道具全删（原本封存，只有老存档里可能还有）
	&"armor": {"refund": true, "value": 120},
	&"high_tier_armor": {"refund": true, "value": 675},
	&"armor_plate": {"refund": true, "value": 12},
	&"battery": {"refund": true, "value": 5},
	&"core": {"refund": true, "value": 375},
	&"crowbar": {"refund": true, "value": 36},
	&"drone": {"refund": true, "value": 120},
	&"mag": {"refund": true, "value": 5},
	&"medkit": {"refund": true, "value": 48},
	&"pistol": {"refund": true, "value": 24},
	&"rifle": {"refund": true, "value": 90},
	&"shotgun": {"refund": true, "value": 90},
	&"stim": {"refund": true, "value": 30},
	# 250：日神赐福从「金属」改成「武器 / 防具 / 盾」，不再是装备的金属件没有日神赐福版了，换回原件
	&"blight_censer_sun": {"replace": "blight_censer"},
	&"brass_gear_sun": {"replace": "brass_gear"},
	&"copper_ingot_sun": {"replace": "copper_ingot"},
	&"copper_ore_sun": {"replace": "copper_ore"},
	&"gear_arm_sun": {"replace": "gear_arm"},
	&"gilded_goblet_sun": {"replace": "gilded_goblet"},
	&"iron_ore_sun": {"replace": "iron_ore"},
	&"mainspring_sun": {"replace": "mainspring"},
	&"nail_keg_sun": {"replace": "nail_keg"},
	&"oil_lamp_sun": {"replace": "oil_lamp"},
	&"pale_shard_sun": {"replace": "pale_shard"},
	&"rivet_box_sun": {"replace": "rivet_box"},
	&"silver_ingot_sun": {"replace": "silver_ingot"},
	&"silver_ore_sun": {"replace": "silver_ore"},
	&"steam_vent_sun": {"replace": "steam_vent"},
	&"steel_ingot_sun": {"replace": "steel_ingot"},
	# 作者 2026-11-30「删掉这个信物设计」：各神的护符（信物）全删，存档里的读档时丢掉（出征时万神院白发的，不折钱）
	&"charm_brute": {"drop": true},
	&"charm_earth": {"drop": true},
	&"charm_hunt": {"drop": true},
	&"charm_nature": {"drop": true},
	&"charm_skill": {"drop": true},
	&"charm_sun": {"drop": true},
	&"strength_sigil": {"drop": true},     # 142 并进了蛮神的护符，护符也删了
}

## 173：形状 / 尺寸 / 是否包变过的道具（id → 哪次、怎么变的）。只是登记：对账层照样把原位放不下的重摆，
## 但改了形状的那次要同时看一眼敌人预设棋盘的 `at`（165）。内容快照测试要求变了形状的都在这里
const RESHAPED := {
	&"roast_meat_1": "美术分支重画放大，1×1 → 2×1 横条",
	&"roast_meat_1_nature": "美术分支重画放大，1×1 → 2×1 横条",
	&"roast_meat_2": "美术分支重画放大，1×1 → 2×1 横条",
	&"roast_meat_2_nature": "美术分支重画放大，1×1 → 2×1 横条",
	&"roast_meat_3": "美术分支重画放大，1×1 → 2×1 横条",
	&"roast_meat_3_nature": "美术分支重画放大，1×1 → 2×1 横条",
	&"roast_meat_4": "美术分支重画放大，1×1 → 2×1 横条",
	&"roast_meat_4_nature": "美术分支重画放大，1×1 → 2×1 横条",
	&"ale": "美术分支重画放大，1×1 → 2×2",
	&"imperial_seal": "美术分支重画放大，1×1 → 2×2",
	&"marble_head": "美术分支重画放大，1×2 → 2×2",
	&"imperial_sword": "单手剑收窄护手，010/010/111/010 → 1/1/1/1",
	&"imperial_sword_brute": "单手剑收窄护手，010/010/111/010 → 1/1/1/1",
	&"imperial_sword_sun": "单手剑收窄护手，010/010/111/010 → 1/1/1/1",
	&"mithril_sword": "单手剑收窄护手，010/010/111/010 → 1/1/1/1",
	&"mithril_sword_brute": "单手剑收窄护手，010/010/111/010 → 1/1/1/1",
	&"mithril_sword_sun": "单手剑收窄护手，010/010/111/010 → 1/1/1/1",
	&"berserker_twin_axes": "武器长度分档，##/## → ##/##/##/##",
	&"berserker_twin_axes_brute": "武器长度分档，##/## → ##/##/##/##",
	&"berserker_twin_axes_sun": "武器长度分档，##/## → ##/##/##/##",
	&"bloodthirst_twin_blades": "双持刀收回交叉（作者 12-25），##/##/## → ##/##",
	&"bloodthirst_twin_blades_brute": "双持刀收回交叉（作者 12-25），##/##/## → ##/##",
	&"bloodthirst_twin_blades_sun": "双持刀收回交叉（作者 12-25），##/##/## → ##/##",
	&"bone_great_axe": "武器长度分档，##/##/## → ###/###/.#./.#./.#./.#.",
	&"bone_great_axe_brute": "武器长度分档，##/##/## → ###/###/.#./.#./.#./.#.",
	&"bone_great_axe_earth": "武器长度分档，##/##/## → ###/###/.#./.#./.#./.#.",
	&"bone_great_axe_sun": "武器长度分档，##/##/## → ###/###/.#./.#./.#./.#.",
	&"bone_great_club": "武器长度分档，##/##/## → ##/##/#./#./#. → ##/#./#./#./#. → #/#/#/#/#",
	&"bone_great_club_brute": "武器长度分档，##/##/## → ##/##/#./#./#. → ##/#./#./#./#. → #/#/#/#/#",
	&"bone_great_club_earth": "武器长度分档，##/##/## → ##/##/#./#./#. → ##/#./#./#./#. → #/#/#/#/#",
	&"bone_great_club_sun": "武器长度分档，##/##/## → ##/##/#./#./#. → ##/#./#./#./#. → #/#/#/#/#",
	&"bone_greatsword": "武器长度分档，##/##/## → .#./.#./.#./.#./###/.#.",
	&"bone_greatsword_brute": "武器长度分档，##/##/## → .#./.#./.#./.#./###/.#.",
	&"bone_greatsword_earth": "武器长度分档，##/##/## → .#./.#./.#./.#./###/.#.",
	&"bone_greatsword_sun": "武器长度分档，##/##/## → .#./.#./.#./.#./###/.#.",
	&"bone_pole_axe": "武器长度分档，#/#/#/# → #/#/#/#/#/#",
	&"bone_pole_axe_brute": "武器长度分档，#/#/#/# → #/#/#/#/#/#",
	&"bone_pole_axe_sun": "武器长度分档，#/#/#/# → #/#/#/#/#/#",
	&"bone_spear": "武器长度分档，#/#/#/# → #/#/#/#/#",
	&"bone_spear_brute": "武器长度分档，#/#/#/# → #/#/#/#/#",
	&"bone_spear_sun": "武器长度分档，#/#/#/# → #/#/#/#/#",
	&"bone_twin_axes": "武器长度分档，##/## → ##/##/##",
	&"bone_twin_axes_brute": "武器长度分档，##/## → ##/##/##",
	&"bone_twin_axes_sun": "武器长度分档，##/## → ##/##/##",
	&"bonecrusher_maul": "武器长度分档，##/##/## → ###/###/.#./.#./.#./.#.",
	&"bonecrusher_maul_brute": "武器长度分档，##/##/## → ###/###/.#./.#./.#./.#.",
	&"bonecrusher_maul_earth": "武器长度分档，##/##/## → ###/###/.#./.#./.#./.#.",
	&"bonecrusher_maul_sun": "武器长度分档，##/##/## → ###/###/.#./.#./.#./.#.",
	&"bonefang_twin_blades": "双持刀收回交叉（作者 12-25），##/##/## → ##/##",
	&"bonefang_twin_blades_brute": "双持刀收回交叉（作者 12-25），##/##/## → ##/##",
	&"bonefang_twin_blades_sun": "双持刀收回交叉（作者 12-25），##/##/## → ##/##",
	&"bonesteel_spear": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"bonesteel_spear_brute": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"bonesteel_spear_earth": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"bonesteel_spear_sun": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"club": "武器长度分档，##/##/## → ##/##/#./#./#. → #/#/#/#/#",
	&"club_brute": "武器长度分档，##/##/## → ##/##/#./#./#. → #/#/#/#/#",
	&"club_earth": "武器长度分档，##/##/## → ##/##/#./#./#. → #/#/#/#/#",
	&"club_sun": "武器长度分档，##/##/## → ##/##/#./#./#. → #/#/#/#/#",
	&"dragonbone_siege_spear": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#/#",
	&"dragonbone_siege_spear_brute": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#/#",
	&"dragonbone_siege_spear_earth": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#/#",
	&"dragonbone_siege_spear_sun": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#/#",
	&"dragoon_lance": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#/#",
	&"dragoon_lance_brute": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#/#",
	&"dragoon_lance_earth": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#/#",
	&"dragoon_lance_sun": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#/#",
	&"felling_axe": "武器长度分档，##/##/## → ###/.#./.#./.#./.#.",
	&"felling_axe_brute": "武器长度分档，##/##/## → ###/.#./.#./.#./.#.",
	&"felling_axe_earth": "武器长度分档，##/##/## → ###/.#./.#./.#./.#.",
	&"felling_axe_sun": "武器长度分档，##/##/## → ###/.#./.#./.#./.#.",
	&"flame_berserker_twin_axes": "武器长度分档，##/## → ##/##/##/##",
	&"flame_berserker_twin_axes_brute": "武器长度分档，##/## → ##/##/##/##",
	&"flame_berserker_twin_axes_sun": "武器长度分档，##/## → ##/##/##/##",
	&"flame_bonesteel_spear": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"flame_bonesteel_spear_brute": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"flame_bonesteel_spear_earth": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"flame_bonesteel_spear_sun": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"flaying_hooks": "武器长度分档，##/## → ##/##/##",
	&"flaying_hooks_brute": "武器长度分档，##/## → ##/##/##",
	&"flaying_hooks_sun": "武器长度分档，##/## → ##/##/##",
	&"frost_dragoon_lance": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#/#",
	&"frost_dragoon_lance_brute": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#/#",
	&"frost_dragoon_lance_earth": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#/#",
	&"frost_dragoon_lance_sun": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#/#",
	&"granite_maul": "武器长度分档，##/##/## → ###/.#./.#./.#./.#.",
	&"granite_maul_brute": "武器长度分档，##/##/## → ###/.#./.#./.#./.#.",
	&"granite_maul_earth": "武器长度分档，##/##/## → ###/.#./.#./.#./.#.",
	&"granite_maul_sun": "武器长度分档，##/##/## → ###/.#./.#./.#./.#.",
	&"great_axe": "武器长度分档，##/##/## → ###/###/.#./.#./.#./.#.",
	&"great_axe_brute": "武器长度分档，##/##/## → ###/###/.#./.#./.#./.#.",
	&"great_axe_earth": "武器长度分档，##/##/## → ###/###/.#./.#./.#./.#.",
	&"great_axe_sun": "武器长度分档，##/##/## → ###/###/.#./.#./.#./.#.",
	&"great_club": "武器长度分档，##/##/## → ##/##/#./#./#. → ##/##/##/#./#. → #/#/#/#/#",
	&"great_club_brute": "武器长度分档，##/##/## → ##/##/#./#./#. → ##/##/##/#./#. → #/#/#/#/#",
	&"great_club_earth": "武器长度分档，##/##/## → ##/##/#./#./#. → ##/##/##/#./#. → #/#/#/#/#",
	&"great_club_sun": "武器长度分档，##/##/## → ##/##/#./#./#. → ##/##/##/#./#. → #/#/#/#/#",
	&"greatsword": "武器长度分档，##/##/## → .#./.#./.#./.#./###/.#.",
	&"greatsword_brute": "武器长度分档，##/##/## → .#./.#./.#./.#./###/.#.",
	&"greatsword_earth": "武器长度分档，##/##/## → .#./.#./.#./.#./###/.#.",
	&"greatsword_sun": "武器长度分档，##/##/## → .#./.#./.#./.#./###/.#.",
	&"guanri": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"guanri_lesser": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"halberd": "武器长度分档，#/#/#/# → #/#/#/#/#/#",
	&"halberd_brute": "武器长度分档，#/#/#/# → #/#/#/#/#/#",
	&"halberd_sun": "武器长度分档，#/#/#/# → #/#/#/#/#/#",
	&"hardwood_spear": "武器长度分档，#/#/#/# → #/#/#/#/#/#",
	&"hardwood_spear_brute": "武器长度分档，#/#/#/# → #/#/#/#/#/#",
	&"hardwood_spear_sun": "武器长度分档，#/#/#/# → #/#/#/#/#/#",
	&"hook_glaive": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"hook_glaive_brute": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"hook_glaive_earth": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"hook_glaive_sun": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"horse_halberd": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"horse_halberd_brute": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"horse_halberd_earth": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"horse_halberd_sun": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"iron_spear": "武器长度分档，#/#/#/# → #/#/#/#/#/#",
	&"iron_spear_brute": "武器长度分档，#/#/#/# → #/#/#/#/#/#",
	&"iron_spear_sun": "武器长度分档，#/#/#/# → #/#/#/#/#/#",
	&"long_spear": "武器长度分档，#/#/#/# → #/#/#/#/#/#",
	&"long_spear_brute": "武器长度分档，#/#/#/# → #/#/#/#/#/#",
	&"long_spear_sun": "武器长度分档，#/#/#/# → #/#/#/#/#/#",
	&"monster_hunter_spear": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"monster_hunter_spear_brute": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"monster_hunter_spear_earth": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"monster_hunter_spear_sun": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"pendulum_blade": "武器长度分档，#/#/# → #/#/#/#/#",
	&"pendulum_blade_brute": "武器长度分档，#/#/# → #/#/#/#/#",
	&"pendulum_blade_sun": "武器长度分档，#/#/# → #/#/#/#/#",
	&"pole_axe": "武器长度分档，#/#/#/# → #/#/#/#/#/#",
	&"pole_axe_brute": "武器长度分档，#/#/#/# → #/#/#/#/#/#",
	&"pole_axe_sun": "武器长度分档，#/#/#/# → #/#/#/#/#/#",
	&"short_spear": "武器长度分档，#/#/#/# → #/#/#/#/#",
	&"short_spear_brute": "武器长度分档，#/#/#/# → #/#/#/#/#",
	&"short_spear_sun": "武器长度分档，#/#/#/# → #/#/#/#/#",
	&"shuangsheng": "武器长度分档，##/## → ##/##/##/##",
	&"shuangsheng_lesser": "武器长度分档，##/## → ##/##/##/##",
	&"siege_hammer": "武器长度分档，##/##/## → ###/###/.#./.#./.#./.#.",
	&"siege_hammer_brute": "武器长度分档，##/##/## → ###/###/.#./.#./.#./.#.",
	&"siege_hammer_earth": "武器长度分档，##/##/## → ###/###/.#./.#./.#./.#.",
	&"siege_hammer_sun": "武器长度分档，##/##/## → ###/###/.#./.#./.#./.#.",
	&"siege_spear": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#/#",
	&"siege_spear_brute": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#/#",
	&"siege_spear_earth": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#/#",
	&"siege_spear_sun": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#/#",
	&"spiked_club": "武器长度分档，##/##/## → ##/##/#./#./#. → .#./###/.#./.#./.#. → .#./###/###/.#./.#. → ###/###/.#./.#./.#.",
	&"spiked_club_brute": "武器长度分档，##/##/## → ##/##/#./#./#. → .#./###/.#./.#./.#. → .#./###/###/.#./.#. → ###/###/.#./.#./.#.",
	&"spiked_club_earth": "武器长度分档，##/##/## → ##/##/#./#./#. → .#./###/.#./.#./.#. → .#./###/###/.#./.#. → ###/###/.#./.#./.#.",
	&"spiked_club_sun": "武器长度分档，##/##/## → ##/##/#./#./#. → .#./###/.#./.#./.#. → .#./###/###/.#./.#. → ###/###/.#./.#./.#.",
	&"steel_great_axe": "武器长度分档，##/##/## → ###/###/.#./.#./.#./.#.",
	&"steel_great_axe_brute": "武器长度分档，##/##/## → ###/###/.#./.#./.#./.#.",
	&"steel_great_axe_earth": "武器长度分档，##/##/## → ###/###/.#./.#./.#./.#.",
	&"steel_great_axe_sun": "武器长度分档，##/##/## → ###/###/.#./.#./.#./.#.",
	&"steel_greatsword": "武器长度分档，##/##/## → .#./.#./.#./.#./###/.#.",
	&"steel_greatsword_brute": "武器长度分档，##/##/## → .#./.#./.#./.#./###/.#.",
	&"steel_greatsword_earth": "武器长度分档，##/##/## → .#./.#./.#./.#./###/.#.",
	&"steel_greatsword_sun": "武器长度分档，##/##/## → .#./.#./.#./.#./###/.#.",
	&"steel_spear": "武器长度分档，#/#/#/# → #/#/#/#/#/#",
	&"steel_spear_brute": "武器长度分档，#/#/#/# → #/#/#/#/#/#",
	&"steel_spear_sun": "武器长度分档，#/#/#/# → #/#/#/#/#/#",
	&"steel_twin_axes": "武器长度分档，##/## → ##/##/##",
	&"steel_twin_axes_brute": "武器长度分档，##/## → ##/##/##",
	&"steel_twin_axes_sun": "武器长度分档，##/## → ##/##/##",
	&"steel_twin_blades": "双持刀收回交叉（作者 12-25），##/##/## → ##/##",
	&"steel_twin_blades_brute": "双持刀收回交叉（作者 12-25），##/##/## → ##/##",
	&"steel_twin_blades_sun": "双持刀收回交叉（作者 12-25），##/##/## → ##/##",
	&"stone_maul": "武器长度分档，##/##/## → ###/.#./.#./.#./.#.",
	&"stone_maul_brute": "武器长度分档，##/##/## → ###/.#./.#./.#./.#.",
	&"stone_maul_earth": "武器长度分档，##/##/## → ###/.#./.#./.#./.#.",
	&"stone_maul_sun": "武器长度分档，##/##/## → ###/.#./.#./.#./.#.",
	&"thunder_bloodthirst_twin_blades": "双持刀收回交叉（作者 12-25），##/##/## → ##/##",
	&"thunder_bloodthirst_twin_blades_brute": "双持刀收回交叉（作者 12-25），##/##/## → ##/##",
	&"thunder_bloodthirst_twin_blades_sun": "双持刀收回交叉（作者 12-25），##/##/## → ##/##",
	&"thunder_horse_halberd": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"thunder_horse_halberd_brute": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"thunder_horse_halberd_earth": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"thunder_horse_halberd_sun": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#",
	&"thunder_siege_spear": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#/#",
	&"thunder_siege_spear_brute": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#/#",
	&"thunder_siege_spear_earth": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#/#",
	&"thunder_siege_spear_sun": "武器长度分档，#/#/#/#/# → #/#/#/#/#/#/#/#",
	&"twin_axes": "武器长度分档，##/## → ##/##/##",
	&"twin_axes_brute": "武器长度分档，##/## → ##/##/##",
	&"twin_axes_sun": "武器长度分档，##/## → ##/##/##",
	&"twin_blades": "两把匕首交叉（作者 12-25），##/##/## → ##/##",
	&"twin_blades_brute": "两把匕首交叉（作者 12-25），##/##/## → ##/##",
	&"twin_blades_sun": "两把匕首交叉（作者 12-25），##/##/## → ##/##",
	&"veteran_twin_blades": "双持刀收回交叉（作者 12-25），##/##/##/## → ##/##",
	&"veteran_twin_blades_brute": "双持刀收回交叉（作者 12-25），##/##/##/## → ##/##",
	&"veteran_twin_blades_sun": "双持刀收回交叉（作者 12-25），##/##/##/## → ##/##",
	&"viper_twin_stingers": "武器长度分档，##/## → ##/##/##",
	&"viper_twin_stingers_brute": "武器长度分档，##/## → ##/##/##",
	&"viper_twin_stingers_sun": "武器长度分档，##/## → ##/##/##",
	&"warhammer": "武器长度分档，###/.#./.#. → ###/.#./.#./.#./.#.",
	&"warhammer_brute": "武器长度分档，###/.#./.#. → ###/.#./.#./.#./.#.",
	&"warhammer_earth": "武器长度分档，###/.#./.#. → ###/.#./.#./.#./.#.",
	&"warhammer_sun": "武器长度分档，###/.#./.#. → ###/.#./.#./.#./.#.",
	&"blessed_longbow": "武器轮廓复验，11/10/10/10/11 → 11/11/11/11/11",
	&"bloodletter": "武器轮廓复验，01/01/11/01 → 1/1/1",
	&"bloodletter_brute": "武器轮廓复验，01/01/11/01 → 1/1/1",
	&"bloodletter_sun": "武器轮廓复验，01/01/11/01 → 1/1/1",
	&"composite_bow": "武器轮廓复验，11/10/10/11 → 11/11/11/11",
	&"composite_bow_brute": "武器轮廓复验，11/10/10/11 → 11/11/11/11",
	&"composite_bow_earth": "武器轮廓复验，11/10/10/11 → 11/11/11/11",
	&"composite_bow_sun": "武器轮廓复验，11/10/10/11 → 11/11/11/11",
	&"decapitator_blade": "武器轮廓复验，11/11/11 → 11/11/11/11 → 11/11/11/11/10/10",
	&"decapitator_blade_brute": "武器轮廓复验，11/11/11 → 11/11/11/11 → 11/11/11/11/10/10",
	&"decapitator_blade_earth": "武器轮廓复验，11/11/11 → 11/11/11/11 → 11/11/11/11/10/10",
	&"decapitator_blade_sun": "武器轮廓复验，11/11/11 → 11/11/11/11 → 11/11/11/11/10/10",
	&"festering_blade": "武器轮廓复验，10/11/10 → 1/1/1",
	&"festering_blade_brute": "武器轮廓复验，10/11/10 → 1/1/1",
	&"festering_blade_sun": "武器轮廓复验，10/11/10 → 1/1/1",
	&"flame_composite_bow": "武器轮廓复验，11/10/10/11 → 11/11/11/11",
	&"flame_composite_bow_brute": "武器轮廓复验，11/10/10/11 → 11/11/11/11",
	&"flame_composite_bow_earth": "武器轮廓复验，11/10/10/11 → 11/11/11/11",
	&"flame_composite_bow_sun": "武器轮廓复验，11/10/10/11 → 11/11/11/11",
	&"horn_bow": "武器轮廓复验，11/10/11 → 11/11/11",
	&"horn_bow_brute": "武器轮廓复验，11/10/11 → 11/11/11",
	&"horn_bow_earth": "武器轮廓复验，11/10/11 → 11/11/11",
	&"horn_bow_sun": "武器轮廓复验，11/10/11 → 11/11/11",
	&"longbow": "武器轮廓复验，11/10/10/11 → 11/11/11/11",
	&"longbow_brute": "武器轮廓复验，11/10/10/11 → 11/11/11/11",
	&"longbow_earth": "武器轮廓复验，11/10/10/11 → 11/11/11/11",
	&"longbow_nature": "武器轮廓复验，11/10/10/11 → 11/11/11/11",
	&"longbow_sun": "武器轮廓复验，11/10/10/11 → 11/11/11/11",
	&"serpent_fang_bow": "武器轮廓复验，11/10/10/11 → 11/11/11/11",
	&"serpent_fang_bow_brute": "武器轮廓复验，11/10/10/11 → 11/11/11/11",
	&"serpent_fang_bow_earth": "武器轮廓复验，11/10/10/11 → 11/11/11/11",
	&"serpent_fang_bow_sun": "武器轮廓复验，11/10/10/11 → 11/11/11/11",
	&"shortbow": "武器轮廓复验，11/10/11 → 11/11/11",
	&"shortbow_brute": "武器轮廓复验，11/10/11 → 11/11/11",
	&"shortbow_earth": "武器轮廓复验，11/10/11 → 11/11/11",
	&"shortbow_nature": "武器轮廓复验，11/10/11 → 11/11/11",
	&"shortbow_sun": "武器轮廓复验，11/10/11 → 11/11/11",
	&"steel_bow": "武器轮廓复验，11/10/10/11 → 11/11/11/11",
	&"steel_bow_brute": "武器轮廓复验，11/10/10/11 → 11/11/11/11",
	&"steel_bow_earth": "武器轮廓复验，11/10/10/11 → 11/11/11/11",
	&"steel_bow_sun": "武器轮廓复验，11/10/10/11 → 11/11/11/11",
	&"vanguard_greatsword": "武器轮廓复验，11/11/11 → 11/11/11/11 → 010/010/010/010/111/010",
	&"vanguard_greatsword_brute": "武器轮廓复验，11/11/11 → 11/11/11/11 → 010/010/010/010/111/010",
	&"vanguard_greatsword_earth": "武器轮廓复验，11/11/11 → 11/11/11/11 → 010/010/010/010/111/010",
	&"vanguard_greatsword_sun": "武器轮廓复验，11/11/11 → 11/11/11/11 → 010/010/010/010/111/010",
	&"bitter_root": "行囊药剂已改为竖向两格，补登记",
	&"bitter_root_nature": "跟苦艮根一起改为竖向两格",
	&"bengshan": "行囊武器重绘，111/111/111 → 111/111/010/010/010 → 111/111/010/010/010/010/010",
	&"bengshan_lesser": "行囊武器重绘，111/111/111 → 111/111/010/010/010 → 111/111/010/010/010/010/010",
	&"boneiron_club": "行囊武器重绘，111/111/111 → 11/11/11/11 → 11/11/10/10/10/10 → #/#/#/#/#/#",
	&"boneiron_club_brute": "行囊武器重绘，111/111/111 → 11/11/11/11 → 11/11/10/10/10/10 → #/#/#/#/#/#",
	&"boneiron_club_earth": "行囊武器重绘，111/111/111 → 11/11/11/11 → 11/11/10/10/10/10 → #/#/#/#/#/#",
	&"boneiron_club_sun": "行囊武器重绘，111/111/111 → 11/11/11/11 → 11/11/10/10/10/10 → #/#/#/#/#/#",
	&"bonesteel_greatsword": "行囊武器重绘，111/111/111 → 010/010/010/111/010 → 010/010/010/010/111/010",
	&"bonesteel_greatsword_brute": "行囊武器重绘，111/111/111 → 010/010/010/111/010 → 010/010/010/010/111/010",
	&"bonesteel_greatsword_earth": "行囊武器重绘，111/111/111 → 010/010/010/111/010 → 010/010/010/010/111/010",
	&"bonesteel_greatsword_sun": "行囊武器重绘，111/111/111 → 010/010/010/111/010 → 010/010/010/010/111/010",
	&"execution_blade": "武器轮廓复验，111/111/111 → 11/11/11/10/10 → 11/11/11/11 → 11/11/11/11/10/10",
	&"execution_blade_brute": "武器轮廓复验，111/111/111 → 11/11/11/10/10 → 11/11/11/11 → 11/11/11/11/10/10",
	&"execution_blade_earth": "武器轮廓复验，111/111/111 → 11/11/11/10/10 → 11/11/11/11 → 11/11/11/11/10/10",
	&"execution_blade_sun": "武器轮廓复验，111/111/111 → 11/11/11/10/10 → 11/11/11/11 → 11/11/11/11/10/10",
	&"executioner_axe": "行囊武器重绘，111/111/111 → 111/111/010/010 → 111/111/010/010/010/010",
	&"executioner_axe_brute": "行囊武器重绘，111/111/111 → 111/111/010/010 → 111/111/010/010/010/010",
	&"executioner_axe_earth": "行囊武器重绘，111/111/111 → 111/111/010/010 → 111/111/010/010/010/010",
	&"executioner_axe_sun": "行囊武器重绘，111/111/111 → 111/111/010/010 → 111/111/010/010/010/010",
	&"flame_execution_blade": "武器轮廓复验，111/111/111 → 11/11/11/10/10 → 11/11/11/11 → 11/11/11/11/10/10",
	&"flame_execution_blade_brute": "武器轮廓复验，111/111/111 → 11/11/11/10/10 → 11/11/11/11 → 11/11/11/11/10/10",
	&"flame_execution_blade_earth": "武器轮廓复验，111/111/111 → 11/11/11/10/10 → 11/11/11/11 → 11/11/11/11/10/10",
	&"flame_execution_blade_sun": "武器轮廓复验，111/111/111 → 11/11/11/10/10 → 11/11/11/11 → 11/11/11/11/10/10",
	&"flame_executioner_axe": "行囊武器重绘，111/111/111 → 111/111/010/010 → 111/111/010/010/010/010",
	&"flame_executioner_axe_brute": "行囊武器重绘，111/111/111 → 111/111/010/010 → 111/111/010/010/010/010",
	&"flame_executioner_axe_earth": "行囊武器重绘，111/111/111 → 111/111/010/010 → 111/111/010/010/010/010",
	&"flame_executioner_axe_sun": "行囊武器重绘，111/111/111 → 111/111/010/010 → 111/111/010/010/010/010",
	&"flame_meteor_maul": "行囊武器重绘，111/111/111 → 111/111/010/010/010 → 111/111/010/010/010/010",
	&"flame_meteor_maul_brute": "行囊武器重绘，111/111/111 → 111/111/010/010/010 → 111/111/010/010/010/010",
	&"flame_meteor_maul_earth": "行囊武器重绘，111/111/111 → 111/111/010/010/010 → 111/111/010/010/010/010",
	&"flame_meteor_maul_sun": "行囊武器重绘，111/111/111 → 111/111/010/010/010 → 111/111/010/010/010/010",
	&"frost_bonesteel_greatsword": "行囊武器重绘，111/111/111 → 010/010/010/111/010 → 010/010/010/010/111/010",
	&"frost_bonesteel_greatsword_brute": "行囊武器重绘，111/111/111 → 010/010/010/111/010 → 010/010/010/010/111/010",
	&"frost_bonesteel_greatsword_earth": "行囊武器重绘，111/111/111 → 010/010/010/111/010 → 010/010/010/010/111/010",
	&"frost_bonesteel_greatsword_sun": "行囊武器重绘，111/111/111 → 010/010/010/111/010 → 010/010/010/010/111/010",
	&"meteor_maul": "行囊武器重绘，111/111/111 → 111/111/010/010/010 → 111/111/010/010/010/010",
	&"meteor_maul_brute": "行囊武器重绘，111/111/111 → 111/111/010/010/010 → 111/111/010/010/010/010",
	&"meteor_maul_earth": "行囊武器重绘，111/111/111 → 111/111/010/010/010 → 111/111/010/010/010/010",
	&"meteor_maul_sun": "行囊武器重绘，111/111/111 → 111/111/010/010/010 → 111/111/010/010/010/010",
	&"thunder_boneiron_club": "行囊武器重绘，111/111/111 → 11/11/11/11 → 11/11/10/10/10/10 → #/#/#/#/#/#",
	&"thunder_boneiron_club_brute": "行囊武器重绘，111/111/111 → 11/11/11/11 → 11/11/10/10/10/10 → #/#/#/#/#/#",
	&"thunder_boneiron_club_earth": "行囊武器重绘，111/111/111 → 11/11/11/11 → 11/11/10/10/10/10 → #/#/#/#/#/#",
	&"thunder_boneiron_club_sun": "行囊武器重绘，111/111/111 → 11/11/11/11 → 11/11/10/10/10/10 → #/#/#/#/#/#",
	&"crude_bow": "行囊武器重绘，11/10/11 → 11/11/11",
	&"crude_bow_brute": "行囊武器重绘，11/10/11 → 11/11/11",
	&"crude_bow_earth": "行囊武器重绘，11/10/11 → 11/11/11",
	&"crude_bow_sun": "行囊武器重绘，11/10/11 → 11/11/11",
	&"crude_bow_nature": "行囊武器重绘，11/10/11 → 11/11/11",
	&"shortsword": "143：挪位并改成 T 形",
	&"mithril_ingot": "252 补充一：1 格 → 1×2 横条（锭是长条）",
	&"silver_ingot": "252 补充一：1 格 → 1×2 横条（锭是长条）",
	&"steel_ingot": "252 补充一：1 格 → 1×2 横条（锭是长条）",
	&"copper_ingot": "252 补充一：1 格 → 1×2 横条（锭是长条）",
	&"quartz_cluster": "246 补充四：2×2 → 1×2 横条（魔晶石只有 1×1 / 1×2）",
	&"plate_cuirass": "366：10 格 → 8 格（111/111/101），护甲收小到能放进一个 3×3 包",
	&"plate_cuirass_earth": "366：跟板甲一起 10 格 → 8 格",
	&"plate_cuirass_nature": "366：跟板甲一起 10 格 → 8 格",
	&"plate_cuirass_sun": "366：跟板甲一起 10 格 → 8 格",
	&"leather_armor": "v7.55 测试：4×2 → 3×2（6 格不变），护甲都要能放进一个 3×3 包",
	&"leather_armor_earth": "跟皮甲一起 4×2 → 3×2",
	&"leather_armor_nature": "跟皮甲一起 4×2 → 3×2",
	&"leather_armor_sun": "跟皮甲一起 4×2 → 3×2",
}

## 173：道具 `state` 里改过名的键：旧 → 新（对账时统一改，未知键原样留着）
const STATE_KEYS := {}

## 173：标签 / 信仰 / 章节 / 敌人里删掉、没有接班的 id（种类 → id 列表）。内容快照测试要求消失的 id 要么在改名表、要么在这里
const RETIRED := {
	# 250（作者定）：用途一类拆成类别轴后退掉的、十个材质（改成 ItemDef.material 字段）、借标签表的能力 id
	"tags": [&"gear", &"gear_plug", &"tool", &"bow", &"gun", &"sigil", &"faith", &"faith_anchor", &"relic", &"trophy", &"blessed", &"enchanted",
		&"node_tooltips", &"metal", &"wood", &"leather", &"cloth", &"bone", &"stone", &"gem", &"clay", &"flesh", &"herb"],
	"faiths": [],
	"chapters": [&"prologue_3"],     # 377（作者 11-22）：序章三删了，解锁链改接序章二
	"enemies": [],
}

## 标签：旧 → 新。093 把暴力之神 / 太阳与火之神并成蛮神 / 日神，道具上的对象标签跟着改
const TAGS := {
	&"faith:violence": &"faith:brute",
	&"faith:sunfire": &"faith:sun",
}

## 信仰 id：旧 → 新（093 的合并改名）
const FAITHS := {
	&"violence": &"brute",
	&"sunfire": &"sun",
}

## 章节 id：旧 → 新（114：序章之后只有自由模式，第一章改名）
const CHAPTERS := {
	&"chapter_01": &"free_mode",
}

## 地图节点类型：旧 → 新（175 补充二：独立的铸炉点撤掉，铸炉并进休息点；老存档里的铸炉点按休息点读，[SaveReconcile]）
const NODE_TYPES := {
	&"forge": &"rest",
}


## 一张表里查一次（没有就原样返回）。只查一跳：改名表里不许串成链（a → b、b → c 就把 a 直接写成 c）
static func resolve(table: Dictionary, id: StringName) -> StringName:
	return table.get(id, id)


static func item(id: StringName) -> StringName:
	return resolve(ITEMS, id)


static func tag(id: StringName) -> StringName:
	return resolve(TAGS, id)


static func faith(id: StringName) -> StringName:
	return resolve(FAITHS, id)


static func chapter(id: StringName) -> StringName:
	return resolve(CHAPTERS, id)


## 改名成 [param id] 的那些老名字（局外进度里按章节记的账，老名字下的也算）
static func old_names(table: Dictionary, id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for old in table:
		if table[old] == id:
			out.append(old)
	return out


## 这个 id 是不是被改过名的老名字
static func renamed(table: Dictionary, id: StringName) -> bool:
	return table.has(id)
