## MOD-432 宿主接点。只存开关（"mod432" = {cfg}）；逐件现编，不进存档；只读，不改宿主与定义。
class_name Mod432Run
extends RefCounted

const KEY := "mod432"

const HOST_POINTS := [
	{"at": "core/battle/compiler.gd compile 第 2 步 quality_stats / 第 6 步 quality_rules", "use": "原入口照调：同一定义零档与正档两件"},
	{"at": "core/battle/compiler.gd quality_rules / _quality_effect", "use": "对照数值与对象边界（规则、效果、消耗、扳机、频率、状态定义）"},
	{"at": "core/inventory/item_instance.gd quality / set_quality", "use": "只在测试棋盘的新实例上设档"},
	{"at": "core/battle/battle_sim.gd run_context + battle_trace.gd", "use": "固定种子各打一场，按原记录数实战量"},
	{"at": "save / load", "use": "Mod432Run.save / restore（开关）"},
]


static func save(cfg: Mod432Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod432Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod432Config.from({})
	return Mod432Config.from(m["cfg"])
