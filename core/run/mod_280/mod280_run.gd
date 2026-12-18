## MOD-280 宿主接点。只存开关（"mod280" = {cfg}）；明细是现算的，不进存档。
class_name Mod280Run
extends RefCounted

const KEY := "mod280"

const HOST_POINTS := [
	{"at": "core/map/zone_rules.gd from_graph / max_gates_for / gate_ids / crossing_edges / validate", "use": "只读照用：校验本身一行不改"},
	{"at": "core/map/map_navigator.gd connected_within", "use": "只读：区内连通"},
	{"at": "生成后 / 编辑器的校验（MapValidation）", "use": "接线时（开发面板、编辑器提示）调 Mod280Gates.report 给逐区明细；准入仍由原 validate 定"},
	{"at": "save / load", "use": "Mod280Run.save / restore（开关）"},
]


static func save(cfg: Mod280Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod280Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod280Config.from({})
	return Mod280Config.from(m["cfg"])
