## MOD-510 宿主接点。只存开关（"mod510" = {cfg}）；对照现算，不进存档；只读，不改宿主。
class_name Mod510Run
extends RefCounted

const KEY := "mod510"

const HOST_POINTS := [
	{"at": "core/map/generators/ring_map_generator.gd edges_cross", "use": "两条跨环边：无公共端点、同一对环、都不碰中心，按极坐标线段求交"},
	{"at": "core/map/generators/ring_map_generator.gd is_full_quad / bad_crossings", "use": "四点两两相连算四岔路口不算交叉；按外环号分桶、桶内两两比"},
	{"at": "core/map/generators/ring_map_generator.gd _fix_crossings", "use": "生成收尾按开头算好的交叉对表逐对拆：先跳过已不在图上或受保护的边，拆了两端仍连通才算数，否则装回换另一条"},
	{"at": "core/map/map_generator.gd reachable_from / map_graph.gd spread", "use": "连通按可走方向（单向边只顺着走）"},
	{"at": "save / load", "use": "Mod510Run.save / restore（开关）"},
]


static func save(cfg: Mod510Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod510Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod510Config.from({})
	return Mod510Config.from(m["cfg"])
