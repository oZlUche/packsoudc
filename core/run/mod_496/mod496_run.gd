## MOD-496 宿主接点。只存开关（"mod496" = {cfg}）；对照现算，不进存档；只读，不改宿主，不改布点规则。
class_name Mod496Run
extends RefCounted

const KEY := "mod496"

const HOST_POINTS := [
	{"at": "core/map/map_rng.gd pick_weighted", "use": "遍历 order（空则字典自身插入序）；exclude 按字符串比跳过；表空或总和 ≤ 0 不掷骰返回 fallback"},
	{"at": "core/map/map_rng.gd pick_index", "use": "randf() × 总和，按序扣减到 ≤ 0；浮点扣不到 0 取最后一个参与键"},
	{"at": "core/map/generators/lattice_type_assigner.gd _weighted / _non_free", "use": "格阵：字典插入序、回退 battle；配额超出时排除非自由类型"},
	{"at": "core/map/generators/ring_type_assigner.gd _pick_weighted / _sorted_keys", "use": "环形：键按文字排序后作显式顺序、回退空"},
	{"at": "save / load", "use": "Mod496Run.save / restore（开关）"},
]


static func save(cfg: Mod496Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod496Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod496Config.from({})
	return Mod496Config.from(m["cfg"])
