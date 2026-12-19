## MOD-440 宿主接点。只存开关（"mod440" = {cfg}）；逐件现编，不进存档；只读，不改宿主与任何敌人、道具配置。
class_name Mod440Run
extends RefCounted

const KEY := "mod440"

const HOST_POINTS := [
	{"at": "core/battle/compiler.gd profile_of / compile（CompileInput.wild）", "use": "原入口照调：同一块棋盘分别按普通与魔兽编译"},
	{"at": "core/battle/compiler.gd 第 5 步 _apply_adjacency / 第 6 步 applies 与 wild_applies 经 _attach", "use": "按 UID 读邻接连结与附加规则来源"},
	{"at": "core/battle/element_apply.gd rule_of", "use": "附加规则的形状（受伤后、自己这件、打中才算）"},
	{"at": "core/battle/battle_sim.gd run_context + battle_trace.gd", "use": "固定种子各打一场，读每件第一次命中与随后施加"},
	{"at": "save / load", "use": "Mod440Run.save / restore（开关）"},
]


static func save(cfg: Mod440Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod440Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod440Config.from({})
	return Mod440Config.from(m["cfg"])
