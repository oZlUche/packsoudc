## MOD-477 宿主接点。只存开关（"mod477" = {cfg}）；对照现算，不进存档；只读，不改宿主，固定倍率，不重测乘加顺序。
class_name Mod477Run
extends RefCounted

const KEY := "mod477"

const HOST_POINTS := [
	{"at": "core/battle/stat_set.gd ensure / set_base / erase / has / keys / clone", "use": "缺键按默认基础建；基础覆盖不累加；键序按字典序"},
	{"at": "core/battle/stat_set.gd total_of / total_int_of / percent_factor", "use": "缺键：默认基础非 0 返回它，否则回退值；乘算因子缺键 = 1"},
	{"at": "core/battle/battle_stats.gd DEFAULT_BASE / default_base", "use": "haste 1.0、crit_chance 0.10、crit_damage 1.5"},
	{"at": "core/battle/stat_modifier.gd apply_to", "use": "次数 ≤ 0 或数值 0 不动；否则 ensure 后按次数加"},
	{"at": "save / load", "use": "Mod477Run.save / restore（开关）"},
]


static func save(cfg: Mod477Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod477Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod477Config.from({})
	return Mod477Config.from(m["cfg"])
