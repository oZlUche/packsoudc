## MOD-384 宿主接点。只存开关（"mod384" = {cfg}）；还原与对照现算，不进存档；不换配方、不调增益。
class_name Mod384Run
extends RefCounted

const KEY := "mod384"

const HOST_POINTS := [
	{"at": "core/meta/canteen_audit.gd fill / lines / samples", "use": "原入口照调；Mod384Meal 逐锅还原摆位、每种边长各自选优对照、同种子重放抽样"},
	{"at": "core/meta/canteen.gd meal_of / entry_of / table_entry", "use": "只读：整锅合计口径；独立复算比对"},
	{"at": "tools/canteen_combos.gd（强力搭配记录）", "use": "只读：正式记录的生成与发布归一线"},
	{"at": "save / load", "use": "Mod384Run.save / restore（开关）"},
]


static func save(cfg: Mod384Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod384Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod384Config.from({})
	return Mod384Config.from(m["cfg"])
