## MOD-391 宿主接点。只存开关（"mod391" = {cfg}）；逐层对照现算，不进存档；不改资源或存档格式。
class_name Mod391Run
extends RefCounted

const KEY := "mod391"

const HOST_POINTS := [
	{"at": "core/save/resource_snapshot.gd dump / build / _enc / _dec", "use": "原入口照调（副本上）；Mod391Snap 按导出属性清单逐层独立列出对照"},
	{"at": "core/run/run_state.gd difficulty_rules / resolve_difficulty / difficulty_from_snapshot", "use": "只读：正式存读接线归一线"},
	{"at": "data/difficulties/*.tres", "use": "只读：仓内通用难度定义，只在 duplicate(true) 的副本上改"},
	{"at": "save / load", "use": "Mod391Run.save / restore（开关）"},
]


static func save(cfg: Mod391Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod391Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod391Config.from({})
	return Mod391Config.from(m["cfg"])
