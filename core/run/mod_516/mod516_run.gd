## MOD-516 宿主接点。只存开关（"mod516" = {cfg}）；对照现算，不进存档；只读，不改宿主。
class_name Mod516Run
extends RefCounted

const KEY := "mod516"

const HOST_POINTS := [
	{"at": "core/map/generators/ring_map_generator.gd _isolate_zones", "use": "按区号升序逐区：跨区且不受保护的边直接删；其余跨界边按区内端点归口，带保护边的口必留；抽目标口数 1～上限；不够时逐轮挑离已留口最远的；没选上的口的边全删，留下的口的边全标保护"},
	{"at": "core/map/generators/ring_map_generator.gd _gate_spread", "use": "只沿区内的路量离最近已留口几步；还没有口或走不到记大数"},
	{"at": "core/map/zone_rules.gd crossing_edges / gate_ids / max_gates_for", "use": "跨界边、口（区内端点升序去重）、按点数取口数上限"},
	{"at": "core/map/generators/ring_map_generator.gd _repair_inward / _rescue_stranded / _reconnect_islands", "use": "隔离之后的补边，可能再添跨界边（不在本步）"},
	{"at": "save / load", "use": "Mod516Run.save / restore（开关）"},
]


static func save(cfg: Mod516Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod516Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod516Config.from({})
	return Mod516Config.from(m["cfg"])
