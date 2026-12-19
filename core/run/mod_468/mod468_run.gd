## MOD-468 宿主接点。只存开关（"mod468" = {cfg}）；对照现算，不进存档；只读，不改宿主，不重算名称前缀或战后扣次。
class_name Mod468Run
extends RefCounted

const KEY := "mod468"

const HOST_POINTS := [
	{"at": "core/inventory/wear_profile.gd art_variant", "use": "满 → -1（本图）；≤ 0 → 0（碎图）；其余 ceil(剩余 × (张数 − 1) ÷ 满) 夹在 1～张数 − 1（浮点）"},
	{"at": "core/inventory/item_instance.gd charges / is_broken / rarity / spend_charge", "use": "缺次数按满；== 0 才算碎、稀有度降 broken_rarity_drop 档（不低于 0）；扣次不低于 0，负值不动"},
	{"at": "ui/inventory/item_painter.gd variant_of / variant_file", "use": "没满才取 c<档>；清单里没有这张变体回落本图"},
	{"at": "assets/items/manifest.json variants", "use": "已画的变体清单"},
	{"at": "save / load", "use": "Mod468Run.save / restore（开关）"},
]


static func save(cfg: Mod468Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod468Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod468Config.from({})
	return Mod468Config.from(m["cfg"])
