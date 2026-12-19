## MOD-518 宿主接点。只存开关（"mod518" = {cfg}）；对照现算，不进存档；只读，不改宿主。
class_name Mod518Run
extends RefCounted

const KEY := "mod518"

const HOST_POINTS := [
	{"at": "core/map/generators/ring_map_generator.gd _choose_entries", "use": "最外环已占槽升序；要几个 = 有效数夹进 [1, 已占槽数]；间距 = max(1, entry_min_gap)（只要 1 个时为 0）；个数 × 间距 > 槽数直接记 build_note；随机抽起点下标，从它起轮流换起点直到排得下；排不下记 build_note；结果按槽号升序换成节点编号"},
	{"at": "core/map/generators/ring_map_generator.gd _place_entries", "use": "第 i 个理想位置 = 起点 + round(槽数 / 个数 × i)；离已选都够远的已占槽里，离理想位置不超过 jitter 的随机挑一个，没有就挑离理想位置最近的（并列取槽号小的），都没有就失败"},
	{"at": "core/map/generators/ring_map_generator.gd _far_enough / _ring_dist", "use": "环形距离走短的那一边"},
	{"at": "core/map/generators/ring_map_generator.gd _validate_entry_gap", "use": "成图上最外环出生点两两按 layout.order 量环形距离，小于 entry_min_gap 记 entry_gap"},
	{"at": "core/map/generators/ring_map_config.gd effective_entry_count", "use": "配置数夹进规模允许的范围"},
	{"at": "save / load", "use": "Mod518Run.save / restore（开关）"},
]


static func save(cfg: Mod518Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod518Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod518Config.from({})
	return Mod518Config.from(m["cfg"])
