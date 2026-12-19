## MOD-408 宿主接点。只存开关（"mod408" = {cfg}）；逐件现算，不进存档；不计献祭分值。
class_name Mod408Run
extends RefCounted

const KEY := "mod408"

const HOST_POINTS := [
	{"at": "core/inventory/item_volume.gd cells_of / grade_of_cells / grade_name / size_label", "use": "原入口照调；Mod408Volume 逐朝向独立数格后对照"},
	{"at": "core/inventory/item_shape.gd cells / cells_rotated / size_rotated / cell_count", "use": "只读：换向后核源形状不变"},
	{"at": "core/inventory/faith_tags.gd item_matches", "use": "只读：体积筛选（格数下限、恰好某档）的真实调用方"},
	{"at": "core/run/faith/offering_rule.gd short_name / core/run/faith/deeds/item_triggered_deed.gd describe", "use": "只读：按格数下限写的玩家称呼"},
	{"at": "save / load", "use": "Mod408Run.save / restore（开关）"},
]


static func save(cfg: Mod408Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod408Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod408Config.from({})
	return Mod408Config.from(m["cfg"])
