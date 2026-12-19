## MOD-436 宿主接点。只存开关（"mod436" = {cfg}）；逐项现算，不进存档；只读，不改宿主与反应配方。
class_name Mod436Run
extends RefCounted

const KEY := "mod436"

const HOST_POINTS := [
	{"at": "core/battle/rule_context.gd source_stacks / reaction_stacks / event", "use": "原入口照调：构造上下文填候选值，跑实际按层效果反推采用的量"},
	{"at": "core/battle/effects deal_damage / shift_axis / apply_status / change_resource（per_stack）", "use": "原效果照跑，读伤害、轴、层数、耐力"},
	{"at": "core/battle/reactions/reaction_resolver.gd _resolve / foe_context", "use": "真实反应照跑（不改配方），读反应量与反应伤害"},
	{"at": "core/battle/battle_sim.gd run_context + battle_trace.gd", "use": "固定种子战斗，按原记录归属每条规则的伤害"},
	{"at": "save / load", "use": "Mod436Run.save / restore（开关）"},
]


static func save(cfg: Mod436Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod436Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod436Config.from({})
	return Mod436Config.from(m["cfg"])
