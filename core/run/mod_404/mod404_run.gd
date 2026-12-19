## MOD-404 宿主接点。只存开关（"mod404" = {cfg}）；逐条计值现算，不进存档；不扣件、不入账。
class_name Mod404Run
extends RefCounted

const KEY := "mod404"

const HOST_POINTS := [
	{"at": "core/run/faith/offering_rule.gd matches / value", "use": "原入口照调；Mod404Offer 独立逐条判条件、算未取整值后对照"},
	{"at": "core/run/faith/faith_def.gd offering_value", "use": "原入口照调：逐条取整后合计、自己神的赐福版翻倍"},
	{"at": "core/inventory/faith_tags.gd item_matches / core/inventory/item_volume.gd cells_of / grade_of_cells", "use": "只读"},
	{"at": "core/run/modules/altar_module.gd", "use": "只读：神坛扣件与经验入账不走"},
	{"at": "save / load", "use": "Mod404Run.save / restore（开关）"},
]


static func save(cfg: Mod404Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod404Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod404Config.from({})
	return Mod404Config.from(m["cfg"])
