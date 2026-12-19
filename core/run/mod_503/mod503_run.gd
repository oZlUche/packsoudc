## MOD-503 宿主接点。只存开关（"mod503" = {cfg}）；对照现算，不进存档；只读，不改宿主。
class_name Mod503Run
extends RefCounted

const KEY := "mod503"

const HOST_POINTS := [
	{"at": "core/map/generators/lattice_type_assigner.gd assign", "use": "出生点 spawn、终点按形状类型、layout.fixed 的点钉死；然后撤离点 → 权重 → 配额 → 覆盖 → 禁邻"},
	{"at": "core/map/generators/lattice_type_assigner.gd _enforce_adjacency / _violates", "use": "至多 3 轮按边表序；冲突边先改终点端，固定则改起点端，两端固定跳过；候选为洗过牌的自由类型，只查顺向邻居；全不合法时停在最后一个候选"},
	{"at": "core/map/map_node_types.gd pair_forbidden", "use": "禁邻对按无序比"},
	{"at": "core/map/generators/lattice_type_rules.gd free_types / to_meta / validate", "use": "自由类型 = 不在配额、覆盖、必有里的；校验从图上读规则，查配额、覆盖、出生终点、禁邻、撤离"},
	{"at": "save / load", "use": "Mod503Run.save / restore（开关）"},
]


static func save(cfg: Mod503Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod503Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod503Config.from({})
	return Mod503Config.from(m["cfg"])
