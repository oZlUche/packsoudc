## MOD-588 宿主接点。只存开关（"mod588" = {cfg}）；对照现算，不进存档；只读，不改宿主，早停只在独立副本上。
class_name Mod588Run
extends RefCounted

const KEY := "mod588"

const HOST_POINTS := [
	{"at": "core/map/map_generator.gd generate", "use": "derive_seed(base, i) 每次尝试重设种子；build 返回 null 记 build；否则 validate；失败规则逐次累进 failure_tally；用尽 push_error 带末次 to_text 并返回 null"},
	{"at": "core/map/generators/ring_map_generator.gd build", "use": "拓扑各步之后 new RingTypeAssigner().assign，再 _add_portals；副本照抄这一段，只把类型分配换成可早停的子类"},
	{"at": "core/map/generators/ring_type_assigner.gd assign", "use": "zone → route_ends → exit_shops → route_havens → route_mix → weights → quota → coverage → adjacency → extracts → materials → calibrate → route_scores"},
	{"at": "core/map/generators/ring_type_assigner.gd validate", "use": "覆盖：去掉传送点后，danger 不高于 no_haven_in_danger_above 的点到最近 rest / shop 超过步数即拒；早停用同一判法"},
	{"at": "core/map/generators/ring_map_generator.gd validate", "use": "run_without_portals 下跑通用、道路、zone_missing 与类型各条"},
	{"at": "save / load", "use": "Mod588Run.save / restore（开关）"},
]


static func save(cfg: Mod588Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod588Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod588Config.from({})
	return Mod588Config.from(m["cfg"])


static func look(c: Mod588Config) -> Dictionary:
	return {"why": c.why()}
