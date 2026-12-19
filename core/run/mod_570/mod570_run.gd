## MOD-570 宿主接点。只存开关（"mod570" = {cfg}）；计时现算，不进存档；只读，不改宿主。
class_name Mod570Run
extends RefCounted

const KEY := "mod570"

const HOST_POINTS := [
	{"at": "core/map/map_generator.gd generate", "use": "按 derive_seed(根, 第几次) 设种子，build → validate，过了就停，最多 MAX_ATTEMPTS 次"},
	{"at": "core/map/generators/ring_map_generator.gd build", "use": "清零状态 → 铺点（_make_core、_make_ring_nodes）→ 路线骨架与换乘（_lay_skeleton、_lay_pivots）→ 高危区（_lay_zones、_link_zone_trees、_isolate_zones）→ 候选连边（_link_candidates）→ 补路与去交叉（_repair_inward、_rescue_stranded、_reconnect_islands、_break_tangentials、_fix_crossings）→ 类型分配（RingTypeAssigner.assign，不是生成器方法）→ 传送（_add_portals）"},
	{"at": "core/map/generators/ring_map_generator.gd validate", "use": "通用校验 + 去掉传送后的环图规矩（覆盖、配额、路线……）"},
	{"at": "save / load", "use": "Mod570Run.save / restore（开关）"},
]


static func save(cfg: Mod570Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod570Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod570Config.from({})
	return Mod570Config.from(m["cfg"])
