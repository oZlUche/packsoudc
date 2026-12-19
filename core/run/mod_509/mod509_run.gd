## MOD-509 宿主接点。只存开关（"mod509" = {cfg}）；对照现算，不进存档；只读，不改宿主。
class_name Mod509Run
extends RefCounted

const KEY := "mod509"

const HOST_POINTS := [
	{"at": "core/map/generators/ring_map_config.gd scale_by_id / scale", "use": "换规模按编号找；之后读数按当前环数找第一个覆盖的规模"},
	{"at": "core/map/generators/ring_map_config.gd apply_scale / _build_rings", "use": "编号找不到什么都不做；环数夹进规模范围重建各环；出发点数、显式片数、显式软上限写回时夹进新规模；撤离间距不动"},
	{"at": "core/map/generators/ring_map_config.gd effective_entry_count / zone_count_range / effective_zone_soft_cap / effective_extract_gap", "use": "读时再按 scale() 夹一次；没有 zone_spec 片数为 0；显式撤离间距不夹"},
	{"at": "core/map/generators/ring_map_generator.gd build", "use": "生成器实际读取上面四个值与 zone_count 正负"},
	{"at": "core/map/map_source.gd _resolve_random", "use": "开局选规模：深拷章节配置再 apply_scale(编号, 规模最小环数)，章节资产不动"},
	{"at": "save / load", "use": "Mod509Run.save / restore（开关）"},
]


static func save(cfg: Mod509Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod509Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod509Config.from({})
	return Mod509Config.from(m["cfg"])
