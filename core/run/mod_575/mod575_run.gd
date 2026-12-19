## MOD-575 宿主接点。只存开关（"mod575" = {cfg}）；记录现算，不进存档；只读，不改宿主。
class_name Mod575Run
extends RefCounted

const KEY := "mod575"

const HOST_POINTS := [
	{"at": "core/map/generators/ring_map_generator.gd _link_candidates", "use": "逐环：同环相邻（隔空槽不超上限）连弧；每点抽 radial_links 条，向内连最近的几个"},
	{"at": "core/map/generators/ring_map_generator.gd _nearest_inward / _reachable_in_ring", "use": "内一环全部槽位逐个过长度上限，再按槽位偏移排序取前几个（排序比较里每次算两遍偏移）"},
	{"at": "core/map/generators/ring_map_generator.gd _link", "use": "已有边或同环直接连；否则问 _crossers：没有挡的直连；挡一条先试四岔，再试借道；挡多条放弃"},
	{"at": "core/map/generators/ring_map_generator.gd _crossers / edges_cross", "use": "每问一次扫全部边：只看向内边，再按环号筛，剩下的做几何相交"},
	{"at": "core/map/generators/ring_map_generator.gd _can_quad / _join", "use": "四岔再问两次 _crossers；实际加边 connect_nodes，保护的记表"},
	{"at": "core/map/map_generator.gd generate", "use": "按 derive_seed 逐次 build + validate，最多 MAX_ATTEMPTS 次"},
	{"at": "save / load", "use": "Mod575Run.save / restore（开关）"},
]


static func save(cfg: Mod575Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod575Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod575Config.from({})
	return Mod575Config.from(m["cfg"])
