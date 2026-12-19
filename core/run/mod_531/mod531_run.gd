## MOD-531 宿主接点。只存开关（"mod531" = {cfg}）；对照现算，不进存档；只读，不改宿主。
class_name Mod531Run
extends RefCounted

const KEY := "mod531"

const HOST_POINTS := [
	{"at": "core/map/generators/lattice_type_assigner.gd assign", "use": "出生点、终点、layout.fixed 先定型并记为固定；按 layout.row 分层（节点编号升序）；随后先放中途撤离点，放不下整次分配返回 false"},
	{"at": "core/map/generators/lattice_type_assigner.gd _place_extracts", "use": "没有允许层或上限 ≤ 0 直接过；目标个数 randi_range(下限, max(下限, 上限))；逐轮在允许层的非固定点里算到已选的最近步数，低于间距的跳过，取最远的那一组随机一个；某轮没有候选就停；少于下限写 note 返回 false"},
	{"at": "core/map/generators/lattice_type_assigner.gd _distance_to", "use": "从候选出发按可走方向 BFS（MapNavigator.distance_map → MapGraph.spread），到不了记 1 << 20；还没选任何点时也记 1 << 20"},
	{"at": "core/map/generators/lattice_map_generator.gd build", "use": "类型分配失败时 build_note = 「类型分配失败：」+ note，返回 null 由生成器换种子"},
	{"at": "core/map/generators/lattice_type_rules.gd validate", "use": "成图核撤离点所在层与两两间距（只量 i → j 一个方向，到不了不算）"},
	{"at": "save / load", "use": "Mod531Run.save / restore（开关）"},
]


static func save(cfg: Mod531Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod531Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod531Config.from({})
	return Mod531Config.from(m["cfg"])
