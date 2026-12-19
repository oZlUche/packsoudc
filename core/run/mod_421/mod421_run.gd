## MOD-421 宿主接点。只存开关（"mod421" = {cfg}）；逐件现核，不进存档；样例只在临时副本目录里改，不写正式资产。
class_name Mod421Run
extends RefCounted

const KEY := "mod421"

const HOST_POINTS := [
	{"at": "core/authoring/content_check.gd check_kind / run_all", "use": "原入口只读照调（正式目录）；Mod421Parity.check_dir 用同样的步骤对临时副本目录"},
	{"at": "core/authoring/content_check.gd _diff_path", "use": "原函数照调，取原检查给出的首差；Mod421Parity.full_diff 另列全部差异对照"},
	{"at": "core/authoring/content_exporter.gd dump", "use": "原入口照调：资产再导出"},
	{"at": "core/authoring/content_paths.gd ids_in / resource_names / dirs_of", "use": "原入口照调：两边清单"},
	{"at": "save / load", "use": "Mod421Run.save / restore（开关）"},
]


static func save(cfg: Mod421Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod421Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod421Config.from({})
	return Mod421Config.from(m["cfg"])
