## MOD-504 宿主接点。只存开关（"mod504" = {cfg}）；对照现算，不进存档；只读，不改宿主。
class_name Mod504Run
extends RefCounted

const KEY := "mod504"

const HOST_POINTS := [
	{"at": "core/map/generators/lattice_shape.gd problem / goal_cols", "use": "预检只回第一条问题：kind、层数、空行、末行目标列与类型、首行目标列、额外点层号与类型、双端首行余位、出生点数、reach / span、方向"},
	{"at": "core/map/generators/lattice_map_generator.gd build / _place_nodes / _place_extras", "use": "预检过了才铺点；首末行全填；单端出生点匀着放在首行，双端各取首末行非终点离正中最近的一格；终点 = 末行目标列 + 首行目标列；额外点格子已占就跳过"},
	{"at": "core/map/generators/lattice_map_generator.gd validate", "use": "通用校验 + 格子、层号、分档、边长、单向 + 类型规则（终点类型按列查）"},
	{"at": "save / load", "use": "Mod504Run.save / restore（开关）"},
]


static func save(cfg: Mod504Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod504Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod504Config.from({})
	return Mod504Config.from(m["cfg"])
