## MOD-423 宿主接点。只存开关（"mod423" = {cfg}）；明细只读原战斗记录、在独立随机副本里算预期，不进存档，不在原战斗重掷。
class_name Mod423Run
extends RefCounted

const KEY := "mod423"

const HOST_POINTS := [
	{"at": "core/battle/costs/chance_condition.gd can_pay", "use": "原入口照调：钳制 0..100、掷 1..100、≤ need 放行"},
	{"at": "core/battle/rule_engine.gd unpaid / _settle", "use": "原入口照调：逐笔短路、同种资源合计；Mod423Chance 只读其返回与战斗记录"},
	{"at": "core/battle/rule_context.gd roll → core/battle/battle_context.gd roll", "use": "原入口照调；记录里的 rng 条目是实际掷骰"},
	{"at": "core/battle/battle_sim.gd run_context", "use": "固定种子战斗照跑"},
	{"at": "save / load", "use": "Mod423Run.save / restore（开关）"},
]


static func save(cfg: Mod423Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod423Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod423Config.from({})
	return Mod423Config.from(m["cfg"])
