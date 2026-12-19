## MOD-532 宿主接点。只存开关（"mod532" = {cfg}）；对照现算，不进存档；只读，不改宿主。
class_name Mod532Run
extends RefCounted

const KEY := "mod532"

const HOST_POINTS := [
	{"at": "core/map/generators/ring_map_generator.gd build", "use": "拓扑齐了（_fix_crossings 之后）新建类型分配器 assign；返回 false 写 build_note 返回 null"},
	{"at": "core/map/generators/ring_type_assigner.gd assign", "use": "路线初排（_place_exit_shops / _place_route_havens / mix / 权重 / 配额）之后跑 _enforce_coverage，再跑相邻修正、撤离点、材料种类与路线校准"},
	{"at": "core/map/generators/ring_type_assigner.gd _enforce_coverage", "use": "按 coverage 键排序逐个类型：每轮从该类型出发 BFS 量步数，超 K 且 _needs_haven 的点为超距；从每个超距点出发走 K 步，沿途的点各记一分；按编号升序取分数严格最高、本身不是该类型且 _can_become 答应的点改型；没有就停（交校验）；每个类型最多节点数轮"},
	{"at": "core/map/generators/ring_type_assigner.gd _needs_haven", "use": "danger ≤ no_haven_in_danger_above 才算进覆盖"},
	{"at": "core/map/generators/ring_type_assigner.gd _can_become", "use": "固定、已是必须型、本环新类型到上限、旧类型到下限、高危区不放喘气处、被吸收路线点不当必须型、路线占比、禁止相邻"},
	{"at": "core/map/generators/ring_type_assigner.gd _enforce_adjacency", "use": "覆盖之后：禁止相邻的一对里改一个（可以改掉必须型），覆盖可能再次丢失"},
	{"at": "core/map/generators/ring_type_assigner.gd validate", "use": "成图核覆盖（超 K 且不在高危区的点计数）与高危区里不放喘气处；不过由生成器换种子"},
	{"at": "save / load", "use": "Mod532Run.save / restore（开关）"},
]


static func save(cfg: Mod532Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod532Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod532Config.from({})
	return Mod532Config.from(m["cfg"])
