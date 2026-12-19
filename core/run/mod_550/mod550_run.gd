## MOD-550 宿主接点。只存开关（"mod550" = {cfg}）；对照现算，不进存档；只读，不改宿主。
class_name Mod550Run
extends RefCounted

const KEY := "mod550"

const HOST_POINTS := [
	{"at": "core/map/generators/ring_map_generator.gd validate", "use": "run_without_portals 摘下传送点（remove_edge），调 _validate_roads，再 add_edge 接回（接回的排到边表末尾，graph.version 每条传送点加 2）"},
	{"at": "core/map/generators/ring_map_generator.gd _validate_roads", "use": "通用校验后：bands（tier 与 erosion_band）、ring_slots（槽数由外向内不增）、ring_fill（每环点数 不超过 floor(槽数 * fill_cap)，fill_cap 不小于 1 时整条跳过）、edge_length（每条边过 edge_within_limit，上限从 layout_meta 读，缺省 1 / 1）、edge_crossing、高危区、类型、出生点间隔"},
	{"at": "core/map/generators/ring_map_generator.gd edge_within_limit", "use": "环差超 edge_max_ring_offset 即否；同环 slot_offset 不超过 edge_max_arc_span + 1（缺省跨弧 0）；跨环 slot_offset 不超过 edge_max_slot_offset + 0.5"},
	{"at": "core/map/generators/ring_map_generator.gd slot_offset", "use": "缺环号按 0（核心）；连核心的边算 0；同环整数环绕距离；跨环把内环点按 order / 内环槽数 * 外环槽数投到外环，取环绕差；槽数缺省 1"},
	{"at": "core/map/generators/ring_spec.gd slots_of", "use": "layout_meta.ring_slots 里取槽数，整数键与字符串键都认，缺省值由调用方给"},
	{"at": "save / load", "use": "Mod550Run.save / restore（开关）"},
]


static func save(cfg: Mod550Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod550Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod550Config.from({})
	return Mod550Config.from(m["cfg"])
