## MOD-383 宿主接点。只存开关（"mod383" = {cfg}）；上限明细现算，不进存档；不分解实物。
class_name Mod383Run
extends RefCounted

const KEY := "mod383"

const HOST_POINTS := [
	{"at": "core/meta/alchemy.gd recipe_value / round_cap / forged_cap / dust_of_one / slot_dust", "use": "原口径照调；Mod383Cap 独立复算逐项比"},
	{"at": "core/meta/smith_recipe_def.gd load_all / slots / slot_fits", "use": "只读：配方的点名材料与材料格"},
	{"at": "core/meta/alchemy.gd preview / dissolve", "use": "不碰（交易归 MOD-102）"},
	{"at": "save / load", "use": "Mod383Run.save / restore（开关）"},
]


static func save(cfg: Mod383Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod383Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod383Config.from({})
	return Mod383Config.from(m["cfg"])
