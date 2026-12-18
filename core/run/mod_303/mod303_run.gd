## MOD-303 宿主接点。只存开关（"mod303" = {cfg}）；抽到的包原样在掉落的 rolled["bags"] 里；明细现算，不进存档。
class_name Mod303Run
extends RefCounted

const KEY := "mod303"

const HOST_POINTS := [
	{"at": "core/loot/drop_resolver.gd bags_for / roll_bags / carried_entries", "use": "只读照用：抽包一行不改；接线时开发面板 / 掉落调试调 Mod303Bags.explain"},
	{"at": "core/loot/bag_pool.gd candidates / pick / fill_target / max_bags / extra_bag_chance / own_bag_weight_mult", "use": "只读：候选、加权与停止条件"},
	{"at": "core/run/node_events.gd 掉落第二段（bags_for，随机数 _rng_for(node, \"loot_bags\")）", "use": "不碰：实抽仍在原处；本卡只在随机数副本上复演"},
	{"at": "save / load", "use": "Mod303Run.save / restore（开关）"},
]


static func save(cfg: Mod303Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod303Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod303Config.from({})
	return Mod303Config.from(m["cfg"])
