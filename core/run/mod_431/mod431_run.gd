## MOD-431 宿主接点。只存开关（"mod431" = {cfg}）；逐次现核，不进存档；样例用测试配置的通用道具，不改正式内容。
class_name Mod431Run
extends RefCounted

const KEY := "mod431"

const HOST_POINTS := [
	{"at": "core/battle/triggers/on_axis_at_least.gd matches", "use": "原入口照调：合计 / 内容层 / 系统层三种取层"},
	{"at": "core/battle/costs/axis_condition.gd can_pay", "use": "原入口照调：合计层判定、取反、看对手"},
	{"at": "core/battle/costs/axis_cost.gd can_pay / pay", "use": "原入口照调（经 RuleEngine._settle）：只扣内容层、可透支"},
	{"at": "core/battle/rule_engine.gd _settle / unpaid", "use": "原入口照调；Mod431Axis 只读付前付后层数与原战斗记录"},
	{"at": "save / load", "use": "Mod431Run.save / restore（开关）"},
]


static func save(cfg: Mod431Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod431Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod431Config.from({})
	return Mod431Config.from(m["cfg"])
