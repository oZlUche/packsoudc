## MOD-577 宿主接点。只存开关（"mod577" = {cfg}）；记录现算，不进存档；只读，不改宿主，原生成全程跑完。
class_name Mod577Run
extends RefCounted

const KEY := "mod577"

const HOST_POINTS := [
	{"at": "core/map/generators/ring_map_generator.gd build", "use": "拓扑各步（_fix_crossings 为最后一步）之后 new RingTypeAssigner().assign，再加传送点"},
	{"at": "core/map/generators/ring_type_assigner.gd assign", "use": "zone → route_ends → exit_shops → route_havens → route_mix → weights → quota → coverage → adjacency → extracts → materials → calibrate"},
	{"at": "core/map/generators/ring_type_assigner.gd _can_become / _replacement_type", "use": "固定点不改；相邻修正只换成非必须型（休息区、商店是必须型）；撤离点不盖喘气处"},
	{"at": "core/map/generators/ring_type_assigner.gd validate 覆盖", "use": "危险度不超 no_haven_in_danger_above 的点到最近 rest / shop 的步数不超 coverage[t]（free_mode 3 / 6）"},
	{"at": "core/map/generators/ring_map_generator.gd validate", "use": "run_without_portals：传送点摘掉再校验，覆盖只认路"},
	{"at": "core/map/map_generator.gd generate", "use": "derive_seed(base, i) 逐次重来，至多 MAX_ATTEMPTS 次"},
	{"at": "save / load", "use": "Mod577Run.save / restore（开关）"},
]


static func save(cfg: Mod577Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod577Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod577Config.from({})
	return Mod577Config.from(m["cfg"])
