## MOD-522 宿主接点。只存开关（"mod522" = {cfg}）；对照现算，不进存档；只读，不改宿主。
class_name Mod522Run
extends RefCounted

const KEY := "mod522"

const HOST_POINTS := [
	{"at": "core/map/generators/ring_map_generator.gd _make_ring_nodes", "use": "由内向外逐环定每环填哪些槽：上一环选中的槽当内环，内环槽数 = 上一环槽数（第 1 环内环是核心，记 1 个槽）"},
	{"at": "core/map/generators/ring_map_generator.gd _choose_filled_slots", "use": "要几个夹到 fill_count 上限（0 或不少于槽数 = 按上限）；内环槽 s 投到本环 = s / 内环槽数 × 本环槽数；步长 = 槽数 / 个数，随机转一个角度（randf 一次）；每个理想位置四舍五入成槽，从 0 步起先 + 后 − 找没占过且有锚的槽，最远 floor(步长) 步；找不到就放回理想槽，占了就往后挪"},
	{"at": "core/map/generators/ring_map_generator.gd _anchored", "use": "与任一锚点的环形距离 ≤ edge_max_slot_offset + 0.5 就算有锚（浮点）"},
	{"at": "core/map/generators/ring_map_config.gd fill_count", "use": "上限 = min(槽数 − 1, floor(槽数 × fill_cap))，至少 1"},
	{"at": "core/map/generators/ring_map_generator.gd _link_candidates / _nearest_inward / slot_offset / edge_within_limit", "use": "实际向内连边：同一把尺（槽位偏移 ≤ edge_max_slot_offset + 0.5），向内连 radial_links 条最近的；第 1 环直接连核心"},
	{"at": "save / load", "use": "Mod522Run.save / restore（开关）"},
]


static func save(cfg: Mod522Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod522Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod522Config.from({})
	return Mod522Config.from(m["cfg"])
