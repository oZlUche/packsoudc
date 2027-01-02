## SCAV-MAKE-01【临时拼装】的成品：三件材料、零件封在里面，照蓝图变成一件装备（docs/plans/2026-12-19-scavenger-blueprints.md）。
##
## 成品是七件底子道具（`makeshift_*`）之一，只在这一趟里用；这一件的形状、重量、战斗表按投料现配，写在它私有的定义上，读档照 [constant KEY] 还原。
## 原件整件封在 [constant KEY] 的 `parts` 里（编号、词条、来历都在），[method members] 照原编号还原。
## 能不能做、做、离场时原件去哪，在 `core/run/scavenger_make.gd`
class_name Makeshift
extends RefCounted

const KEY := "makeshift"

const BLADE := "单手武器"
const BUCKLER := "小盾牌"
const CHARM := "配件"
const CLEAVER := "双手武器"
const BOW := "远程武器"
const VEST := "护甲"
const RELIC := "特殊装备"

## 蓝图 → 底子道具
const BASE := {
	BLADE: &"makeshift_blade", BUCKLER: &"makeshift_buckler", CHARM: &"makeshift_charm", CLEAVER: &"makeshift_cleaver",
	BOW: &"makeshift_bow", VEST: &"makeshift_vest", RELIC: &"makeshift_relic",
}
const WEAPONS: Array[String] = [BLADE, CLEAVER, BOW]

## 有专属动作的（盖过它的材质）
const SPECIAL: Array[String] = [MakeshiftRules.CLASP, MakeshiftRules.PIN, MakeshiftRules.NAILS, MakeshiftRules.GEAR, MakeshiftRules.GLAND]
const MATERIALS := {
	"metal": MakeshiftRules.METAL, "wood": MakeshiftRules.WOOD, "cloth": MakeshiftRules.CLOTH, "leather": MakeshiftRules.LEATHER,
	"gem": MakeshiftRules.GEM, "flesh": MakeshiftRules.TISSUE, "bone": MakeshiftRules.TISSUE, "herb": MakeshiftRules.TISSUE,
}

const TEXT := {
	"slots": {
		BLADE: {"zh": ["主体", "接合", "握柄"], "en": ["Body", "Joint", "Grip"]},
		CLEAVER: {"zh": ["主体", "接合", "握柄"], "en": ["Body", "Joint", "Grip"]},
		BOW: {"zh": ["主体", "接合", "握柄"], "en": ["Body", "Joint", "Grip"]},
		BUCKLER: {"zh": ["盾面", "包边", "握把"], "en": ["Face", "Rim", "Handle"]},
		VEST: {"zh": ["甲面", "衬里", "系带"], "en": ["Plate", "Lining", "Straps"]},
		CHARM: {"zh": ["主体", "接合", "系带"], "en": ["Body", "Joint", "Strap"]},
		RELIC: {"zh": ["主体", "接合", "系带"], "en": ["Body", "Joint", "Strap"]},
	},
	"names": {
		BLADE: "One-handed weapon", BUCKLER: "Small shield", CHARM: "Attachment", CLEAVER: "Two-handed weapon", BOW: "Ranged weapon",
		VEST: "Armor", RELIC: "Special gear",
	},
	"values": {
		BLADE: {"zh": ["每击伤害 %s", "冷却 %s 秒", "每击消耗 %s 点耐力"], "en": ["%s damage per hit", "strikes every %ss", "%s Stamina per hit"]},
		CLEAVER: {"zh": ["每击伤害 %s", "冷却 %s 秒", "每击消耗 %s 点耐力"], "en": ["%s damage per hit", "strikes every %ss", "%s Stamina per hit"]},
		BOW: {"zh": ["每击伤害 %s", "冷却 %s 秒", "每击消耗 %s 点耐力"], "en": ["%s damage per hit", "strikes every %ss", "%s Stamina per hit"]},
		BUCKLER: {"zh": ["格挡 %s", "开战时获得生命上限 %s%% 的护甲", "首次格挡后恢复已损耐力的 %s%%"],
			"en": ["Block %s", "armor equal to %s%% of max Health at battle start", "first block restores %s%% of missing Stamina"]},
		VEST: {"zh": ["开战时获得生命上限 %s%% 的护甲", "每场战斗前 %s 次损失护甲时触发", "每次恢复本次损失护甲的 %s%%"],
			"en": ["armor equal to %s%% of max Health at battle start", "works the first %s times armor is knocked off", "restores %s%% of the armor lost each time"]},
		CHARM: {"zh": ["正上方武器的直接伤害 +%s%%", "仅对该武器每场战斗的前 %s 次出手生效", "该武器首次出手的等待时间缩短 %s%%"],
			"en": ["direct damage of the weapon right above +%s%%", "for its first %s strikes each battle", "its first wait is %s%% shorter"]},
		RELIC: {"zh": ["己方武器每出手 4 次，恢复已损耐力的 %s%%", "每场战斗限 %s 次", "每次额外恢复已损生命的 %s%%"],
			"en": ["every 4 strikes by your weapons restore %s%% of missing Stamina", "up to %s times per battle", "each time also restores %s%% of missing Health"]},
	},
	"weapon_act": {
		MakeshiftRules.METAL: {"zh": "命中有护甲的目标时，这一击伤害 +10%", "en": "+10% damage against armored targets"},
		MakeshiftRules.WOOD: {"zh": "耐力消耗 −10%", "en": "costs 10% less Stamina"},
		MakeshiftRules.CLOTH: {"zh": "首次出手的等待时间缩短 20%", "en": "first wait 20% shorter"},
		MakeshiftRules.LEATHER: {"zh": "命中后返还本次耐力消耗的 10%", "en": "hits refund 10% of the Stamina spent"},
		MakeshiftRules.GEM: {"zh": "每第 3 次出手附加 15% 雷电伤害", "en": "every 3rd strike adds 15% lightning damage"},
		MakeshiftRules.TISSUE: {"zh": "首次命中时，恢复相当于对手本次生命损失 15% 的生命", "en": "first hit heals 15% of the Health it takes"},
		MakeshiftRules.PIN: {"zh": "每次出手分两段，各造成 50% 伤害", "en": "each strike lands twice at 50%"},
		MakeshiftRules.NAILS: {"zh": "命中时造成 75% 伤害，1 秒后造成剩余 25%", "en": "75% on hit, the other 25% a second later"},
		MakeshiftRules.GEAR: {"zh": "每第 3 次出手提前 25%", "en": "every 3rd strike comes 25% sooner"},
		MakeshiftRules.GLAND: {"zh": "命中时使对手获得 1 层【灼烧】", "en": "hits apply 1 Scorch"},
	},
	"shield_act": {
		MakeshiftRules.METAL: {"zh": "首次格挡时，反弹本次格挡伤害的 10%", "en": "first block reflects 10% of the damage blocked"},
		MakeshiftRules.WOOD: {"zh": "首次格挡时，额外恢复已损耐力的 10%", "en": "first block restores another 10% of missing Stamina"},
		MakeshiftRules.CLOTH: {"zh": "首次被命中前，受到攻击时有 5% 概率闪避", "en": "5% chance to dodge until first hit"},
		MakeshiftRules.LEATHER: {"zh": "首次格挡时，恢复相当于本次格挡伤害 25% 的生命", "en": "first block heals 25% of the damage blocked"},
		MakeshiftRules.GEM: {"zh": "首次受到火焰、冰霜或雷电伤害时，减免 20%", "en": "first fire, ice or lightning damage taken −20%"},
		MakeshiftRules.TISSUE: {"zh": "首次格挡时，恢复已损生命的 5%", "en": "first block restores 5% of missing Health"},
		MakeshiftRules.PIN: {"zh": "开战护甲的 50% 延至首次格挡时获得", "en": "half of the opening armor comes at the first block"},
		MakeshiftRules.NAILS: {"zh": "首次格挡时，反弹本次格挡伤害的 25%", "en": "first block reflects 25% of the damage blocked"},
		MakeshiftRules.GEAR: {"zh": "首次格挡后，下次格挡 +50%", "en": "after the first block, the next blocks 50% more"},
		MakeshiftRules.GLAND: {"zh": "每次格挡时使攻击者获得 1 层【灼烧】", "en": "each block applies 1 Scorch to the attacker"},
	},
	"gear2": {"zh": "连续出手时，冷却每次缩短 5%，最多缩短 20%。因耐力不足未能出手时重置", "en": "each strike in a row shortens the wait 5% more (up to 20%) until one is missed for lack of Stamina"},
	"gear3": {"zh": "每第 4 次出手不消耗耐力", "en": "every 4th strike costs no Stamina"},
	"line": {"zh": "%s（%s）：%s", "en": "%s (%s): %s"},
	"join": {"zh": "；", "en": "; "},
	"sealed": {"zh": "临时拼装，离场时还原为原材料", "en": "Put together on the spot; turns back into its parts when you leave"},
}


## 每张蓝图做出来的是什么装备
const TAGS := {
	BLADE: [&"weapon", &"melee", &"one_hand"], BUCKLER: [&"shield"], CHARM: [&"trinket"], CLEAVER: [&"weapon", &"melee", &"two_hand"],
	BOW: [&"weapon", &"ranged"], VEST: [&"armor"], RELIC: [&"trinket"],
}


static func is_product(inst: ItemInstance) -> bool:
	return inst != null and inst.state.get(KEY) is Dictionary


static func is_weapon(blue: String) -> bool:
	return WEAPONS.has(blue)


## 一件投料放在第 [param slot] 个位置（0 起）是什么动作；空 = 只给品质
static func act_of(def: ItemDef, blue: String, slot: int) -> String:
	if def == null:
		return ""
	if slot == 0 and (is_weapon(blue) or blue == BUCKLER):
		var id := String(def.id)
		return id if SPECIAL.has(id) else String(MATERIALS.get(def.material, ""))
	if slot > 0 and is_weapon(blue) and String(def.id) == MakeshiftRules.GEAR:
		return MakeshiftRules.GEAR
	return ""


## 成品的数据。[param defs] = 三个位置各是什么，[param numbers] = AssemblyQuality.preview 的结果（品质、数值、重量）。没有封原件
static func plan(blue: String, defs: Array[ItemDef], numbers: Dictionary) -> Dictionary:
	if not BASE.has(blue) or defs.size() != 3 or numbers.is_empty():
		return {}
	var slots: Array = []
	var low := 99
	for i in 3:
		slots.append({"name": defs[i].display_name, "names": defs[i].display_names.duplicate(), "act": act_of(defs[i], blue, i)})
		low = mini(low, defs[i].rarity)
	return {"blue": blue, "q": (numbers["q"] as Array).duplicate(), "values": (numbers["values"] as Array).duplicate(),
		"weight": int(numbers["weight"]), "rarity": low, "slots": slots, "parts": []}


## 照 [param data] 把一件底子道具的定义配成这一件的
static func build(base: ItemDef, data: Dictionary) -> ItemDef:
	var def := base.duplicate() as ItemDef
	var tags: Array[StringName] = []
	tags.assign(base.tags + (TAGS[data["blue"]] as Array))     # 底子只带【只在本趟有用】这一类；是什么装备由蓝图定
	def.tags = tags
	def.weight = maxi(1, int(data["weight"]))
	def.rarity = int(data["rarity"])
	var v: Array = data["values"]
	var acts: Array = (data["slots"] as Array).map(func(s: Dictionary) -> String: return String(s["act"]))
	match String(data["blue"]):
		BLADE, CLEAVER, BOW:
			var bow := String(data["blue"]) == BOW
			def.combat = MakeshiftRules.weapon(v, acts[0], acts[1] == MakeshiftRules.GEAR, acts[2] == MakeshiftRules.GEAR, bow)
			if bow:
				def.adjacency = MakeshiftRules.bow_adjacency()
		BUCKLER:
			def.combat = MakeshiftRules.shield(v, acts[0])
		VEST:
			def.combat = MakeshiftRules.armor(v)
		CHARM:
			def.combat = MakeshiftRules.charm(v)
			def.adjacency = MakeshiftRules.charm_adjacency(v)
		RELIC:
			def.combat = MakeshiftRules.relic(v)
	return def


## 做一件：[param parts] = 三件原件（已经从棋盘拿下来的）
static func make(base: ItemDef, data: Dictionary, parts: Array[ItemInstance]) -> ItemInstance:
	if base == null or data.is_empty() or parts.size() != 3:
		return null
	var full := data.duplicate(true)
	full["parts"] = parts.map(func(p: ItemInstance) -> Dictionary: return p.to_dict())
	var inst := ItemInstance.create(base)
	inst.state[KEY] = full
	inst.def = build(base, full)
	return inst


## 读档：照记下的数把定义配回来，封着的原件占住自己的编号
static func restore(inst: ItemInstance) -> void:
	if not is_product(inst) or inst.def == null:
		return
	var data: Dictionary = MapGraph.normalize(inst.state[KEY])
	inst.state[KEY] = data
	inst.def = build(inst.def, data)
	for row: Dictionary in data["parts"]:
		ItemInstance.reserve_uid_above(int(row.get("uid", 0)))
		for m in (row.get("state", {}) as Dictionary).get("bundle_members", []):
			ItemInstance.reserve_uid_above(int(m))


## 封着的原件，照原编号还原成实例（不动成品）
static func members(inst: ItemInstance, items: ItemDatabase) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if not is_product(inst) or items == null:
		return out
	for row: Dictionary in inst.state[KEY]["parts"]:
		var it := ItemInstance.from_dict(row, items)
		if it != null:
			out.append(it)
	return out


#region 字
static func tx(table: Variant) -> Variant:
	return (table as Dictionary).get(UiText.lang, (table as Dictionary)["zh"])


static func blue_name(blue: String) -> String:
	return blue if UiText.lang == "zh" else String(TEXT["names"].get(blue, blue))


static func slot_name(blue: String, slot: int) -> String:
	return String((tx(TEXT["slots"][blue]) as Array)[slot])


## 一个动作的一句话；没有动作 = 空串
static func act_text(blue: String, slot: int, act: String) -> String:
	if slot == 0:
		var table: Dictionary = TEXT["weapon_act" if is_weapon(blue) else "shield_act"]
		return String(tx(table[act])) if table.has(act) else ""
	return String(tx(TEXT["gear%d" % (slot + 1)])) if act == MakeshiftRules.GEAR else ""


## 第 [param slot] 个位置给了什么：数，加上动作
static func gives(data: Dictionary, slot: int) -> String:
	var blue := String(data["blue"])
	var v := snappedf(float((data["values"] as Array)[slot]), 0.01)
	var act := String((data["slots"] as Array)[slot]["act"])
	if slot == 2 and is_weapon(blue) and String((data["slots"] as Array)[0]["act"]) == MakeshiftRules.WOOD:
		v = snappedf(v * (100 - MakeshiftRules.WOOD_THRIFT) / 100.0, 0.01)
	var out := String((tx(TEXT["values"][blue]) as Array)[slot]) % TextTemplate.num(v)
	var more := act_text(blue, slot, act)
	return out + (String(tx(TEXT["join"])) + more if more != "" else "")


## 悬浮窗：三个位置各一行，最后一行写它会变回原件
static func tip_lines(inst: ItemInstance) -> Array[String]:
	var out: Array[String] = []
	if not is_product(inst):
		return out
	var data: Dictionary = inst.state[KEY]
	for i in 3:
		var s: Dictionary = data["slots"][i]
		out.append(String(tx(TEXT["line"])) % [slot_name(String(data["blue"]), i), Names.pick(s["names"], String(s["name"])), gives(data, i)])
	out.append(String(tx(TEXT["sealed"])))
	return out
#endregion
