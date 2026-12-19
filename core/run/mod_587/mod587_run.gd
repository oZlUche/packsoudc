## MOD-587 宿主接点。只存开关（"mod587" = {cfg}）；记录现算，不进存档；只读，不改宿主，原生成全程跑完，重选只在独立副本上。
class_name Mod587Run
extends RefCounted

const KEY := "mod587"

const HOST_POINTS := [
	{"at": "core/map/generators/ring_map_generator.gd build", "use": "拓扑各步（_fix_crossings 为最后一步）之后 new RingTypeAssigner().assign，再 _add_portals"},
	{"at": "core/map/generators/ring_type_assigner.gd assign", "use": "zone → route_ends → exit_shops → route_havens → route_mix → weights → quota → coverage → adjacency → extracts → materials → calibrate"},
	{"at": "core/map/generators/ring_type_assigner.gd _enforce_coverage", "use": "按类型（rest、shop 的字典序）各自贪心：每轮挑能盖住最多超距点的合法候选；没有能改善的就停，不回退"},
	{"at": "core/map/generators/ring_type_assigner.gd _can_become", "use": "固定点、必须型不盖、配额上下限、高危区、被吸收的路线点、路线比例 min_share、禁止相邻"},
	{"at": "core/map/generators/ring_map_generator.gd validate / _validate_roads", "use": "run_without_portals；zone_missing 只看生成器字段 _zones_missing（副本校验时照抄）"},
	{"at": "core/map/map_generator.gd generate", "use": "derive_seed(base, i) 逐次重来，至多 MAX_ATTEMPTS 次；某次通过即返回"},
	{"at": "save / load", "use": "Mod587Run.save / restore（开关）"},
]


static func save(cfg: Mod587Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod587Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod587Config.from({})
	return Mod587Config.from(m["cfg"])


static func look(c: Mod587Config) -> Dictionary:
	return {"why": c.why()}
