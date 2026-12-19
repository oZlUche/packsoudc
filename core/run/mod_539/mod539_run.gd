## MOD-539 宿主接点。只存开关（"mod539" = {cfg}）；对照现算，不进存档；只读，不改宿主。
class_name Mod539Run
extends RefCounted

const KEY := "mod539"

const HOST_POINTS := [
	{"at": "core/map/generators/ring_map_generator.gd build", "use": "高危区生长树连好之后依次 _link_candidates、_isolate_zones、_repair_inward、_rescue_stranded、_reconnect_islands、_break_tangentials、_fix_crossings，再分配类型、加传送点"},
	{"at": "core/map/generators/ring_map_generator.gd _link_candidates", "use": "由外向内每环按槽位升序：先连同环相邻弧；再每点 randi_range(max(1, radial_links.x), max(1, radial_links.y)) 抽向内条数，取 _nearest_inward 的前几个逐个 _link（不保护、会交叉又让不开就不连）"},
	{"at": "core/map/generators/ring_map_generator.gd _nearest_inward / _reachable_in_ring / edge_within_limit / slot_offset", "use": "第 1 环向内只有核心；其余按内环槽位升序取环差与偏移（跨环按槽数投影，≤ edge_max_slot_offset + 0.5）之内的点，按偏移、编号排序；不看高危区"},
	{"at": "core/map/generators/ring_map_generator.gd _isolate_zones", "use": "每片高危区：两区之间未保护的跨界边删掉；按口数留出入口，其余口的跨界边删掉"},
	{"at": "core/map/generators/ring_map_generator.gd _repair_inward", "use": "每环按槽位升序：区外、没有通向内一环的邻居的点，取 _nearest_free_inward（第 1 环为核心，其余为 _reachable_in_ring 里第一个区外点）_link 一次；没有目标或连不上就留着"},
	{"at": "core/map/generators/ring_map_generator.gd _link", "use": "同环或已有边直接连；有一条交叉时试四岔、再试借道，两条以上或都不行就不连"},
	{"at": "save / load", "use": "Mod539Run.save / restore（开关）"},
]


static func save(cfg: Mod539Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod539Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod539Config.from({})
	return Mod539Config.from(m["cfg"])
