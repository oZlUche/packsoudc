## MOD-366 宿主接点。只存开关（"mod366" = {cfg}）；手算与对照明细现算，不进存档。
class_name Mod366Run
extends RefCounted

const KEY := "mod366"

const HOST_POINTS := [
	{"at": "core/run/calibration/balance_mutation.gd foe_mults / foe_content / scale_hp", "use": "原入口照调；Mod366Copy 独立展开倍率、手算取整、换序两轮、分原引用与副本"},
	{"at": "core/enemies/enemy_kit.gd baseline_of / spec_of / scale_hp", "use": "只读：基线（默认 → 敌人 → 档位 → 节点覆盖）与编译；节点内容自己的生命倍率先于实验倍率取整"},
	{"at": "core/run/calibration/balance_experiment.gd run / _enemy（实验接线处）", "use": "只读：正式接线归一线"},
	{"at": "save / load", "use": "Mod366Run.save / restore（开关）"},
]


static func save(cfg: Mod366Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod366Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod366Config.from({})
	return Mod366Config.from(m["cfg"])
