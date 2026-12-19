## MOD-499 宿主接点。只存开关（"mod499" = {cfg}）；对照现算，不进存档；只读，不改宿主，不改规模参数。
class_name Mod499Run
extends RefCounted

const KEY := "mod499"

const HOST_POINTS := [
	{"at": "core/map/generators/map_scale_profile.gd node_range", "use": "按环数取整张图的点数范围，含核心；没写 = (0, 0) 不管"},
	{"at": "core/map/generators/ring_map_config.gd slots_for_ring / fill_count", "use": "每环槽位（配置值或按半径，中环加宽）与填充上限（严格小于槽位，fill_cap）"},
	{"at": "core/map/generators/ring_map_config.gd counts_for_total", "use": "按各环 node_count 等比缩放、取整、夹进 [1, 上限]，差额逐个补给余量最大 / 减自最满的环，至多 4 × 环数 + 8 步"},
	{"at": "core/map/generators/ring_map_generator.gd _make_ring_nodes", "use": "范围里抽总数后减核心交给 counts_for_total；没规模用每环 node_count；_choose_filled_slots 再夹一次上限"},
	{"at": "save / load", "use": "Mod499Run.save / restore（开关）"},
]


static func save(cfg: Mod499Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod499Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod499Config.from({})
	return Mod499Config.from(m["cfg"])
