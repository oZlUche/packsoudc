## MOD-398 宿主接点。只存开关（"mod398" = {cfg}）；逐格重建现算，不进存档；不重采战斗、不写权重。
class_name Mod398Run
extends RefCounted

const KEY := "mod398"

const HOST_POINTS := [
	{"at": "core/run/calibration/assumption_stats.gd bracket_of / values_of / quantile / table / bracket_table", "use": "原入口照调；Mod398Brackets 用自造逐场清单独立重建后逐格对照"},
	{"at": "core/run/calibration/balance_matrix.gd brackets_of / run（木桩行自带段号）", "use": "只读"},
	{"at": "core/run/mechanics/hunter_mechanic.gd bracket_of_steps", "use": "只读：猎手段位按下标算，对照报表段号"},
	{"at": "save / load", "use": "Mod398Run.save / restore（开关）"},
]


static func save(cfg: Mod398Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod398Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod398Config.from({})
	return Mod398Config.from(m["cfg"])
